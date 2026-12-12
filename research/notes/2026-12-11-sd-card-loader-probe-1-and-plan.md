---
date: 2026-12-11
status: emulator
areas: [start-up, code-space]
branch: feature/sd-card-loader
---

## Caduceus from the SD card: loader probe sl1 and the plan to move v0.41 onto the card (emulator only, camera test pending)

Owner, 2026-12-11: a second version of v0.41 that lives on the SD card, "the only flash required is a small hook
that pulls from the SD card", the way OMKit does it. OMKit = github.com/necrostaz/omkit (OM-5 Mark II, firmware 1.1,
Apache-2.0, Stanislav Kuzmin; read at v0.3.0, 37633e3). We take its method, not its code: our loader is written for
the OM-3 from our own notes. Credit to OMKit in `firmware/sdcard/loader.s` and here.

### What is flashed (sl1): stock 1.1 + 744 bytes

| Where | Bytes | What |
|---|---|---|
| FastEndCb 0x60217eab (section 1) | 5 | `jmp sl_fe` (stock `cf 20 f8 fe fc`: `movm [a2],(sp); add -4,sp`) |
| Section-1 tail 0x6031e920.. | ~700 | trampoline, hook body, the task SLOAD, its strings; executed and read only, never written |
| Section-4 tail 0x60a8f100.. | 60 | `sl_info`, the loader's state (writable on the camera: Film Rolls' `fc_*` words live there) |

Nothing else of Caduceus is flashed: no ext11..16, no tables, no loader end words. Build: `firmware/sdcard/build_sd.py`
(stock file in, E1479999.BIN, main.bin, main-emu.bin and CORE.BIN out). Source: `loader.s` (flash), `probe.s` (card).

### Findings on the OM-3 (analysis of the decoded 1.1 main block)

- **FastEndCb is at 0x60217eab** (its name string at 0x602ed83d, the pointer at 0x60215e27). It is registered with its
  partner FastRelChkCb (0x60217ee5) by 0x60215e10 through 0x60ae7319 / 0x60ae7354 ("RhpSetCb"), from the start-up
  routine at 0x602191cc. It opens with the same 5 bytes as the OM-5 II's (`movm [a2],(sp); add -4,sp`), so OMKit's
  hook shape fits as is. Whether it runs once per power-on on the OM-3 (OMKit: yes on the OM-5 II, ~1.2 s) is what
  the camera test shows: `sl_info` counts the hooks.
- **om-emu never runs it**: no hit at 0x60215e10, 0x60217eab or the routine around 0x602191cc in a whole session
  (om-emu cafd92d; it starts the camera its own way). OMKit says the same of its emulator. So the emulator build
  (`main-emu.bin`) puts the same hook body on the shutter handler's call 0x60415216 (`call trig,[d2,d3,a2,a3],36`,
  Caduceus' own `.hook_shutter` site): a half-press makes the task there.
- **Key state read 0x601780e5** (`call ...,[d2,d3,a2,a3],24`, d0 key code -> 1 released, 0 held): found as om-emu's
  H-STARTKEY site (`mov 0x89,d0; call ...` at 0x6021948a, MENU at start-up). Its 167 callers use the key codes
  OMKit lists for the OM-5 II (S1 0x100, S2 0x101, lever 12, INFO 0x1205, DEL 0x84, MENU 0x89, arrows 5..8); om-emu's
  key table has OK = 4. The loader skips the card while OK is held.
- **Task calls**: `sdl_task_create` 0x6004da3f is the acre_Task wrapper (it remaps priorities 8..11 to 45/46/54/55);
  the loader makes its task the way the debug log's writer (lg_wk, camera-run) does: 4 KiB heap stack
  (`sdl_heap_alloc`), priority 56, create then start.
- **Section bits**: bit id - 1 of SECBITS 0xa32de590 (0x60045ed5). The hook writes its state words only when bit 3
  (section 4) is set; before that it only makes the task.
- **malloc gives uncached addresses** (0xa2858xxx in om-emu): the body runs from there, as Film ISO's CODE.BIN does on
  the camera. Fine for a small body; a big core must run through the cached alias (gd1 / gd2).

### The loader (loader.s)

Hook (the camera's start-up task): count the hook, note the time and the section bits, make the task SLOAD once.
SLOAD: wait for SECBITS 0x3ff (100 ms steps, 30 s at most); once per power-on; OK held -> skip; open
`C:\OM3MOD\CORE.BIN`, 10 tries 1 s apart; read the 32-byte header, check it, read the body into one heap block
(16 KiB at most), check the sum of its words; `calls` the entry with d0 = length, d1 = address, a1 = `sl_info`. Any
failure: the task ends, the camera stays stock.

CORE.BIN, loader ABI 1: +0 'OM3C', +4 u16 ABI 1, +6 u16 32, +8 body length (4..16384, a multiple of 4), +12 the sum
of the body's 32-bit words, +16 entry offset, +20 0x01471100 (E147, 1.1), +24 zeros, +32 the body. The body relocates
itself (code linked at two bases, its moving fields listed after it, as Film Rolls' card file).

`sl_info` (fixed address, part of ABI 1): +0 'SLD1', +4 state (1 waiting, 2 card, 3 OK held, 4 no file, 5 bad header,
6 other ABI / firmware, 7 bad length, 8 no memory, 9 short read, 10 bad sum, 11 running, 12 returned), +8 hooks seen,
+12 section bits at the first hook, +16..28 microseconds at the first hook / all sections / file opened / body called,
+32 open tries, +36 block, +40 length, +44 task id, +48 tasks that came too late, +52 the body's word.

**Probe body (probe.s):** checks the first 8 bytes of the four firmware functions it calls against 1.1, then appends
one line per start to `OM3MOD/SDPROBE.TXT` with those numbers ("start N: hooks H, first at T ms (sections 0xSSS
then); all sections at ...; CORE.BIN opened at ... (try K); checked at ...; this line at ...; task id ...; tasks too
late ...") and returns. It changes nothing in the camera.

### Emulator (om-emu cafd92d, `tools/test/sdload_test.py`)

Build sl1: E1479999.BIN `dd17db5c86a4d54305957585bf6eb333813e69c10ca26f91e5ed3979bde21df9` (764 bytes of the main
block differ from stock: 0x60217eab..eb0, 0x6031e920..ebf4, 0x60a8f100..f13c), CORE.BIN 1428 bytes
`791df19cfdd5fd9c2481361fe78c5ce4346e8fd8ccddba33a6d69918690852a5`; two builds give the same bytes. **11 pass, 0 FAIL:**

| Test | Shows |
|---|---|
| `runs-the-card-body` | the hook (task 164) makes SLOAD (task 169), which opens CORE.BIN, runs the probe (state 12, body word 'PRB1'); SDPROBE.TXT gets "start 1", and "start 2" on the next boot |
| `no-file-ten-tries` | no CORE.BIN: 10 tries, state 4, the session goes on |
| `damaged-body-refused`, `bad-magic-refused`, `other-abi-refused`, `other-firmware-refused`, `too-long-refused`, `short-file-refused` | states 10, 5, 6, 6, 7, 9; the body never runs |
| `ok-held-skips-the-card` | OK held: state 3, CORE.BIN not opened |
| `one-task-per-power-on` | three half-presses (6 hooks): CORE.BIN opened once, one line |
| `camera-image-runs-as-stock-in-om-emu` | main.bin (the camera's image) with CORE.BIN on the card: shooting and menus as stock, the loader never runs (no FastEndCb in om-emu) |

Seen in om-emu: the hook runs in the HLS task (164), SLOAD is task 169, malloc gives 0xa2858xxx (uncached) and the body
runs from there.

### Camera test (pending)

Package `test-builds/2026-12-11-sd-loader-1` (private folder): E1479999.BIN = stock + this loader only (so the owner's
camera is a stock camera plus the loader while it is flashed; v0.41 goes back by flashing v0.41 again). Questions it
answers: does the OM-3 start as smoothly with the hook; does FastEndCb run once per power-on and when; when are all
sections in; how long the card takes to open; no card / OK held / quick off-on / sleep / viewfinder start / power-off
right after start.

### Plan: v0.41 from the card (analysis)

v0.41's main block differs from stock in 288 places: 8 big blocks (513 KB in all: section 4's gap `.ext16`
0x60a8f800.., section 6's extension `.ext11`..`.ext15` 0x60f49590..0x60fbd000 with the built-in GUIDES / LABELS /
TONES and the debug log) and 280 small ones (14 KB: the flash hooks, the section-tail code, the `WORDS` table words,
the menu / picture-mode / screen-info table edits, the loader end words), plus component 2 (white Frame layers).
So the card version need not be a rewrite: **the same build, applied in RAM by card code**, minus what only matters
at boot (the loader end words).

1. **sl1, the loader** (this entry): camera test first. Nothing else starts until it passes.
2. **sl2, memory**: a body that writes v0.41's big blocks to their own addresses (the gaps the stock firmware never
   writes, GX1..GX5), through the uncached alias, and checks them again every few seconds through shooting, video,
   playback, menus, Wi-Fi / USB / HDMI, sleep: proves the RAM holds our code without a flash. Also the card read time
   for ~0.5 MB at start-up. The body grows past 16 KiB here, so the probe body becomes a small first stage that reads
   the rest (`OM3MOD/CADUCEUS.BIN`) straight into place.
3. **sl3, one hook from the card**: the Firmware Version page line (`.hook_fv`, harmless, visible) put in RAM the way
   the peaking menu does it (stock bytes checked, uncached alias, under LOCK, one 16-byte line, first byte last).
4. **sl4..**: the rest of the hooks and table edits in groups, each with its emulator tests (the main suite runs on the
   card version by booting with the card applied) and a camera test: menus and Picture Mode lists; the colour pipeline
   and films; editor pages; grain / halation / borders (capture path, other CPUs: lk6's lesson, OMKit's cache rules);
   crops; Film Rolls / Film ISO / peaking (already card code or RAM hooks); Dial Swap / Fn lever / buttons; debug log.
   build.py gets a `--card` output: the RAM diff of its own image as the card file, so one source tree makes both.
5. **What cannot come from the card** (the owner's call): anything before ~1.5 s (films and crops at switch-on: #56,
   #83 run before the load), anything with no card (films with no card, #38), and the table edits the camera reads
   only at start-up (each table checked in sl4; some may need the menu rebuilt after the load).

### Open

- Camera: everything above. Also whether the section-1 tail may be written at all (OMKit: section 2's tail is write-
  protected on the OM-5 II; our loader never writes section 1, its state is in section 4).
- Where component 2 lives at run time (the Frame layers' patch).
- An update card with CORE.BIN on it and OK held: OK is the bypass and also the updater's key (as on OMKit).
