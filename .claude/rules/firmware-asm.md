---
paths:
  - "firmware/src/**"
---

# Assembly names

`tools/test/check_asm_names.py` checks rules marked (checked) on added lines, after each Edit or Write and in CI. Name an old bare value only when editing its line.

- Stock address (checked): never bare. Reuse its name: `grep -rni 0xADDRESS firmware/src`. None: data in `firmware/src/stock.inc`, or `.set` in its file if used there only. Routine or return point in `firmware/src/editor.ld`: a call to a `.set` address assembles wrong.
- `xblock.s` sees only `stock.inc`, `keys.inc`, `slot.inc` and `ext` (`firmware/build.py`). `isoblock.s` sees none of them.
- No second name for an address (checked, except expressions).
- Setting key (16-bit, read through `getter`): `KEY_NAME`, hex, in `firmware/src/keys.inc`. Never bare once named (checked).
- Setting id (`sget`, `aget`, `facade`, manager): `SID_NAME` in `keys.inc`. Never `KEY_`: small ids equal ordinary numbers.
- Look-slot field: `SLOT_NAME` in `firmware/src/slot.inc`, `(SLOT_VIGFIX,a1)` with `a1` = slot. Other base: write it, `(SLOT_BASE + SLOT_VIGFIX,a2)` with `a2` = P + 64 k. Never on a `LOOKS.BIN` or `EDITS.BIN` record, except `fw_two`'s WB shift.
- Meaning unknown: name an address by what is known, never a guess. Leave other numbers.
- Data in an address range: `/* not an address */` on its line.
- Local stack slot `(4,sp)`: number allowed.
- Data: read by its own label, never by distance from another. A block read as one has one label at its start:
  `static:unused-code` reports a label inside it as unused, and removing that data breaks the read.
- New routine: header with purpose, inputs, outputs, clobbers.

Rename or move only: build before and after. `package_sha256`, `main_sha256` and card file hashes must match.
