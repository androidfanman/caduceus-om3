---
date: 2026-12-29
status: camera-tested
areas: [start-up, tooling]
branch: feature/223-sd-start-up-hold
issues: [223]
---

## Boot program and OK-held update

**Result:** the OK-held firmware update is decided and run by the camera's boot program, before any of the main firmware
is loaded. The boot program carries its own complete updater. Code of ours does not run in that path, whether it is in
the main firmware or loaded from the card. It cannot stop an OK-held update. Only a write to the boot area could.

| Part | Evidence |
|---|---|
| The boot area's contents | Camera-tested: read on an OM-3 (firmware 1.1) twice, both reads identical |
| The decision, the layout, the updater | Analysis of that read. Nothing of it was run in om-emu |
| OK is the button it reads | Analysis: the pin is in both programs' pin tables. om-emu's OM-3 model lists it, and its OK pin test ran on another model |
| The update works while the main firmware boot-loops | Camera-tested before: the camera got a working build again after [crop round 7](2026-11-17-crop-round-7-the-boot-loop.md) looped at every start |

### Flash layout
The NAND is mapped at 0x40000000, with 2048-byte pages and 128 KiB blocks. The boot area is its first 0xa0000 bytes, five
blocks. The main firmware is not there: its main block is in the NOR at 0x50000000.

| Flash offset | Size | Runs at | What |
|---|---|---|---|
| 0x0 | about 0x1e00 | local RAM, entry 0x50001810 | First stage: clocks, pins, DRAM set-up, loads the second stage |
| 0xe800 | 26,522 | 0x60000200 | Second stage: bad-block table, the decision, loads one of the two programs |
| 0x36000 | 434,144 | 0x60030000 | The updater |

Block 4 is about 99 % erased. The bad-block table has three copies at flash offsets 0xfec0000, 0xfee0000 and 0xff00000.
None of the first 128 blocks was remapped on the camera read.

**The boot program's RAM addresses are its own.** It uses the same range as the main firmware, 0x60000000 up, for other
code. An address in this section means nothing in the main block.

### The decision (second stage, 0x600026c6)
1. Read pin 18, register 0x9b880680, bit 4 (0x600027b8). High means OK is not pressed: go to step 4.
2. Pin low: read bit 9 of the retained word 0x98e00000 and clear it (0x60002191). If it was 1, go to step 4.
3. Load the updater from flash offset 0x36000 to RAM and start it. **End: the main firmware is never loaded.**
4. Load the first 61,440 bytes of the main block from 0x50000000 and jump to its entry, 0x60021020. The main firmware
   loads the rest of itself.

- The check comes once, very early. Pressing OK later does nothing here.
- It does not look at the card first. Whether there is an update file is the updater's question.
- **Bit 9 skips the updater once.** The main firmware writes it in one place (0x60070bc2, called at 0x60066935 in a
  routine that looks like the power-off or restart): 1 when a state value reads 9, else 0. What 9 stands for is not
  known. The boot program clears the bit when it reads it, so the next OK-held start gets the updater.

### The updater
It has its own card, FAT and file code, and names of its own: `bc_firmup.c`, "[bc]FWUP Boot Check System". It searches
`DCOLYMP` for `E147????.BIN` and `S147????.BIN`, and has a write kind for each part of a package, the boot program included
(`TYPE_FIRMUP_WRITE_BOOT`). It ends in "Power OFF" or "Power Reboot". What it does with no file on the card was not traced.

This fits what the camera shows: an OK-held update goes straight to flashing, with no live view and no picture before it.

### The main firmware's updater is another one
The main firmware has update tasks too: FIRMUP_CLI 0x6106b87a (task 0x51), FIRMUP_LED 0x6106d71c (0x6d) and
FIRMUP_SRV 0x6106bff1 (0xf, started in USTART5 at 0x602199be, for updates from the menu or over USB). No start-up code
there was found to read OK or to start FIRMUP_CLI. They are not the OK-held update.

### What this means for our code
- **A start-up hold cannot block an OK-held update** (#223). A hold must still fail open, for the camera's normal use.
- **Our packages do not touch the boot area.** They hold no block for 0x40000000 to 0x400a0000.
- **The stock write guard refuses it as well.** 0x60021744 allows normal writes and erases only in 0x400a0000..0x41ec0000,
  0x4e420000..0x4e460000 and 0x4e820000..0x50000000. The update write, mode 0x10101, skips the guard.
- **Never write the boot area, and never use mode 0x10101.** A damaged boot area takes the OK-held update with it, and
  no other way back is known.
- **Never put an `S147????.BIN` file on a card.** The updater looks for that name. What such a file holds is not known, and a
  package can carry a boot program.

### Reading it safely
**The stock normal NAND read can write.** When a page needs more than 13 bits corrected, 0x60021d89 and 0x60022087 call
0x600219ed, which copies the block to a spare one, erases and programs flash, and rewrites the bad-block table. The usual read
calls 0x600232d1 and 0x6002332f lead there. Seen in om-emu too, with pages marked worn. Do not use them on the boot area.

What was used:
- `read_raw` 0x60021fe0: `call ..,[d2,d3,a2,a3],28`, d0 an uncached RAM address on a 16-byte boundary, d1 the flash offset,
  a0 the length. It sends page reads only. It repairs nothing and does not follow the bad-block table.
- The flash lock around each read: take 0x60023653, release 0x600236a2, d0 = 0, `call ..,[],4`.
- A check of the routines' bytes before the first read, and a start 10 s after power-on.

In om-emu, with the stock NAND code running and each flash command logged, the test made 640 page reads and no program, erase
or bad-block mark. The result was the same with every boot page marked as worn. With one routine changed, it refused to read.
On the camera: 640 pages, no read error, at most 1 corrected bit, on one page. The camera started and worked as before.

The read itself is Olympus code. It is not in the repo and must not be added. To compare another OM-3 on 1.1: 655,360 bytes, sha256
`feb1aacbc972a92ba0c4ad2b4422fbc01a1356a6de35ec465bbdda77dce50665`. Another camera may differ.

### Open
- The meaning of state value 9 behind the skip bit.
- What the updater does with no file, a bad file or a low battery.
- The pin's link to OK on the OM-3 itself rests on tables, not on a test.
- Other models and other firmware versions were not read.
