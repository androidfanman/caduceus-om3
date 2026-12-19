#!/usr/bin/env python3
"""List the stock hook sites in tools/test/hooks.json that research/notes/areas/stock-reuse.md does not mention.

Report only (exit 0). With --strict it exits 1 when any site is missing, for use once the index is caught up.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HOOKS = ROOT / "tools/test/hooks.json"
INDEX = ROOT / "research/notes/areas/stock-reuse.md"


def main():
    listed = set(re.findall(r"0x[0-9a-f]{8}", INDEX.read_text().lower()))
    hooks = json.loads(HOOKS.read_text())["hooks"]
    missing = {n: h["addr"] for n, h in sorted(hooks.items()) if h["addr"].lower() not in listed}
    for name, addr in missing.items():
        print(f"{addr} {name}")
    print(f"stock hook sites not in the index: {len(missing)} of {len(hooks)}")
    return 1 if missing and "--strict" in sys.argv else 0


if __name__ == "__main__":
    sys.exit(main())
