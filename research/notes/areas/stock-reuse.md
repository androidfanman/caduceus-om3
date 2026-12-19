---
area: stock-reuse
through: 2026-12-19
---

# Stock routines and assets we can reuse

The index for the "Reuse the stock firmware" rule in `AGENTS.md`. Check here before you write a routine, picture or font. Add a line when you find or call a stock routine: address, arguments, return value, what it clobbers, status, and the entry that shows it. Addresses are firmware 1.1 only. "unknown" means the notes do not say. No entry states what a routine clobbers beyond the calling convention (`call` overwrites MDR), so read the call sites before you rely on a register. This list came from one sweep of the notes, not all of them, and its addresses were spot-checked against the cited entries (12 of about 60). The areas menus, screen-info and start-up would add more.

## Text and fonts
- DrawText 0x610e7818: a0 gc, d0 24-byte style {colour, 2 words, h-align, v-align, 4 margins, edge}, d1 UTF-16 string, a1 box {x1,y1,x2,y2}, `call ..,[d2,d3,a2,a3],16`. Camera-tested ([row page titles](../2026-12-13-row-page-titles-in-camera-font.md)).
- DrawTextById 0x610eaf25: d0 string id, calls the string getter then DrawText. Analysis (same entry).
- Slider title gc 0x62bb6cd8: colour 13/15/15, centered, edge 7, box 409 x 61 at (245,446). Camera-tested (same entry).
- GcSetFontById 0x610f459d (id 1), font lookup 0x610f55f8: table[language] at 0x603794ec, + 74 x id. Only id 1 is filled. Camera-tested ([font table over USB](../2026-12-14-camera-font-table-read-over-usb.md)).
- String getter 0x610f56a6: `call ..,[d2],8`, d0 id returns a0 UTF-16 string. Camera-tested via the version screen ([version screen](../2026-11-18-our-version-on-the-firmware-version-screen.md)).
- Wide sprintf 0x610fc42c, wide copy 0x610fce25: arguments unknown. Analysis.

## Pictures and icons
- Picture table `*(0x60379740) + 4 x id` gives the descriptor (WB± 12545 is type 11, 82 x 30). Camera-tested ([design language](../../../docs/DESIGN.md)).
- Picture lookup 0x610f5611: d0 picture id returns the descriptor ([HS curve](../2026-11-13-the-highlight-shadow-curve-on-the-camera-s.md)).
- Picture draw 0x610eb153: d0 id, d1 / a1 x / y, (4,sp) / (8,sp) w / h. Analysis. GUI bitmap draw 0x610f784f: arguments unknown. Analysis.
- Guide picture widget place 0x61451e50 / 0x61451e58. Camera-tested ([Lightroom-order rows](../2026-12-12-picture-mode-rows-in-lightroom-order.md)).

## Menus and row pages
- Wheel screen constructor 0x61176e92, vtable 0x61452398, pointer list 0x60377954 + 4k (12 slots, none free). Analysis ([row page titles](../2026-12-13-row-page-titles-in-camera-font.md)).
- Label widget 0x6128b0fd (record type 4 uses the string getter). Analysis.
- GUI variable setter 0x610cd5c4. Camera-tested ([film rolls](../2026-11-21-film-rolls-v2-round-2-the-viewfinder-s-count.md)).
- Colour-profile descriptor table 0x615ae61c, router 0x61223ca6, child refresh 0x611b20ea. Emulator only ([emulator traces](../2026-11-04-colour-profile-editor-emulator-traces-om-emu.md)).

## Files and card
- fopen 0x608d4d22, fclose 0x608d4d2b, fseek 0x608d4fb1 (2 SET, 0 CUR, 1 END), ftell 0x608d4f47, fread 0x608d4eb7, fwrite 0x608d4da9. Camera-tested ([proven on the camera](../2026-11-04-proven-on-the-camera.md)). The camera's fopen "w" does not truncate ([curves build](../2026-11-15-per-film-r-g-b-tone-curves-build.md)).
- malloc 0x60024068 (pools up to 192 / 2112 / 16448 B, larger returns 0), free 0x6002409a. Camera-tested (same entry).
- Card gate: media word 0x603692f8 == 0xF000, get_tid 0x6003193e. Camera-tested (same entry).

## Settings storage
- Settings getter 0x60063380: d0 id, d1 0, a0 0, `[d2,d3],12`, returns the value. Camera-tested. Not safe during the capture (v0.24 reboot) (same entry).
- Setters 0x603f1b24 and the facade setter 0x61085d05. The facade is camera-tested ([Fn lever](../2026-12-04-31-fn-lever-keeps-drive-and-subject.md)).
- Validator table 0x6061912c: 1712 records of 20 B. Analysis ([arrow keys](../2026-11-09-arrow-keys-and-button-function.md)).

## Other
- Colour builder 0x60518381 (records at output + 836, stride 24). Camera-tested (proven on the camera).
- Stock 12 colour areas, table 0x606ba608. Camera-tested ([colour areas](../2026-12-17-stock-colour-areas-found.md)).
- Section loader 0x60045ed5, loaded-end word 0x60045e9c. Camera-tested (proven on the camera).
- OpenVG calls (vgCreatePath 0x617b4958, vgDrawPath 0x617b4b80, vgSetPaint 0x617b4beb, eglSwapBuffers 0x617997b3): arguments unknown. Analysis, not opened in the sweep.
