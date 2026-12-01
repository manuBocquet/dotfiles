#!/usr/bin/env python3

import subprocess
import os
import sys
import re
import signal
bg = 0

def test_virtualenv():
    if 'VIRTUAL_ENV' in os.environ:
        return cl(29,0)+' ⛶ '+os.environ['VIRTUAL_ENV']+" "
    else:
        return ''

def cl(bg2, ch=None, fg=255):
    global bg
    bg1 = bg
    bg = bg2
    if (ch == 1):
        sep=''
    if (ch == 2):
        sep='▞'
    if bg2 == -1:
        if ch:
            ch='\033[0m\033[38;5;{};48;5;{}m{}'.format(bg1, 0, sep)
        else:
            ch=''
        return '\033[0m{}\033[0m'.format(ch)
    else:
        if ch:
            ch='\033[0m\033[38;5;{};48;5;{}m{}'.format(bg1, bg2, sep)
        else:
            ch=''
        return '{}\033[0m\033[38;5;{};48;5;{}m'.format(ch, fg, bg2)

def error():
    rc = int(sys.argv[2])
    if rc == 0:
        return ""
    label = str(rc)
    if rc > 128:                       # tué par un signal : 130 -> INT, 137 -> KILL...
        try:
            label += ' ' + signal.Signals(rc - 128).name.replace('SIG', '')
        except ValueError:
            pass
    return cl(160,0)+' ✋ '+label+' '+cl(160,2)

def git():
    # Format porcelain v2 : stable, indépendant de la langue de git, et
    # --untracked-files=no évite de parcourir les fichiers non suivis (rapide).
    try:
        r = subprocess.run(
            ['git', 'status', '--porcelain=v2', '--branch', '--untracked-files=no'],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            universal_newlines=True, timeout=2)      # compatible Python 3.6 (Rocky 8)
    except (OSError, subprocess.TimeoutExpired):
        return ''
    if r.returncode != 0:              # pas dans un dépôt git
        return ''
    branch, oid, ahead, behind, dirty = '', '', 0, 0, False
    for line in r.stdout.splitlines():
        if line.startswith('# branch.head '):
            branch = line.split(' ', 2)[2]
        elif line.startswith('# branch.oid '):
            oid = line.split(' ', 2)[2][:7]
        elif line.startswith('# branch.ab '):
            a, b = line.split()[2:4]
            ahead, behind = int(a), -int(b)
        elif not line.startswith('#'):
            dirty = True               # fichier suivi modifié (indexé ou non)
    if branch == '(detached)':
        branch = '⌀ ' + oid            # HEAD détaché (ex. checkout d'un tag)
    fg = 255
    sep = '✔'
    if dirty:
        fg = 196
        sep = '✗'
    sync = ('↑%d' % ahead if ahead else '') + ('↓%d' % behind if behind else '')
    if sync:
        branch += ' ' + sync
    return cl(57 ,0,fg=fg)+' '+sep+' '+branch+' '+cl(29,2);

ansi_escape = re.compile(r'''
    \x1B  # ESC
    (?:   # 7-bit C1 Fe (except CSI)
        [@-Z\\-_]
    |     # or [ for CSI, followed by a control sequence
        \[
        [0-?]*  # Parameter bytes
        [ -/]*  # Intermediate bytes
        [@-~]   # Final byte
    )
''', re.VERBOSE)

# result = ansi_escape.sub('', out)

nbcols=sys.argv[1]
error = error()
right=error+git()+test_virtualenv()
right_len=len(ansi_escape.sub('', right))
if len(error):
    right_len += 1

print(" "*(int(nbcols)-right_len)+right,end = '',flush=True)
subprocess.run(['tput', 'cub', str(nbcols)])
start = cl(33)+r' \A '
if os.environ.get('ENV'):
    start = cl(238,fg=208)+"⏵ "+os.environ.get('ENV')+" "
if os.environ.get('USER') == 'root':
    user = cl(160,1,fg=255)+' root '
else:
    user = cl(31,1,fg=255)+' \\u@\\H '
print(start + user + cl(238,1,fg=255)+' \\w '+cl(-1,1))
print("$ ")
