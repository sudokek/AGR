# Puts a finished version on the game's itch.io page, with butler, itch.io's own upload tool.
# Butler sends only what changed since the version before. The .zip is unpacked for it first,
# as butler takes some folders in a .zip from Windows for empty files.
#
#   tools\itch_upload.ps1 0.26.2        uploads Builds\0.26.2.zip
#   tools\itch_upload.ps1 0.26.2 -Try   only says what it would upload. Nothing goes online
#
# It ends with 0 if everything worked, and with 1 if not.
param(
	[Parameter(Mandatory = $true)][string]$Number,
	[switch]$Try
)
$ErrorActionPreference = 'Stop'
# The page, as itch.io writes it: user/game.
$Page = 'sudokek/scramjet'
# Windows in this name makes itch.io mark the upload as a Windows game.
$Channel = 'windows'
$Butler = 'D:\Claude\butler\butler.exe'
# Where butler keeps the login. Only looked for, never opened.
$Login = Join-Path $env:USERPROFILE '.config\itch\butler_creds'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)

function Stop-Upload([string]$why) { throw $why }

$files = Join-Path $env:TEMP "scramjet_itch_$PID"
try {
	# --- Whether it can go out ---
	if ($Number -notmatch '^0\.\d+(\.\d+)?$') { Stop-Upload "$Number isn't a version number, like 0.26.2." }
	if (-not $Page) { Stop-Upload 'The name of the itch.io page is missing at the top of tools\itch_upload.ps1.' }
	if (-not (Test-Path -LiteralPath $Butler)) { Stop-Upload "Butler isn't at $Butler. Get it from https://itchio.itch.io/butler" }
	if (-not (Test-Path -LiteralPath $Login)) { Stop-Upload "This computer isn't logged in at itch.io. Run: $Butler login" }
	$zip = "Builds\$Number.zip"
	if (-not (Test-Path -LiteralPath $zip)) { Stop-Upload "$zip isn't there." }
	# A .zip that is still being written can't be opened like this, or has no list of files yet.
	Add-Type -AssemblyName System.IO.Compression.FileSystem
	try {
		$open = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $zip).Path)
		$count = $open.Entries.Count
		$open.Dispose()
	} catch { Stop-Upload "$zip can't be read. It is still being written, or broken." }
	if ($count -lt 1000) { Stop-Upload "Files are missing in $zip." }

	[IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path -LiteralPath $zip).Path, $files)

	# --- Upload ---
	$target = "${Page}:$Channel"
	if ($Try) {
		& $Butler push $files $target --userversion $Number --dry-run | Select-Object -Last 1
		if ($LASTEXITCODE -ne 0) { Stop-Upload "The try didn't work. The lines above say why." }
		Write-Host "Only a try, so nothing was uploaded to $target."
	} else {
		Write-Host "Uploading $Number to $target ..."
		& $Butler push $files $target --userversion $Number
		if ($LASTEXITCODE -ne 0) { Stop-Upload "$Number didn't get to itch.io. The lines above say why." }
		& $Butler status $target
		if ($LASTEXITCODE -ne 0) { Stop-Upload "$Number was uploaded, but itch.io didn't say how it stands." }
		Write-Host "$Number is on itch.io. It can take a few minutes until the page shows it."
	}
} catch {
	Write-Host "Stopped: $($_.Exception.Message)" -ForegroundColor Red
	$failed = $true
} finally {
	if (Test-Path -LiteralPath $files) { Remove-Item -LiteralPath $files -Recurse -Force }
}
if ($failed) { exit 1 }
exit 0
