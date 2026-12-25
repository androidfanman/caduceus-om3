#!/usr/bin/env python3
"""Fail when a branch adds an unnamed stock address or setting key to firmware/src, or a second name for an address.

Compares the working tree with the merge base of main, so code already there passes, also when it moves between files.
Conventions: .claude/rules/firmware-asm.md. --hook runs it as a Claude Code PostToolUse hook (.claude/settings.json).
"""
import argparse
import io
import json
import re
import subprocess
import sys
import tarfile
from collections import Counter, defaultdict
from pathlib import Path

from pr_gate import BASES, git

SRC = 'firmware/src'
RULES = '.claude/rules/firmware-asm.md'
ASM = ('.s', '.inc')
LINKER = '.ld'
KEY_PREFIX = 'KEY_'

# The firmware image and RAM, cached then uncached.
STOCK_RANGES = ((0x60020000, 0x64000000), (0xa0000000, 0xb8000000))
# The first and last value of a block this size pass, as masks, flags or region bounds. A real address there is missed.
ROUND = 0x10000
# In a comment, exempts the bare numbers on its line.
NOT_ADDRESS = 'not an address'

SKIPPED = re.compile(r'"(?:\\.|[^"\\\n])*"|/\*.*?(?:\*/|\Z)|#[^\n]*', re.S)
NUMBER = re.compile(r'(?<![\w.$])(?:0x[0-9a-f]+|\d+)(?!\w)', re.I)
ASM_DEFINITION = re.compile(r'\s*\.(?:set|equ)\s+(\w+)\s*,\s*(.+?)\s*$')
LINKER_DEFINITION = re.compile(r'\s*(\w+)\s*=\s*(.+?)\s*$')


def code_lines(text):
    """The lines without comments and strings, whitespace collapsed, one for each source line."""
    kept = SKIPPED.sub(lambda m: '\n' * m.group().count('\n') or ' ', text)
    return [' '.join(line.split()) for line in kept.split('\n')]


def number(token):
    try:
        return int(token, 16 if token.lower().startswith('0x') else 10)
    except ValueError:
        return None


def is_stock(value):
    return value % ROUND not in (0, ROUND - 1) and any(lo <= value < hi for lo, hi in STOCK_RANGES)


def scan(files):
    """(path, line number, code, definitions {name: number or text}, bare numbers) of each line that has one of the two."""
    for path, text in sorted(files.items()):
        linker = path.endswith(LINKER)
        definition = LINKER_DEFINITION if linker else ASM_DEFINITION
        raw = text.split('\n')
        for n, code in enumerate(code_lines(text), 1):
            defined, bare = {}, []
            for statement in code.split(';'):
                if m := definition.match(statement):
                    value = m[2].strip('() ')
                    defined[m[1]] = value if number(value) is None else number(value)
                elif not linker and NOT_ADDRESS not in raw[n - 1]:
                    bare += [v for t in NUMBER.findall(statement) if (v := number(t)) is not None]
            if defined or bare:
                yield path, n, code, defined, bare


def added(olds, new):
    """The `new` lines left after pairing each with an equal line of `olds`, in the same file first, then in any."""
    here = Counter()
    for old in olds:
        here |= Counter((path, code) for path, _, code, _, _ in old)
    left = []
    for line in new:
        place = line[0], line[2]
        if here[place]:
            here[place] -= 1
        else:
            left.append(line)
    moved = Counter()
    for (_, code), count in here.items():
        moved[code] += count
    for line in left:
        if moved[line[2]]:
            moved[line[2]] -= 1
        else:
            yield line


def problems(old, new, merging=None):
    """Failures in the lines of `new` ({path: text}) that neither `old` nor `merging` has."""
    names, keys, values = defaultdict(set), {}, {}
    lines = list(scan(new))
    for _, _, _, defined, _ in lines:
        for name, value in defined.items():
            if isinstance(value, str):
                continue
            values[name] = value
            if is_stock(value):
                names[value].add(name)
            if name.startswith(KEY_PREFIX):
                keys[value] = name
    found = []
    for path, n, code, defined, bare in added([scan(old), scan(merging or {})], lines):
        for name, value in defined.items():
            value = values.get(value, value)
            others = sorted(names.get(value, set()) - {name})
            if others:
                found.append(f'{path}:{n}: {name} is a second name for {value:#x}, use {", ".join(others)}')
        for value in bare:
            if value in keys:
                found.append(f'{path}:{n}: bare {value:#x} equals a setting key, use {keys[value]}')
            elif is_stock(value):
                use = ' or '.join(sorted(names[value])) if value in names else 'a name (.set)'
                found.append(f'{path}:{n}: bare stock address {value:#x}, use {use}')
    return found


def wanted(path):
    return path.endswith((*ASM, LINKER))


def working_tree(root):
    return {p.relative_to(root).as_posix(): p.read_text() for p in (root / SRC).rglob('*') if wanted(p.name)}


def committed(root, commit):
    run = subprocess.run(['git', 'archive', commit, SRC], cwd=root, capture_output=True, check=True)
    with tarfile.open(fileobj=io.BytesIO(run.stdout)) as tar:
        return {m.name: tar.extractfile(m).read().decode() for m in tar if m.isfile() and wanted(m.name)}


def shared_commits(root, refs):
    return {c for ref in refs if (c := git('merge-base', ref, 'HEAD', cwd=root))}


def merging_main(root):
    """The commit of main that a merge in progress brings in, or None."""
    commit = git('rev-parse', '--verify', '--quiet', 'MERGE_HEAD', cwd=root)
    on_main = commit and any(git('merge-base', '--is-ancestor', commit, b, cwd=root) is not None for b in BASES)
    return commit if on_main else None


def check(root):
    # A local main can hold commits that no pull request has checked, so it counts only without a remote one.
    remote = [b for b in BASES if '/' in b]
    shared = shared_commits(root, remote) or shared_commits(root, BASES)
    if not shared:
        return ['no commit shared with main, fetch main first']
    # Each is an ancestor of HEAD, so the newest has the fewest commits after it.
    newest = min(shared, key=lambda c: int(git('rev-list', '--count', f'{c}..HEAD', cwd=root)))
    merging = merging_main(root)
    return problems(committed(root, newest), working_tree(root), committed(root, merging) if merging else None)


def hook():
    path = json.load(sys.stdin).get('tool_input', {}).get('file_path')
    if not path or not wanted(path) or not Path(path).parent.is_dir():
        return
    root = git('rev-parse', '--show-toplevel', cwd=Path(path).parent)
    if not root or Path(root, SRC).resolve() not in Path(path).resolve().parents:
        return
    if found := check(Path(root)):
        print(json.dumps({'decision': 'block', 'reason':
                          f'Assembly names ({RULES}):\n' + '\n'.join(found)}))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--hook', action='store_true', help='read a Claude Code hook call from stdin')
    a = ap.parse_args()
    if a.hook:
        return hook()
    found = check(Path(__file__).resolve().parents[2])
    print('\n'.join(found) if found else 'assembly names: ok')
    return 1 if found else 0


if __name__ == '__main__':
    sys.exit(main())
