# The lab notebook moved to `notes/`

Every section of this file is now its own entry in [`notes/`](notes/), word for word, with a small header (date,
status, areas). Find one in [`notes/INDEX.md`](notes/INDEX.md). A section title quoted elsewhere ("see
`research/NOTES.md`, 'Picture-mode sliders'") is found with `grep -l 'Picture-mode sliders' research/notes/*.md`.
How to add an entry: [`README.md`](README.md), "Adding a note".

Do not add to this file. Sections pasted below the marker, for example from a merge, are moved into `notes/` by
`python3 research/tools/notes.py split`.

<!-- notes.py split: sections below this line become entries -->

## Debug interfaces: USB / Wi-Fi debug shell (2026-12-10; analysis only, nothing camera-tested)
Question: does the OM-3 1.1 have a debug interface (USB or Wi-Fi) that could replace card swaps for testing?
Starting point: the OM firmware atlas page on debug interfaces and rigs
(https://xulfr.github.io/om-firmware-atlas/knowledge/interfaces/debug-and-rigs/). It lists a PARAMDT card-file Wi-Fi
shell (E-M5 III, PEN-F), a USB PTP service tunnel with a debug console at 0x902B / 0x902A (E-M10 IV, protocol notes
only), an OM-5 II telnet shell opened by an S*.csv card file, and an E-M10 II Wi-Fi dev monitor. Nothing on the OM-3.

Found in the decoded main block (strings and tables; addresses are runtime, base 0x60021020):
- **A full shell is built in.** Command table entries near 0x6005873f / 0x6005880e point at `mdump`, `mdump2/4`,
  `ddump4`, `mem_get[1|2|4]`, `mem_put[1|2|4]`, `heaplist`, OS object lists (`tsk1`, `sem1`, ...). Other command groups:
  `usb ...` (register dumps, `usb tpc|uam [storage|mtp|...]`, `usb media mount|umount`), `stb dbglog [init|start|stop|
  dump|nmi|autostop|real]`, `spc isdio vapi`. How the shell's input reaches it (serial only, or something else) is not
  traced. Block 02 (Linux) has an `mn-sio-1-uart` driver and block 03 a `COM_DEBUG_SHELL` handler: likely a serial
  console on board pads, not usable without opening the camera.
- **`debugshell.cgi` is a stub (dead end).** The Wi-Fi HTTP server has it in both CGI tables (0x61938fdc, name /
  handler / flags; 0x6194c9d4, name / handler). The second table's handler, 0x6182e0ab, only calls the reply sender
  0x6181cb65 with status 200 and no body, then returns 0. It reads no command. So on the OM-3 this page does nothing.
- **Card trigger present.** The DCF code has `PARAMDT` and `CP??????CSV` (strings at 0x60a2d208 / 0x60a2d320 area).
  Which parameter value, if any, starts a diagnostic Wi-Fi network here is not traced.
- **USB vendor path present.** Olympus PTP over USB (`[TPC_OLPTP]`, `ADJ_P15740_COM_VENDOR_OPERATION` string at 0x61994df9),
  plus PTP-IP over Wi-Fi (`PTPIP`, `PTPCOM_EXEC`). Whether a vendor opcode passes text to the shell is not traced.

Open, in order of promise: (1) trace the PTP vendor-operation handler for a shell or memory opcode (0x902A / 0x902B
per the atlas); (2) trace what `PARAMDT/CP*.CSV` parameters do on this body; (3) find the shell's input task to see if
anything but serial feeds it.
