#!/usr/bin/env python3
"""Claude Code hook (.claude/settings.json) that keeps the lab notebook in its format.

PreToolUse on Edit / Write: refuses edits to research/notes/INDEX.md, which is generated.
PostToolUse on Edit / Write under research/notes/ or to research/NOTES.md: rebuilds INDEX.md, runs the check, and
hands any failure back. A section added to the retired NOTES.md fails the check until split moves it.
"""
import json
import subprocess
import sys
from pathlib import Path

import notes

GUIDE = "research/README.md, \"Adding a note\""
REFUSED = {
    notes.INDEX: "research/notes/INDEX.md is generated. Edit the entry, then run python3 research/tools/notes.py index.",
}


def target(call):
    path = call.get("tool_input", {}).get("file_path")
    return Path(path).resolve() if path else None


def main():
    call = json.load(sys.stdin)
    path = target(call)
    if path is None:
        return
    if call.get("hook_event_name") == "PreToolUse":
        if path in REFUSED:
            print(json.dumps({"hookSpecificOutput": {
                "hookEventName": "PreToolUse", "permissionDecision": "deny",
                "permissionDecisionReason": REFUSED[path]}}))
        return
    if notes.NOTES_DIR not in path.parents and path != notes.NOTEBOOK:
        return
    notes.INDEX.write_text(notes.render_index())
    run = subprocess.run([sys.executable, notes.__file__, "check"], capture_output=True, text=True)
    if run.returncode:
        print(json.dumps({"decision": "block", "reason":
                          f"The lab notebook check failed. Fix it before you go on ({GUIDE}):\n{run.stdout}"}))


if __name__ == "__main__":
    main()
