"""Looks for private things in what is committed: mail address, name of this computer, the
server's address and its key, and files that may not be handed out. The words that can't
stand here are in private_words.txt next to this, which is never committed."""
import json, os, pathlib, re, subprocess, sys


def git(*a):
    return subprocess.run(['git', *a], capture_output=True, check=True).stdout


extra = pathlib.Path('tools/private_words.txt')
if not extra.exists():
    sys.exit('tools/private_words.txt is missing, with a private word on each line.')
words = {'word %d' % i: w.encode() for i, w in enumerate(extra.read_text().split())}
words['computer'] = os.environ['COMPUTERNAME'].encode()
for i, a in enumerate(re.findall(r'\d+\.\d+\.\d+\.\d+', pathlib.Path('data/server.json').read_text())):
    words['address %d' % i] = a.encode()
for name in 'AGR', 'SCRAMJET':
    key = pathlib.Path(os.environ['APPDATA'], 'Godot/app_userdata', name, 'host.key')
    if key.exists():
        words['key of ' + name] = key.read_bytes().strip()
words = {k: v.lower() for k, v in words.items() if v}
NEVER = (r'(rain|thunder|engine|(?<!high_)wind|boost|hit|barrier|double_boom|reactor)\.wav$|assets/ships/pack/|assets/track/|red_antennae|race_tracks'
         r'|RELEASE\.md|button-icon-comparison|^Builds/|\.shape\.res$|data/server\.json|\.key$|data/build\.json|^ghosts/|private_words'
         r'|^data/medals/|docs/CAMPAIGN|docs/design_chat|^research/|assets/parts/(extra_|wings_(crossed|long_pods|forked))[^/]*\.glb$|data/graffiti\.json')
bad = 0
names = git('ls-tree', '-r', '-z', '--name-only', 'HEAD').decode().split('\0')[:-1]
for n in names:
    d = git('show', 'HEAD:' + n).lower()
    for w, v in words.items():
        if v in d:
            bad += 1
            print('Found a private thing (%s) in %s' % (w, n))
    if re.search(NEVER, n) and not n.endswith('.import') and n != 'tools/scan_private.py':
        bad += 1
        print('Should not be there:', n)
log = git('log', 'origin/main..HEAD', '--format=%an %ae %cn %ce %B').lower()
if any(v in log for v in words.values()):
    bad += 1
    print('Found a private thing in a commit message')
for mail in set(git('log', 'origin/main..HEAD', '--format=%ae%n%ce').decode().split()):
    if not mail.endswith('@users.noreply.github.com'):
        bad += 1
        print('A commit has a real mail address')
print('%d files looked through for private things, %d problems.' % (len(names), bad))
sys.exit(1 if bad else 0)
