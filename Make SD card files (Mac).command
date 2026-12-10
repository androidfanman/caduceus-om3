#!/bin/bash
# Double-click: makes the OM-3 colour editor update file from OM's official OM-3 firmware 1.1.
# Uses Python if the Mac has a real one. Otherwise downloads a portable Python (no installer, no Command Line Tools).
cd "$(dirname "$0")"
PYVER="3.12.16+20261208"
PYBASE="https://github.com/astral-sh/python-build-standalone/releases/download/20261208"
PYDIR="$PWD/python-portable"

pause() { echo; read -n 1 -s -r -p "Press any key to close."; }

# /usr/bin/python3 without the Command Line Tools is only a stub that asks to install them: never run it.
real_python() {
  local p
  p="$(command -v python3)" || return 1
  if [ "$p" = /usr/bin/python3 ] && ! xcode-select -p >/dev/null 2>&1; then return 1; fi
  echo "$p"
}

portable_python() {
  local arch sha name
  if [ "$(uname -m)" = arm64 ]; then
    arch=aarch64; sha=2489be68bae32f9537f3eea1942f975db9dde5d7b75da35e94adca97657e3c90
  else
    arch=x86_64; sha=dcac14758f65167cd67741ac7e1ee0b4b280970fed327a4ee79f66e372ff90c0
  fi
  name="cpython-${PYVER}-${arch}-apple-darwin-install_only.tar.gz"
  if [ ! -x "$PYDIR/python/bin/python3" ]; then
    echo "Downloading Python (about 22 MB, one time)..." >&2
    rm -rf "$PYDIR"; mkdir -p "$PYDIR"
    if ! curl -fsSL -o "$PYDIR/python.tar.gz" "$PYBASE/${name//+/%2B}" \
       || [ "$(shasum -a 256 "$PYDIR/python.tar.gz" | cut -d' ' -f1)" != "$sha" ] \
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
  echo "Stopped: could not get Python. Check the internet connection and try again,"
  echo "or install Python from python.org and double-click this again."
  pause; exit 1
}
[ -f /etc/ssl/cert.pem ] && export SSL_CERT_FILE=/etc/ssl/cert.pem
"$PY" firmware/patch.py "$@"
pause
