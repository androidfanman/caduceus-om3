#!/usr/bin/env python3
"""Claude Code hook (.claude/settings.json) that keeps the lab notebook in its format.

PostToolUse on Edit / Write under research/notes/ or to research/NOTES.md: runs the check and hands any
failure back. A section added to the retired NOTES.md fails the check until split moves it.
"""
import json
import subprocess
import sys
from pathlib import Path

import notes

GUIDE = "research/README.md, \"Adding a note\""


def target(call):
    path = call.get("tool_input", {}).get("file_path")
    return Path(path).resolve() if path else None


def main():
    call = json.load(sys.stdin)
    path = target(call)
    if path is None:
        return
    if notes.NOTES_DIR not in path.parents and path != notes.NOTEBOOK:
        return
    run = subprocess.run([sys.executable, notes.__file__, "check"], capture_output=True, text=True)
    if run.returncode:
        print(json.dumps({"decision": "block", "reason":
                          f"The lab notebook check failed. Fix it before you go on ({GUIDE}):\n{run.stdout}{run.stderr}"}))


if __name__ == "__main__":
    main()
