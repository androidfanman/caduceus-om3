---
name: usb-debug
description: Read and patch the OM-3's RAM live over USB, no card and no reflash, through the camera's factory debug shell. Read before debugging the running firmware over USB, reading the debug log or build name over USB, or loading a RAM change into the camera. MTP mode, read and write, every write power-cycle reversible.
---

# USB debug (OM-3 factory debug shell)

Over USB the camera exposes its factory debug shell: read or write any RAM, read the Caduceus debug log and build name. All RAM, no flash write (power-off reverts every change). Camera-tested 2026-12-10; full trace and addresses in `research/NOTES.md` ("Debug interfaces").

## Can / can't
- Can: read memory; read the debug log and build name live; write RAM words; patch our loaded region (`.ext11`..`.ext16`, GUIDES block) without reflashing.
- Can't: shoot or use menus while plugged in. Black / "connected" screen in MTP and RAW alike.
- So the loop is: edit or read over USB, unplug (camera stays on), shoot, replug, read. No live-while-shooting over USB on this body.
- Keep the camera powered through an edit, unplug, shoot cycle, or the RAM edit is lost.

## Connect
- Camera USB setting: MTP (USB id `VID_33A2&PID_012F`). RAW (pcapl) blocks the channel.
- Tool: `research/tools/adj-probe/Om3Usb.cs`. Windows, uses the built-in MTP stack (WPD), no driver install.
- Build: `C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /platform:x64 /out:Om3Usb.exe Om3Usb.cs`.
- Device path: the WPD instance id for `VID_33A2&PID_012F` (`Get-PnpDevice -Class WPD`), lower-cased, `\` to `#`, wrapped `\\?\<id>#{6ac27878-a6fa-4155-ba85-f98f491d4f33}`.
- From WSL: run the `.exe` through `/mnt/c/...`; the camera is not visible to WSL directly (no USB passthrough).

## Commands (each opens and closes the factory session; read-only unless noted)
- `read ADDR LEN` hex dump (hex args).
- `version` the running build's VERSION line (lg_ver).
- `log [OUT]` the Caduceus debug log (lg_buf; needs `OM3MOD/DEBUG.TXT` on the card and one half-press to fill).
- `writetest` proves the write path, self-restoring.
- `fwset STRING` (write) changes our line on MENU > wrench 6 > Firmware Version (fv_ver). Cosmetic, power-off reverts.
- `verstamp` / `verrestore` (write) mark / restore lg_ver.

## Safety
- Only `mdump4` and `mem_put4` / `mem_put1` ever go to the shell. Never send other shell commands.
- Never hand-send the factory sub-commands: the same 0x902a / 0x902b channel can erase pictures, format internal flash, rewrite calibration. The tool cannot reach them. Keep it that way.
- Writes are RAM only (the shell's flash-exec path reports "not support"), so power-off undoes any mistake.
- Addresses (lg_buf 0x60f8c670, lg_ver 0x60f8eb9d, fv_ver 0x60f968ba) are from the current builds. Re-derive per build with `nm p.elf` if a build moves them.

## Protocol (for an OS-agnostic port)
PTP vendor ops, full trace in `research/NOTES.md`: 0x9034(1, 0xa55a) open, 0x9034(2) close; 0x902b(0x0f, 3) send a shell command; 0x902a(0x2f, 0) read its output; 0x902a(0x34) USB info. A libusb / PTP reimplementation would run on any OS but needs raw USB device access per OS (on Windows, displacing the MTP driver, so the WPD tool above is lighter there).
