#!/usr/bin/env python3
"""Claude Code PreToolUse hook (.claude/settings.json): refuses to open a pull request whose branch changes
TESTED_PATHS until tools/test/emu_test.py has passed on the branch's HEAD commit, or on one that differs from it
only in notes and Markdown files."""
import json, pathlib, re, subprocess, sys

# Stdlib only: emu_test imports numpy, which the system python3 running this hook lacks.
# test_pr_gate.py checks these two match emu_test.
TESTED_PATHS = ('firmware/', 'card/', 'tools/emulator/', 'tools/test/')
PASS_FILE = 'emu-test-pass.json'
# The suite reads neither, so a pass survives a change to them. It reads other files outside TESTED_PATHS.
UNREAD_DIR, UNREAD_SUFFIX = 'research/notes/', '.md'

# `gh [global flags] pr create|new`, the alias included.
PR_CREATE = re.compile(r'\bgh\b[^\n;&|]*?\bpr\s+(?:create|new)\b')
BASES = ('upstream/main', 'origin/main', 'main')
HOW = ('Build this commit (firmware/build.py --out DIR), run python3 tools/test/emu_test.py DIR on it '
       '(research/TESTING.md), commit nothing until it passes and only notes or Markdown after it, then open the pull request.')


def opens_pr(call):
    tool = call.get('tool_name', '')
    if tool.endswith('create_pull_request'):
        return True
    return tool == 'Bash' and bool(PR_CREATE.search(call.get('tool_input', {}).get('command', '')))


def git(*args, cwd):
    r = subprocess.run(['git', *args], cwd=cwd, capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else None


def pass_path(cwd):
    d = git('rev-parse', '--absolute-git-dir', cwd=cwd)
    return pathlib.Path(d, PASS_FILE) if d else None


def read_pass(cwd):
    p = pass_path(cwd)
    try:
        return json.loads(p.read_text()) if p else None
    except (OSError, ValueError):
        return None


def changed_paths(cwd):
    base = next((b for b in BASES if git('rev-parse', '--verify', '--quiet', b, cwd=cwd)), None)
    out = git('diff', '--name-only', f'{base}...HEAD', cwd=cwd) if base else None
    return None if out is None else out.splitlines()


def changed_since_pass(passed_head, cwd):
    """The files that end a pass on passed_head. None when git cannot compare it with HEAD."""
    out = (git('diff', '-z', '--name-only', '--no-renames', passed_head, 'HEAD', '--', cwd=cwd)
           if passed_head else None)
    if out is None:
        return None
    paths = [p for p in out.split('\0') if p]
    return [p for p in paths if not (p.startswith(UNREAD_DIR) or p.endswith(UNREAD_SUFFIX))]


def reason(cwd):
    paths = changed_paths(cwd)
    if paths is None:
        return 'no main branch to compare against, so the changed files are unknown. ' + HOW
    if not any(p.startswith(TESTED_PATHS) for p in paths):
        return None
    head = git('rev-parse', 'HEAD', cwd=cwd)
    passed = read_pass(cwd)
    if not passed:
        return f'the emulator suite has not passed on this branch. {HOW}'
    if passed.get('head') != head:
        changed = changed_since_pass(passed.get('head'), cwd)
        if changed != []:
            since = f' ({changed[0]} changed since)' if changed else ''
            return (f'the emulator suite last passed on {passed.get("head", "?")[:12]}, '
                    f'not on HEAD {head[:12]}{since}. {HOW}')
    return None


def main():
    call = json.load(sys.stdin)
    if not opens_pr(call):
        return
    try:
        why = reason(call.get('cwd') or '.')
    except Exception as e:   # a crashed hook exits non-zero, which Claude Code treats as allow
        why = f'the check itself failed ({e!r}). {HOW}'
    if why:
        print(json.dumps({'hookSpecificOutput': {
            'hookEventName': 'PreToolUse', 'permissionDecision': 'deny',
            'permissionDecisionReason': f'Pull request blocked: {why}'}}))


if __name__ == '__main__':
    main()
