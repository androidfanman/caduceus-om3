---
area: stock-reuse
through: 2026-12-19
---

# Stock routines and assets we can reuse

The index for the "Reuse the stock firmware" rule in `AGENTS.md`. Check here before you write a routine, picture or font. Add a line when you find or call a stock routine: address, arguments, return value, what it clobbers, status (camera-tested, emulator only, analysis), and the entry that shows it. Addresses are firmware 1.1 only.

## Now
- Text: one stock routine, DrawText 0x610e7818, draws every word on every screen in one font and size. Arguments and clobbers are not written down yet (stock, measured in om-emu, [design language](../../../docs/DESIGN.md)).
- Fonts: only font 1 exists on the English OM-3, and it has no "±". Stock draws "±0" as a picture (emulator only, [design language](../../../docs/DESIGN.md)).
- Pictures: strip words, cell values and labels, the 900 x 90 band and the dial signs are stock pictures, not text (stock, [design language](../../../docs/DESIGN.md)).

## Open
- Nothing else is indexed yet. Fill this in as sessions find stock routines for menus, row pages, file handling and setting storage.
