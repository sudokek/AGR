# Puts a version of the game out, all in one go: commits what changed, builds, checks,
# uploads it to GitHub and tells the server. The three "Release" files in the project's
# folder start it. Nothing goes online before everything up to then was fine.
#
# Two files go up: the .zip, and a .json that lists what is in it. With that, a game that has
# an older version gets only the files that changed. A new version is a draft on GitHub, which
# nobody else sees, until both have arrived whole.
#
#   -Kind same    replaces the newest version, under the same number
#   -Kind small   the next third number: 0.25 becomes 0.25.1. Nothing a race depends on
#   -Kind big     the next number: 0.25 becomes 0.26
#   -What         what is new, instead of being asked
#   -Yes          doesn't ask whether to go on
#   -As 0.28.1    this number instead of the next one, if the one before never went online
#   -Plan         only says what it would do
#   -Try          builds and checks, then puts everything back. Nothing is committed or online
param(
	[Parameter(Mandatory = $true)][ValidateSet('same', 'small', 'big')][string]$Kind,
	[string]$What = '',
	[string]$As = '',
	[switch]$Yes,
	[switch]$Plan,
	[switch]$Try
)
$ErrorActionPreference = 'Stop'
$Repo = 'sudokek/SCRAMJET'
# Not ready yet, or only for us. They are never committed.
$LeaveOut = @('data/medals', 'docs/CAMPAIGN.md', 'docs/design_chat', 'tracks/drafts/static_circuit.json')
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$online = $false

function Stop-Release([string]$why) { throw $why }
function Assert-Ok([string]$why) { if ($LASTEXITCODE -ne 0) { Stop-Release $why } }
function Get-Rank([string]$number) {
	$parts = $number.Split('.')
	$small = 0
	if ($parts.Count -gt 2) { $small = [int]$parts[2] }
	return [int]$parts[1] * 1000 + $small
}
# What GitHub says a file of a version adds up to, also while that is a draft. Nothing if it isn't there.
function Get-SumOnline([string]$number, [string]$name) {
	return gh api "repos/$Repo/releases" --jq ".[] | select(.tag_name == \`"v$number\`") | .assets[] | select(.name == \`"$name\`") | .digest"
}
# To the Recycle Bin, unless there is something in it that isn't part of the game.
function Remove-OldBuild([string]$folder, [string]$new) {
	Add-Type -AssemblyName Microsoft.VisualBasic
	$root = (Resolve-Path -LiteralPath $folder).Path
	$own = @(Get-ChildItem -LiteralPath $root -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($root.Length + 1) } |
		Where-Object { -not (Test-Path -LiteralPath (Join-Path $new $_)) })
	if ($own.Count) {
		Write-Host "Kept $folder, as these files are not in the new build:"
		$own | Select-Object -First 5 | ForEach-Object { Write-Host "    $_" }
		return
	}
	[Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($root, 'OnlyErrorDialogs', 'SendToRecycleBin')
}

$aside = @()
$made = $false
try {
	# --- What it will be ---
	$tags = @(gh release list --repo $Repo --limit 200 --json tagName --jq '.[].tagName')
	Assert-Ok "GitHub can't be reached, or this computer isn't logged in there."
	$last = $tags | ForEach-Object { $_ -replace '^v', '' } | Where-Object { $_ -match '^0\.\d+(\.\d+)?$' } | Sort-Object { Get-Rank $_ } | Select-Object -Last 1
	if (-not $last) { Stop-Release 'No version was found on GitHub.' }
	$rank = Get-Rank $last
	$first = [math]::Floor($rank / 1000)
	$number = switch ($Kind) {
		'same' { $last }
		'small' { "0.$first.$($rank % 1000 + 1)" }
		'big' { "0.$($first + 1)" }
	}
	if ($As) {
		if ($As -notmatch '^0\.\d+(\.\d+)?$' -or (Get-Rank $As) -le $rank -or $Kind -eq 'same') { Stop-Release "$As has to be newer than $last." }
		$number = $As
	}
	$folder = "Builds\SCRAMJET $number"
	$zip = "Builds\$number.zip"
	$list = "Builds\$number.json"

	# --- Whether it can go out ---
	if ((git branch --show-current) -ne 'main') { Stop-Release "The project isn't on its main branch." }
	git fetch -q origin main
	Assert-Ok "The project on GitHub can't be reached."
	git merge-base --is-ancestor origin/main HEAD
	Assert-Ok 'GitHub has changes that are not on this computer.'
	ssh -o BatchMode=yes -o ConnectTimeout=10 vps true
	Assert-Ok "The server can't be reached."
	$here = (Resolve-Path 'Builds').Path
	$running = @(Get-Process | Where-Object { $_.Path -and $_.Path.StartsWith("$here\") } | ForEach-Object { $_.Path })
	if ($running | Where-Object { $_.StartsWith("$here\SCRAMJET $number\") }) { Stop-Release "SCRAMJET $number is running from the Builds folder. Close the game first." }
	if (Test-Path 'data\build.json') { Stop-Release 'Another build is running, or one was cut off. If none is, delete data\build.json.' }

	$paths = @('--', '.') + ($LeaveOut | ForEach-Object { ":!$_" })
	$changed = @(git status --short @paths)
	Write-Host ''
	if ($Kind -eq 'same') { Write-Host "This replaces version $number." } else { Write-Host "The newest version is $last. This makes $number." }
	if ($Kind -eq 'small') { Write-Host "Only for small things that no race depends on." }
	if ($changed.Count) {
		Write-Host 'Changed since the last commit, and part of it:'
		$changed | ForEach-Object { Write-Host "    $_" }
	} else { Write-Host 'Nothing changed since the last commit.' }
	Write-Host ''
	if ($Plan) { return }
	if (-not $What -and -not $Try) {
		$What = Read-Host "What is new? One line, players can read it (Enter for none)"
	}
	if (-not $Yes -and -not $Try) {
		if ((Read-Host "Put $number online? Y or N") -notmatch '^y') { Write-Host 'Nothing was done.'; return }
	}

	# --- Commit, and look for private things ---
	if (-not $Try) {
		if ($changed.Count) {
			git add -A @paths
			Assert-Ok "The changes couldn't be added."
			$title = $number
			if ($Kind -eq 'same') { $title = "$number again" }
			if ($What) { $title = "${title}: $What" }
			[IO.File]::WriteAllText("$env:TEMP\scramjet_commit.txt", $title)
			git commit -q -F "$env:TEMP\scramjet_commit.txt"
			Assert-Ok "The changes couldn't be committed."
		}
	}
	python tools/scan_private.py
	Assert-Ok 'Something private would go public. See the lines above.'

	# --- Build ---
	foreach ($old in $folder, $zip, $list) {
		if (Test-Path -LiteralPath $old) {
			$to = Join-Path 'Builds' ('old ' + (Split-Path -Leaf $old))
			if (Test-Path -LiteralPath $to) { Stop-Release "$to is in the way. Look at it, then remove it." }
			Move-Item -LiteralPath $old $to
			$aside += , @($to, $old)
		}
	}
	$made = $true
	$env:RELEASE_NUMBER = $number
	(Get-Process -Id $PID).PriorityClass = 'BelowNormal'
	& '.\Export AGR.bat' quiet
	Assert-Ok "The build didn't work."
	if (Select-String -LiteralPath 'Builds\last_export.log' -Pattern 'SCRIPT ERROR|Parse Error' -Quiet) { Stop-Release 'There are errors in the game. Builds\last_export.log says which.' }
	Add-Type -AssemblyName System.IO.Compression.FileSystem
	$open = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $zip).Path)
	$names = @($open.Entries | ForEach-Object { $_.FullName -replace '\\', '/' })
	$open.Dispose()
	if ($names.Count -lt 1000 -or -not ($names -like '*/SCRAMJET.exe') -or -not ($names -like '*/data.pak')) { Stop-Release 'Files are missing in the .zip.' }
	if (-not ($names -like '*race_tracks*')) { Stop-Release 'The race music is missing in the .zip.' }
	$wrong = @($names | Where-Object { $_ -match '\.key$|RELEASE\.md|CAMPAIGN|design_chat|medals/' })
	if ($wrong.Count) { Stop-Release "This doesn't belong in the .zip: $($wrong[0])" }
	if (-not (Test-Path -LiteralPath $list)) { Stop-Release 'The list of the files is missing.' }
	Write-Host "The build is fine: $($names.Count) files."
	# What somebody with the version before gets of it.
	$before = $aside | ForEach-Object { $_[0] } | Where-Object { $_ -like '*.json' } | Select-Object -First 1
	if (-not $before) { $before = "Builds\$last.json" }
	if (Test-Path -LiteralPath $before) { python tools/list_files.py --changes $before $list }
	if ($Try) { Write-Host 'Only a try, so everything is put back.'; return }

	# --- Online ---
	$online = $true
	git push -q origin main
	Assert-Ok "The project couldn't be pushed."
	git tag -f "v$number" | Out-Null
	git push -q -f origin "refs/tags/v$number"
	Assert-Ok "The version's tag couldn't be pushed."
	Write-Host 'Uploading ...'
	if ($Kind -eq 'same') {
		# The old list doesn't fit the new .zip. Without one, games get the whole .zip.
		if (Get-SumOnline $number "$number.json") {
			gh release delete-asset "v$number" "$number.json" --yes --repo $Repo
			Assert-Ok "The old list couldn't be taken off GitHub."
		}
	} else {
		$notes = "**New in $number**`n`n"
		if ($What) { $notes += "- $What`n`n" }
		$notes += "To play online, everybody needs $number. The game gets it by itself.`n"
		[IO.File]::WriteAllText("$env:TEMP\scramjet_notes.txt", $notes)
		gh release create "v$number" --repo $Repo --draft --prerelease --verify-tag --title $number --notes-file "$env:TEMP\scramjet_notes.txt"
		Assert-Ok "The version couldn't be started on GitHub."
	}
	foreach ($file in $zip, $list) {
		$name = Split-Path -Leaf $file
		$sum = 'sha256:' + (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLower()
		# Again if it didn't arrive whole.
		for ($i = 0; $i -lt 3 -and (Get-SumOnline $number $name) -ne $sum; $i++) { gh release upload "v$number" $file --clobber --repo $Repo }
		if ((Get-SumOnline $number $name) -ne $sum) { Stop-Release "$name didn't arrive whole. Run this again as a replacement." }
	}
	if ($Kind -ne 'same') {
		gh release edit "v$number" --draft=false --prerelease --repo $Repo
		Assert-Ok "$number is on GitHub, but still as a draft. Publish it there, then run `"tools\Set version on the server.bat`"."
	}
	& '.\tools\Set version on the server.bat'
	Assert-Ok "$number is on GitHub, but the server still wants the version before. Run `"tools\Set version on the server.bat`"."

	# --- Older builds on this computer ---
	$made = $false
	foreach ($pair in $aside) {
		if (Test-Path -LiteralPath $pair[0] -PathType Container) { Remove-OldBuild $pair[0] $folder }
		else { Add-Type -AssemblyName Microsoft.VisualBasic; [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile((Resolve-Path -LiteralPath $pair[0]).Path, 'OnlyErrorDialogs', 'SendToRecycleBin') }
	}
	$aside = @()
	# Older numbers go as well, except one that is being played.
	$running = @(Get-Process | Where-Object { $_.Path -and $_.Path.StartsWith("$here\") } | ForEach-Object { $_.Path })
	Get-ChildItem 'Builds' -Directory -Filter 'SCRAMJET 0.*' | Where-Object { $_.Name -ne "SCRAMJET $number" } | ForEach-Object {
		$old = $_.FullName
		if ($running | Where-Object { $_.StartsWith("$old\") }) { Write-Host "Kept $($_.Name), as it is being played." }
		else { try { Remove-OldBuild $old $folder } catch { Write-Host "Kept $($_.Name): $($_.Exception.Message)" } }
	}
	Get-ChildItem 'Builds' -File | Where-Object { $_.Name -match '^0\.\d+(\.\d+)?\.(zip|json)$' -and $_.BaseName -ne $number } | ForEach-Object {
		Add-Type -AssemblyName Microsoft.VisualBasic
		[Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($_.FullName, 'OnlyErrorDialogs', 'SendToRecycleBin')
	}

	# --- The game's page on itch.io ---
	powershell -NoProfile -ExecutionPolicy Bypass -File 'tools\itch_upload.ps1' $number
	if ($LASTEXITCODE -ne 0) { Write-Host "Only itch.io doesn't have it yet. Run: tools\itch_upload.ps1 $number" -ForegroundColor Red }
	Write-Host ''
	Write-Host "$number is online: https://github.com/$Repo/releases/tag/v$number"
} catch {
	Write-Host ''
	Write-Host "Stopped: $($_.Exception.Message)" -ForegroundColor Red
	if ($online) { Write-Host 'Part of it is online already.' -ForegroundColor Red } else { Write-Host 'Nothing went online.' }
	$failed = $true
} finally {
	Remove-Item Env:\RELEASE_NUMBER -ErrorAction SilentlyContinue
	# Back to how it was, if nothing went online.
	if (-not $online) {
		if ($made) { foreach ($new in $folder, $zip, $list) { if (Test-Path -LiteralPath $new) { Remove-Item -LiteralPath $new -Recurse -Force } } }
		foreach ($pair in $aside) { Move-Item -LiteralPath $pair[0] $pair[1] }
	}
}
if ($failed) { exit 1 }
exit 0
