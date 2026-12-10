#!/bin/bash
# Double-click (choose "Run" or "Run in Terminal" if asked): makes the Caduceus for OM-3 update file from OM's
# official OM-3 firmware 1.1. Uses the system's Python 3 when it has one; otherwise downloads a portable Python.
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
cd "$(dirname "$SELF")"

# A file manager may start this without a terminal. Open one, so the questions and the result can be seen.
if [ ! -t 0 ] && [ -z "$CADUCEUS_IN_TERMINAL" ]; then
  export CADUCEUS_IN_TERMINAL=1
  for t in x-terminal-emulator gnome-terminal konsole xfce4-terminal mate-terminal kitty alacritty xterm; do
    command -v "$t" >/dev/null 2>&1 || continue
    case "$t" in
      gnome-terminal|mate-terminal) exec "$t" -- "$SELF" "$@" ;;
      xfce4-terminal) exec "$t" -x "$SELF" "$@" ;;
      *) exec "$t" -e "$SELF" "$@" ;;
    esac
  done
fi

PYVER="3.12.16+20261208"
PYBASE="https://github.com/astral-sh/python-build-standalone/releases/download/20261208"
PYDIR="$PWD/python-portable"

pause() { echo; read -n 1 -s -r -p "Press any key to close."; echo; }

real_python() {
  command -v python3 >/dev/null 2>&1 && python3 -c 'import sys; sys.exit(sys.version_info < (3, 8))' 2>/dev/null \
    && command -v python3
}

portable_python() {
  local arch sha name
  case "$(uname -m)" in
    x86_64) arch=x86_64; sha=806a07aa04d11dc3d630be26c1b17b282a87b306044dd5c21adaea0a43f05998 ;;
    aarch64|arm64) arch=aarch64; sha=6726c9862595a65f3747d0fee00c94a4be6c2279a594cd164805bca3b8d25dea ;;
    *) return 1 ;;
  esac
  name="cpython-${PYVER}-${arch}-unknown-linux-gnu-install_only.tar.gz"
  if [ ! -x "$PYDIR/python/bin/python3" ]; then
    echo "Downloading Python (about 60 MB, one time)..." >&2
    rm -rf "$PYDIR"; mkdir -p "$PYDIR"
    if ! curl -fsSL -o "$PYDIR/python.tar.gz" "$PYBASE/${name//+/%2B}" \
       || [ "$(sha256sum "$PYDIR/python.tar.gz" | cut -d' ' -f1)" != "$sha" ] \
       || ! tar -xzf "$PYDIR/python.tar.gz" -C "$PYDIR"; then
      rm -rf "$PYDIR"
      return 1
    fi
    rm -f "$PYDIR/python.tar.gz"
  fi
  echo "$PYDIR/python/bin/python3"
}

PY="$(real_python)" || PY="$(portable_python)" || {
  echo
  echo "Stopped: could not get Python. Install python3 with your system's package manager and run this again."
  pause; exit 1
}
"$PY" firmware/patch.py "$@"
pause
