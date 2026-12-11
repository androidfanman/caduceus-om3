---
date: 2026-11-10
status: analysis
areas: [buttons-dials, releases]
branch: feature/v0.27-buttons
seq: 42
---

## v0.27 "buttons" release: plan and first research (2026-11-10; branch feature/v0.27-buttons)
- Owner: v0.27 is about customising the buttons: (1) all four arrow keys remappable (owner chose: ▲ ◀ ▼ ▶ in the
  camera's Button Function menu, each with the full Fn function list); (2) issue #30, both parts, shortcut first: a
  button function that opens the Picture Mode list ready for the dial, then a toggle that turns the front dial into a
  profile dial; (3) the front Creative Dial's positions (CRT / ART / COLOR / MONO) mappable to any profile (e.g. COLOR 1,
  FILM 3, FILM 10, FILM 11), **set in the Control Panel** (owner's choice; stored with the films on the card).
- The E-P7 project has no software shortcut to reuse (its quick access is the body's own profile switch;
  docs/LOOK_PICKER.md rejected a button cycle). Arrow keys: research/BUTTONS.md + PR #26 (▲ camera-tested).
- **Creative Dial (static + emulator):** sid **897 = the active picture-mode family**, one of the setting ids of the
  Picture Mode tables (0x6152f8a0): **901 COLOR 1-4**, **988 MONO 1-4**, **899 ART** (31 values), **898 CRT** (8),
  **900** (1 value; which physical position, if any, is not known). The routine at 0x602168c5.. ("picd_00n!" debug
  strings 0x602ecfab..) reads the dial with 0x601780e5(0x02021906) and sets 897 (`call 0x603f0324`, d0 897, d1 family):
  1 -> 900, 2 -> 899, 3 -> 898, 4 -> 901, 5 -> 988. Seen so far in a power-on path; whether the same code runs when
  the dial is turned is not known yet.
- om-emu: the dial is several group-4 switch bits (codes 0x1906..0x1909, set through the G4SET producer). A local
  om-emu change (`OM_SWITCH_POS`, `POSITION_SWITCH_LISTS` in src/lab/play.mjs; not in this repo) picks the power-on
  position: GetValue(897) then reads 988 / 901 / 898 / 899 / 900 for positions 0..4 (emulator only; the mapping of
  emulator positions to the physical labels is not checked). Turning it at run time (`cdial:K` in
  research/upkey/drive.mjs) does not reach the firmware yet (group 4 needs the G4SET path).
- Plan for the dial (analysis): Control Panel stores a target per position (stock / COLOR k / FILM j / MONO k);
  firmware hooks where 897 is set from the dial and, for a mapped position, sets family 901 and loads the target the
  way `fl_set` does for a film. Open: the run-time dial handler, what the Picture Mode list shows on a mapped position,
  and where the mapping lives (LOOKS.BIN header bytes 20..31 are zero and preserved, or a new file).
- Owner: the OM-3's Creative Dial has exactly **4 positions** (so family 900 is not a dial position).
- Logging build dl8 ("debug log 5, dial"): each event also records GetValue(897) (+12) and the log names it
  ("Creative Dial family: COLOR / MONO / ART / CRT"). Emulator: power-on position 1 -> COLOR (pm 54, FILM 3), position 3
  -> ART (pm 29). dl8: E1479999.BIN 20ca50c6…, GUIDES.BIN 7e966925…. Camera test: turn the dial to each position with
  the camera on, half-press at each; the log shows whether a run-time turn changes 897 and which position is which.
- **Camera (dl8, 2026-11-10): the family follows the dial at run time** (one power-on, 16 events, 4 per position):
  900 (picture mode 21) -> 899 ART (pm 40) -> 898 (pm 1) -> 901 COLOR (pm 55 = COLOR 2, FILM 9). Never 988. Owner asked
  to turn CRT -> ART -> COLOR -> MONO; which physical position gave which family is being confirmed with the owner
  (the order seen does not match that request one to one). So the hook can be on the run-time 897 change.
- **Camera (dl8, second run, owner turned CRT -> ART -> COLOR -> MONO, 4 events each): CRT = 900 (picture mode 21,
  Color Creator), ART = 899 (pm 40), COLOR = 901 (pm 55 = COLOR 2, FILM 9), MONO = 988 (pm 57).** So the four physical
  positions are 900 / 899 / 901 / 988, and each turn changes 897 at run time. The first run's 898 (8 values, pm 1)
  group is unexplained (the owner skipped MONO there); 898 is not one of the dial's positions in this run.

### Creative Dial mapping, test dm6 (2026-11-10; emulator only)
- Run-time path (om-emu `inject:1906=V`, V 1..5 = CRT 900, ART 899, 898, COLOR 901, MONO 988; trace): the dial handler
  0x610934f5.. maps the position to a family, reads GetValue(897) (0x61093558) and skips when equal
  (`cmp d2,d0; beq` at 0x6109355f), else facade SetValue(897, family) (0x6109356f) -> our `sl_set` with d0 897.
- Build: `sl_set` -> `sx_set` (ext12; 901 -> fl_set as before). 897 with a mapped position (`dm_map`, fixed for the
  test: CRT -> COLOR 1, ART -> FILM 3, COLOR -> FILM 10, MONO -> FILM 11) and the films loaded (`dm_ok`): the manager
  sets 897 <- 901, then fl_set loads the target (same SetValue context, as the Picture Mode list). `.hook_dmg`: the
  handler's beq at 0x61093560 -> displacement 2 (never skip), because after a mapped position 897 is already 901 and
  turning to the COLOR position would otherwise do nothing. (MN10300 branch displacements count from the branch
  itself: displacement 0 looped forever in om-emu, fault 7.)
- Dead end: replacing the handler's GetValue call (0x61093558) with a call to our code made om-emu stop at start-up
  (SCPU command 0x20041001), even when our code only tail-jumped to the stock getter, from ext12 or ext11. Not
  understood (likely the emulator, not the firmware); the one-byte branch change avoids that site.
- om-emu (dm6, debug log): ART -> FILM 3, CRT -> COLOR 1, COLOR -> FILM 10, MONO -> FILM 11, COLOR again -> FILM 10,
  ART -> FILM 3. Each switch saves the selection (edits waiting -> saved). The first log event after power-on read
  picture mode 0 / family 0 (once; later events right). dm6: E1479999.BIN 43a39e9e…, GUIDES.BIN 27ba6c70….
- Not done: power-on on a mapped position (start-up sets 897 before the films load: stock until the first turn),
  MONO targets, restoring the user's own COLOR choice on an unmapped COLOR position, the Control Panel setting.
- **Camera (dm6, 2026-11-10): the Creative Dial mapping works** (owner: "worked like a treat"). Log, 42 events in one
  power-on: COLOR 1 (pm 54) -> FILM 3 -> FILM 10 (pm 55) -> FILM 11 (pm 56), each switch "edits waiting yes -> saved";
  family reads COLOR throughout (897 = 901, as designed); card files all match. The first-event glitch seen in om-emu
  did not show. Eject note: Finder's Eject (button and File menu) did nothing while the card was a connected folder of
  this session; the owner ejected it himself.
- Next: the map from the Control Panel (stored with the films), power-on on a mapped position, MONO targets, and
  whether the COLOR position should go back to the user's own COLOR choice when unmapped.
- Owner: an unmapped position goes back to what it was before. dm7: `dm_own` keeps the owner's own COLOR choice
  (`dm_cur`: GetValue(901) -> COLOR k, P+LIDX+k -> FILM 5k + n) the first time a mapped position replaces it; an unmapped
  COLOR position loads it back (same manager + fl_set path) and clears it. Kept in RAM only (lost at power-off).
  Fixes: `dm_ok` no longer clobbers a1 (the SetValue's mode; dm6 did, without a visible effect); the stock path after
  `dm_ok` puts the family back in d1 (dm6 passed d1 = 0/1 to the manager when the films were not loaded).
- om-emu (dm7, test map CRT -> FILM 3, ART -> FILM 10, COLOR / MONO unmapped; start FILM 1): FILM 1 -> CRT FILM 3 ->
  COLOR FILM 1 -> ART FILM 10 -> CRT FILM 3 -> MONO (stock MONO, pm 57) -> COLOR FILM 1. dm7: E1479999.BIN 9dc1ae2a…,
  GUIDES.BIN dc9c2c9a…. Emulator only.
- **Camera (dm7, 2026-11-10): works.** 26 events: CRT FILM 3 -> COLOR FILM 18 (the owner's own pick) -> ART FILM 10 ->
  MONO (stock MONO, pm 57) -> COLOR FILM 18 again. Card files all match. Owner: no need to eject the card.
- Owner (2026-11-10, changes the earlier choice): the dial map should be set **in the camera**, in the Custom Menu
  (cog wheel) where the other button functions are set, not in the Control Panel. Plan: build it on the same menu
  work as the arrow keys (PR #26 added the ▲ row to Button Function: row list, item-info record, validator, picker).
  Until then the test map stays fixed in the firmware.

### v0.27 arrow keys, test ak2 (2026-11-10; emulator only)
- Owner chose: ▲ ◀ ▼ ▶ in the stills Button Function menu, each with the full list. Built into firmware/ (editor.s "v0.27
  arrow keys", build.py), from PR #26 (ryanbughuang, camera-tested ▲) and research/BUTTONS.md.
- **List (ar_list, 48 codes)**: the Fn buttons' 50 without the six that cannot work from an arrow (PR #26 camera test 2:
  Magnify 3352, Multi Function 436, HDR 471, High Res 755, Live ND 1709; plus Live GND 2166, same mechanism as ND),
  plus the arrows' own Flash 16, Drive 3265, Power Zoom 3409, Touch Lock 425. Names: action table 0x612f17e0 (name id =
  action + 1) and the label pictures (viewed in om-emu, not kept). Value labels: ar_lab, from 0x615685d4 (Fn) and
  0x6156855c (arrows). The picker grid (55 codes, shared by every stills key) already holds all 48.
- **Records**: validator of 53 / 51 -> ar_list (96 B); ▲ 50 takes sid 1957's validator record, row 0x6150ce78 and picker
  descriptor 0x615c73ec (key 4), as PR #26; ◀ 52 takes sid 572's (validator 0x6061a338, row 0x6150cf08, descriptor
  0x615c747c, key 10): buttons of other OM bodies, not on the OM-3. Real table slots, so nothing indexes past the
  1712-record table. Picker title icons 0x6139e26c index = key (4 -> ▲ 0x7fe0, 10 -> ◀ 0x7fe1; both blank in stock).
  Rows (mode 365) -> ar_rows [47, 48, 1292, 49, 1964, 158, 50, 52, 53, 51, 56]; item-info tree 2 -> ar_items (11; ▲ / ◀
  copies of ▶'s with our pictures; ▲ ◀ ▶ ▼ label list ar_lab, 48).
- **Rules** 0x605d9b80 (50) and 0x605d9b94 (52): third branch (Direct Function) dropped, so the assigned value stays.
  **ar_get** (.hook_ag at 0x610833b3, the dispatcher's value read): 50 / 52 by sid 158: Direct -> assigned; [·:·] -> 85;
  Off -> 3200 (▲) / 85 (◀, stock). **Release events**: the 7 states 0x5900, 0x5911, 0x5917, 0x591b, 0x5927, 0x5936,
  0x593a (the only ones with ▼ / ▶ release handlers but no ▲ / ◀) get {0x100000b / 0x1000013, 1, 1, handler} (ar_blk);
  the other 23 such states already handle all four releases alike.
- **Pictures**: ▲ / ◀ are our own drawing (firmware/mkicons.py arrow_picture: a white triangle with a grey edge, 40 x 40),
  served by ar_ic (.hook_ic -> ar_ic -> ic_get).
- **Bug found: `call 0x6...` / `jmp 0x6...` with a raw address assemble to a wrong target** (displacement from the
  section start: 0x61085dbb became 0xc1fe1c00). Camera functions must be named in editor.ld (ar_getv, ar_vget,
  ar_vback). This was also why the dial hook at 0x61093558 stopped om-emu at start-up (SCPU command 0x20041001).
- om-emu: Button Function shows ▲ and ◀ rows; with ✥ = Direct Function the ▲ picker opens the full grid ("▲ : Exposure
  Comp."), ◀ picker likewise; ◀ = Preview is stored (GetValue(52) = 106) and kept after leaving the menu. Cosmetic:
  the body diagram's pointer for ▲ / ◀ points at the ▶ key; the ✥ choice still reads "±/[·:·]/▶/▼".
- ak2 (also has the dial test map dm7): E1479999.BIN 347a1d1f…, GUIDES.BIN 6f81fdef….
- **Camera (ak2, 2026-11-10): works** (owner, photos): ▲ ◀ ▶ ▼ rows, pickers and assignments. To fix (owner):
  1. ▲ / ◀ icons too small. The camera's ▼ (0x776) spans x 2..37, y 9..32, ▶ (0x777) x 10..33, y 2..37 (40 x 40, fill
     13, outline 7, edge 9); ours were 22 px. mkicons.arrow_picture redrawn at that size and in those colours (our own
     drawing).
  2. The body diagram beside the list does not line up: each item-info record names a whole diagram picture (+20:
     0x3f7b..0x3f83 << 16 | 3, 422 x 446, highlight and leader line drawn in), ▲ / ◀ copied ▶'s (0x3f81). The leader
     line ends at the row's place on its page (7 rows a page), so inserting ▲ ◀ before ▶ also moved ▶, ▼ and L-Fn off
     their lines. Plan: diagrams for ▲ ◀ (and redrawn ▶ ▼ L-Fn lines) made at build time from the user's own stock
     pictures (never stored in the repo), as frames.py does for component 2.
  3. Owner: keep the camera's own Direct Function (▲ = Exp comp, ◀ = AF area, ▶ ▼ assignable) and add the
     all-four-keys mode as a **fourth ✥ option** (sid 158 value 3) instead of changing Direct Function.

### v0.27 arrow keys, test ak5 (2026-11-10; emulator only)
- **Fourth ✥ option "Direct Function, All Keys"** (owner): sid 158 keeps its stock values 0 / 1 / 2 (about 40 code sites
  read it). The option is stored as 158 = 2 plus a flag in sid 1966 (a button of other OM bodies: key-table event 0x54,
  none on the OM-3; 3341 = on, 3200 = off). Write: the menu's facade SetValue(158, v) reaches `sl_set` -> `sx_set` ->
  `ar_s158`: flag by the manager (1966), then 158 = v (3 -> 2) as stock (MDR restored from (68,sp) for sl_set0).
  Read: `sl_get` -> `ar_sget` answers 3 only to the ✥ choice screen and the list's value cells (callers 0x611b24f7,
  0x611b6c44, 0x611b43ad, 0x611f2707); everything else still reads 2. Validator 158 -> ar_v158 [0, 2, 3, 1]; the item
  record's labels -> ar_l158 (4); the choice screen's picker variant 0x61571c48 (key 6): count 3 -> 4, its title /
  picture / help lists -> ar_vt / ar_vp / ar_vh with ours third (title "Direct Function, All Keys", our string ST_AR
  0x7f08 via `ar_st` on .hook_str; picture 0x7fe2, our ▲◀▶▼ drawing, 104 x 40; Direct Function's help text).
- `ar_get`: Direct Function without the flag = the camera's own (▲ Exp comp 3341, ◀ AF area 85); with it, the
  assigned functions. The ▲ / ◀ rules stay without their Direct branch, so an assignment is kept either way.
- **Diagrams**: the item records' 422 x 446 body pictures are not in the firmware file as stored (not found in any
  decoded component; the camera unpacks its resources at start-up), so they cannot be redrawn at build time. Rows
  back in the camera's order with ▲ ◀ last (Fn .. ✥, ▶, ▼, L-Fn, ▲, ◀): ▶ / ▼ / L-Fn keep their own pictures and lines;
  ▲ / ◀ show ✥'s (whole pad highlighted; its line meets the list a little off). Exact ▲ / ◀ pictures would need
  run-time drawing.
- ▲ / ◀ icons now the camera's size and colours. om-emu: choice screen with four boxes, our option chosen and shown
  again on reopening; ✥ row shows ▲◀▶▼ in All Keys and the stock picture in Direct Function; 158 = 2, 1966 = 3341.
- ak5 (also the dial test map dm7): E1479999.BIN 24c5b3f3…, GUIDES.BIN a4bd2a91….
- **Camera (ak5, 2026-11-10)**, owner photos: the fourth option works; to fix: (1) with plain Direct Function the ▲ / ◀
  rows must be inactive (grey) as ▶ / ▼ are outside Direct Function; (2) the diagram lines for ▲ / ◀ still miss, and
  the owner does not want ▲ ◀ apart from ▶ ▼ (rows back to Fn .. ✥, ▲, ◀, ▶, ▼, L-Fn wanted, all lines right).
- Greying, not found yet (om-emu): while the list redraws, no facade method is called with sid 53 except the getter
  (from 0x611f2707). RANGE traces with value 53: GUI 0x610c34ad.. (a 435-entry search), 0x610c31c8 -> 0x610c71de ->
  0x610c7791 (d0 3, d1 53), 0x610f49cd loop, 0x611f2527 (row lookup by sid), 0x611af95f / 0x611f6b39 / 0x61203125
  (53, 10). Next: what makes ▶ grey under [·:·] (compare the two modes' traces), then answer "inactive" for 50 / 52
  unless 158 = 2 and the 1966 flag.
- Diagrams: plan to build the ▲ ◀ ▶ ▼ L-Fn pictures in the firmware at start-up (the stock pictures are only in RAM):
  decode a stock 422 x 446 type-11 stream row by row, move / erase / redraw the highlight and leader line by geometry
  measured from the stock pictures (numbers only, no graphics in the repo), encode into ext12 buffers, serve by ar_ic.
- Greying, more (om-emu, 2026-11-10): om-emu greys ▼, ▲ and ◀ under [·:·] (▲ / ◀ follow the same stock logic as
  ▶ / ▼). ▶ / ▼ have no rules; ▲ / ◀ rules (0x605d9b80 / 0x605d9b94, 20 B {u16 target, u16 3200, branches, 3}) are
  value maps, not greying: branch = {condition {sid 158, value}, 1, map, word}; map = 3 x {u16 to, u16 from}
  (e.g. Off: 3341 / 85 / 3200 -> 3200), so other values survive. Traces by sid 53 and by item 733 show no per-row
  "active" query that differs between [·:·] and Direct (only 0x610c755c.. in Direct). 0x611f26eb is a generic
  "value of sid" cell reader (facade +12), so it is not the greying either. The greying is still to be found.

### v0.27 arrow keys, test ak6 (2026-11-10; emulator only)
- **Owner (after ak5): drop the camera's own Direct Function arrows and keep only ours.** ✥ back to the camera's three
  options; Direct Function now means all four keys run their assigned functions and is shown with our ▲◀▶▼ picture
  (0x7fe2) in the item record's labels (ar_l158) and on the ✥ choice screen (picker variant 0x61571c48 picture list ->
  ar_vp). Titles, help text and values stay the camera's. This also settles the greying: ▲ / ◀ grey under Off /
  [·:·] by the stock logic, as ▶ / ▼, and are active under Direct Function.
- Removed: the fourth option (flag sid 1966, ar_sget / ar_s158, sl_get / sx_set 158 branches, ar_st string hook and
  ST_AR, validator change, variant count 4). `ar_get`: 158 = 2 -> assigned value; [·:·] -> 85; Off -> 3200 / 85.
  sid 1966 is no longer read (a camera that ran ak5 may keep 3341 there; harmless).
- Rows: Fn, REC, ◉, CP, AF-ON, ✥, ▲, ◀, ▶, ▼, L-Fn (owner: arrows together). The body diagram lines for ▲ ◀ ▶ ▼ L-Fn
  are off by two rows; fixing them needs run-time drawing (polish, later).
- om-emu: three boxes (Off / ▲◀▶▼ / [·:·]); ✥ row shows ▲◀▶▼; with Direct all four rows active, ▲ under [·:·] grey;
  ▲ set to Keystone Comp. -> GetValue(50) = 682, 158 = 2.
- ak6 (also the dial test map dm7; firmware/VERSION "v0.27-dev (arrow keys 4)"): E1479999.BIN 719ab357…,
  GUIDES.BIN fc5e3faa….
- **Camera (ak6, 2026-11-10): works** (owner: "that works great"). Next (owner): the Creative Dial mapping as rows in
  the same Button Function menu; then polish (diagram lines etc.).

### v0.27 Creative Dial rows in Button Function, test dr1 (2026-11-10; emulator only)
- Owner: set the dial map in the camera's Button Function menu. Four rows after L-Fn: **CRT, ART, COLOR, MONO**, each
  a button setting of other OM bodies that has row (0x6150ce18), item descriptor (group 8) and picker entries but no
  OM-3 key: CRT -> sid 571 (item 735, key 9), ART -> 54 (737, key 11), COLOR -> 55 (738, key 12), MONO -> 1966 (739,
  key 13). 54 / 55 / 1966 keep their validator records (list -> dm_list); 571 has none and takes 1967's (an unused
  movie button). No rule found for any of them (the rule run at 0x605d9b58, 25 records).
- Values DV0 3800 + code (0 Normal = the position's own mode, 1..4 COLOR k, 11..30 FILM 1..20): 25 options. Picker
  variants of keys 9 / 11 / 12 / 13 -> count 25, titles dm_tit (Normal / COLOR k / the film's name, ST_F0 + n),
  cells dm_lab (Normal 616 / "COLOR k" / "FILM n", our strings 0x7f48.., 0x7f50..), help dm_hlp (our text). Item
  records: copies of Fn's (its diagram for now) with our icons and dm_lab. Picker title icons (list 0x6139e26c, index
  = key; 9 / 11..13 were blank) and row icons: our boxed words CRT / ART / COLOR / MONO (mkicons.dial_label, ids
  0x7fe3..0x7fe6 through ar_ic), in the style of the camera's L-Fn / AF-ON names.
- `dm_get` (sl_get, the facade read for the four sids): the stored value via sget, anything not ours (other bodies'
  defaults, e.g. 1966 = 3341 left by ak5) reads Normal. `sx_set` reads the position's row instead of the fixed dm_map
  (removed).
- om-emu (sess7: drive.mjs does not start the worker, so its films never load): rows show "Normal"; CRT -> FILM 3
  picker title "Kodachrome 64", row "FILM 3"; ART -> FILM 16; dial CRT -> Kodachrome 64 (FILM 3), MONO -> stock
  MONO 1, COLOR (unmapped) -> back to the user's own COLOR 1, ART -> FILM 16. Not checked: power-off persistence;
  power-on on a mapped position is still stock until the first turn (known, dm6).
- dr1 (firmware/VERSION "v0.27-dev (dial rows 1)"): E1479999.BIN d06dce5b…, GUIDES.BIN e7ec47d8… (LABELS / TONES / BUNDLES as ak6).
- **Camera (dr1, 2026-11-10): works** (owner: "its works!!!!!!!"). Next: the polish round (body diagram lines for the
  arrow and dial rows, power-on on a mapped position, icon look), then #30.
- Owner (dr1): films stay set after power-off and on (camera). The dial rows' values "look slightly off" next to the
  stock rows; #30 waits until the buttons are polished.

### v0.27 polish 1, test dr2: the dial rows drawn like the camera's own (2026-11-10; emulator only)
- Stock row values are mostly pictures (type 0xc; strings only for a few, e.g. Off / ISO). Measured from the camera's
  pictures (viewed in om-emu, not kept): value pictures 40 px high, letters filled 13 with a 1 px outline 7 and a 1 px
  rim 8 / 9, cap ~31 (camera "Test" 0x31); button names (L-Fn 0xa4d, AF-ON 0x282c) a box 13 with border 7 and rim 8,
  the word in 7, cap 28 (rows 6..33), ~4 px strokes. dr1 used strings (thin menu font) for the values and thin
  smaller words in the icons.
- mkicons: `dial_label` (cap 28, DejaVu Sans Condensed, solid strokes) and `value_picture` (the value style) for
  Normal / COLOR 1-4 / FILM 1-20: ids 0x7fe7..0x7fff via ar_ic (descriptors ar_d7..ar_d31, ~74 KB of streams in
  ar_pay). Row values and picker cells use the pictures; picker titles keep strings (film names), as stock titles.
- om-emu: CRT / ART icons match L-Fn's size and weight; "FILM 3" / "Normal" / "COLOR 1" match "AF Stop".
- dr2 (VERSION "v0.27-dev (dial rows 2)"): E1479999.BIN 8411b7b8…, GUIDES.BIN fd06a697… (LABELS / TONES / BUNDLES as ak6).
- Card-copy mistake (2026-11-10): the ak6 copy also wrote the build's neutral BUNDLES.BIN over the owner's card file
  (the camera's saved Extras-wheel settings). By dr2 the card's BUNDLES.BIN was camera-written again (37 bytes differ
  from neutral; BUNDLES.NEW / .BAK present). Owner told. Rule added to CLAUDE.md: never copy BUNDLES / LOOKS / EDITS.

### v0.27 polish 2, test dg1: body diagrams with the right highlight and line (2026-11-10; emulator only)
- Owner: fix the lines and highlights; the CRT / ART / COLOR / MONO rows should point at the Creative Dial on the
  camera picture and highlight it.
- The stock diagrams (ids 0x3f7b..0x3f83, 422 x 446, format 14, type-11 runs with 8-bit values; background 33, line
  63 (4 px, 2 px clear margin where it crosses the drawing, corner radius ~17), highlight 80) exist only in RAM (picture
  table *(0x60379740) + 4 id). Views: 0..2 top (Fn, REC, |o|), 3..7 back (CP, AF-ON, pad, right, down), 8 side (L-Fn).
  The line ends at x 420 on rows 29 + 64 pos .. +3 (pos = the row's place on its 7-row page); the menu draws the
  short link from x 455 to the list at the selected row's height.
- Rows now: Fn REC |o| CP AF-ON ✥ ▲ | ◀ ▶ ▼ L-Fn CRT ART COLOR | MONO. Stock pictures stay for Fn..✥; ours for ▲ (6),
  ◀ (0), ▶ (1), ▼ (2), L-Fn (3), CRT (4), ART (5), COLOR (6), MONO (0).
- `dg_get` (ar_ic, ids 0x7fd0..0x7fd8; item records +20) composes them at run time by firmware/diagrams.py programs:
  clean back view = CP's picture with its dot / line area (x 258..422, y 140..229) from the pad picture; clean top view
  = Fn's with x 342..422 from |o|'s (y 27..150, 167..330) and REC's (x 342..370, y 150..167); arrow highlights copied
  from the pad picture's arms (▲ x 310..341 y 238..265, ◀ x 294..317 y 262..286) and the ▶ / ▼ pictures; the
  side view's own line cleared (it ran through empty space; the one outline it crossed is joined by a bridge op);
  new lines = fills + our corner stamps; the Creative Dial = the knurled block at the front of the top view
  (x 276..315, y 270..284), highlighted with our rounded box (colour 80). Decoding / encoding per row (runs within a
  row), two 64 KB buffers in ext12 (the last two pictures kept), stock picture as fallback. ext12 now 236 KB of 256.
- Bug on the way (emulator): frames `call f,[d2,d3,a2,a3],4/8` (N must count the 16 B of saved registers) broke the
  caller's stack; now 20.
- om-emu: all nine pictures show with the line meeting the selected row; the composed streams for ▲ and ◀ are
  byte-identical to diagrams.compose + encode (the Python reference). To confirm with the owner: that the highlighted
  block is the Creative Dial.
- dg1 (VERSION "v0.27-dev (diagrams 1)"): E1479999.BIN 293ec7c0…, GUIDES.BIN ed6e2d3a… (LABELS / TONES as ak6).
- **Camera (dg1, 2026-11-10):** lines and highlights line up and look good (owner; the highlighted Creative Dial
  accepted), but the menu hangs slightly when moving onto those rows, most on a page change. om-emu: one composition
  per cursor step (counter dg_cnt), so it is the work itself (~4-5 M instructions a picture: every pixel of up to three
  pictures decoded and encoded).
- dg2: the base picture's runs pass through as they are outside the span the ops touch in each row (dg_run modes: put
  runs / write pixels / skip); only the span is decoded, changed and encoded; the other sources are decoded only up to
  their last row (header u16 5 + k); the cleaning rectangles tightened to the old dot and line. Estimated work per
  picture 1.2-3.3 M (about 2x less). om-emu: all nine pictures pixel-identical to diagrams.compose (decoded memory).
  dg2 (VERSION "v0.27-dev (diagrams 2)"): E1479999.BIN 2d4fd57b…, GUIDES.BIN 782c0fae….
- Instruction counts (om-emu, drive.mjs `run:ADDR:D2:A3`, which calls dg_build directly and counts steps; `PROF=file`
  with a `:p` suffix writes a per-PC histogram): dg1 6.6-10.0 M a picture, dg2 2.6-5.0 M. dg2 was not sent.
- dg3: the output is the base picture's stream itself, copied word by word (5 tokens a 64-bit word), with only each
  row's span re-encoded; the new span gets as many tokens as the old one modulo 5 (`dg_pad` splits runs), so the rest
  of the stream stays word-aligned and is copied as words again. Row starts: `dg_rix` (447 u16 per stock picture:
  word offset | slot), made once per power-on by `dg_prep` (stock runs never cross a row's end: checked for all nine).
  `dg_seek` skips whole words by adding their 5 run nibbles (WSUM); other pictures' pixels are read only for the
  op's own row segment (no full decode). Counts: 0.6-1.3 M a picture (first visit 0.9-1.7 M with the row index),
  ~8x less than dg1. All nine pixel-identical to diagrams.compose (om-emu). ext12 240 KB of 256.
  dg3 (VERSION "v0.27-dev (diagrams 3)"): E1479999.BIN 65141864…, GUIDES.BIN 9c60d9cb….
- **Camera (dg3, 2026-11-10): "it works wonderfully"** (owner): no hang left; lines and highlights right.
- Owner (dg3, camera): the movie Button Function menu is untouched. Correction after a retest: powered on with the
  Creative Dial on a mapped position, the film loads only after a half-press; owner wants it seamless (#30 tabled).

### v0.27 dial mapping at power-on, test db1 (2026-11-10; emulator only)
- Why: the camera sets 897 (the dial's family) at start-up before the films load, so `sx_set`'s `dm_ok` sent it the
  stock way; nothing set 897 again until a dial turn (on the camera a half-press did; not seen in om-emu).
- `dm_boot`, called by `pf_load` right after the films are published (LPTR, fl_mk2; HLS_EVENT task, STATE already
  valid): GetValue(897) (ar_getv) and, for a dial family (900 / 899 / 901 / 988), SetValue(897, that family) through the
  facade setter 0x61085d05 (`ar_setv`, the call the dial handler makes at 0x6109356f), so `sx_set` maps it now.
- om-emu (sess7 gained `get:SID`; films load at the first half-press there, at power-on on the camera): test build with
  every row = FILM 3: powered on at CRT, ART or COLOR -> 897 = 901 and COLOR 1's look = 3 once the films load. Real
  build (rows Normal): CRT stays 900; after CRT -> FILM 3 in the menu, the dial turns map as before.
- db1 (VERSION "v0.27-dev (dial power-on 1)"): E1479999.BIN 5e35a488…, GUIDES.BIN e38aa7cc….
- **Camera (db1, 2026-11-11): works** (owner: "that worked great"): a mapped position loads its film at power-on
  without a half-press; Normal positions come up as before.

### v0.27 the film's name in the JPEG's EXIF, test ex1 (2026-11-11; emulator only, by a direct call)
- Owner: add the EXIF work talked about earlier (research: "EXIF research, step 2" above).
- `.hook_ex` at 0x60457578 (the per-shot fill, after Artist / Copyright; both branches reach it): `jmp ex_hook`
  (8 bytes replaced: `mov (8,sp),a0; movhu (37666,a0),d0`, redone before `jmp 0x60457580`). `ex_hook` keeps d1 / a1 /
  d2..a3 / MDR; `ex_fill` (a0 = the block): picture mode the capture way (getter 0x60063380: 38017, 6 -> 40209; 11 =
  COLOR, number 63153 1..4 -> k; the facade ids such as 111 read 0 there), film j = fl_film, fl_has; then
  ImageDescription (block + 0x5a8, 32 B) = "FILM n Name" + zeros, UserComment (block + 3972, 117 chars) =
  "Caduceus OM-3: FILM n Name" + spaces. No film: ImageDescription back to the stock bytes (copied from the first block
  seen), UserComment 117 spaces (as the set-up writes).
- om-emu (sess7 `run:ADDR:D2:A3:A0` calls ex_fill on a scratch block; the emulator cannot take a photo): COLOR 1 own
  -> blank; CRT mapped to FILM 3 -> "FILM 3 Kodachrome 64" / "Caduceus OM-3: FILM 3 Kodachrome 64"; back to COLOR
  (own) -> blank again. Not tested: the hook during a real shot (camera), what apps show.
- ex1 (VERSION "v0.27-dev (exif 1)"): E1479999.BIN 1248a059…, GUIDES.BIN 1bf6cb72….
- **ex2: the film's settings as a short code** (owner: "the user comment that will show the film settings; short"):
  UserComment = "Caduceus FILM n Name cd1.<39 characters>" (~73 characters). cd1 = the film's LOOKS.BIN record bytes
  0..56 (all a look sets: wheels, WB, tone, Contrast / Sharp / Shading, Extras, NR, VigFix, Grain, split toning), one
  nibble each (value & 15; unsigned: 36, 48..51, 53, 55), two to a byte, base64url, no padding (`ex_cd1`; reference
  `firmware/cd1.py`). The Control Panel reads it back (`recordFromCd1` / `lookFromCd1` / `encodeCd1` in om3.ts):
  pasted into the import box, or a camera JPEG opened with the file button (it finds "Caduceus ... cd1." in the
  file's first 256 KB); the film lands like a shared op1_ look. Tests: webapp/tests/cd1.test.ts.
- om-emu: CRT -> FILM 3: "Caduceus FILM 3 Kodachrome 64 cd1.EAAA_wERAP8A_w__MUQRMxAAEQ8CAOAAABAGEBA", equal to
  cd1.encode of that record from the card's LOOKS.BIN, and it decodes back to the same 57 bytes. Bug on the way: ex_cd1
  first called after a2 had become the EXIF block (a fault loop in om-emu); now right after the name, while a2 = P.
  ex2 (VERSION "v0.27-dev (exif 2)"): E1479999.BIN ddf84558…, GUIDES.BIN b6b03efd….

### v0.27 dial rows redone: each position picks a mode and keeps its own COLOR choice, test dr3 (2026-11-11; emulator only)
- Owner (found while testing): a position set to FILM 20 is stuck on FILM 20. Wanted instead: each position set to
  CRT / ART / COLOR / MONO, the film picked in the COLOR menus as usual, and each position remembering its own choice
  ("in theory all 4 positions set to COLOR, each a different film sim").
- Rows (571 / 54 / 55 / 1966): values DV1 3900 + 0 Normal (its own mode), 1 CRT, 2 ART, 3 COLOR, 4 MONO (dr1 / dr2
  values read as Normal); value pictures Normal / CRT / ART / COLOR / MONO, titles our strings 0x7f48.. (CRT .. MONO).
- Memory: unused movie buttons with validator records: 1958 / 1277 / 1275 / 1284 = each position's COLOR choice
  (PV0 4000 + the dm_cur code: 1..4 COLOR k own, 11..30 FILM n), 1285 = the last position (LV0 4100 + 0..3); written with
  the manager from sx_set, so the camera keeps them (persistence across power-off: to be confirmed on the camera).
- `dm_turn` on each dial event (sx_set, family -> position p): the position the dial was on (1285) keeps the COLOR choice
  now on the camera when its mode is COLOR; p becomes the last one; p's mode: not COLOR -> that family the stock way;
  COLOR -> 897 = 901 and p's own choice back through fl_set (the old 55 path), or as it is when p has none yet.
  dm_boot (power-on, after the films) runs the same through the facade.
- om-emu (sess7 gained `sget:SID` and `setv:SID=VAL`; 901 reads / writes from the debugger hang there, so films were
  picked on the super control panel: OK closes the dial's screen, OK opens the panel, `sub+N` steps): CRT and MONO rows
  -> COLOR; COLOR position -> FILM 19, CRT -> FILM 18, MONO -> FILM 17; turning back: COLOR shows Astia 100F (FILM 19),
  CRT Fuji Eterna (FILM 18), MONO Vision3 250D (FILM 17), ART Pop Art (stock); memory 1275 / 1958 / 1284 = 4029 / 4028 /
  4027.
- dr3 also carries the EXIF ex2 code. VERSION "v0.27-dev (dial modes 1)": E1479999.BIN 380771bc…, GUIDES.BIN 77b3fc6b….

### v0.27 photo code renamed om3.1 and widened to the whole record, test dr4 (2026-11-11; emulator only)
- Owner: codes must keep working across updates, both ways. cd1 carried bytes 0..56 only, so a future setting had no
  room. Now `om3.1.` + 43 characters = all 64 bytes; rule: new settings go into the spare bytes 57..63 with 0 = off (an
  older reader skips them, a newer one reads an old code as off); only a change that cannot follow that is om3.2.
  The camera is in the name (owner asked about the E-P7): an E-P7 code would be its own (e.g. ep7.1.) with the same
  text layout. Spec: docs/PHOTO_CODE.md; reference firmware/photocode.py (cd1.py removed); Control Panel
  recordFromPhotoCode / lookFromPhotoCode / encodePhotoCode, tests webapp/tests/photocode.test.ts.
- om-emu: FILM 19 picked on the super control panel -> "Caduceus FILM 19 Astia 100F om3.1.AAAAAAAAAQAAAAAADwAAEQAAAAAPABDwABAAAAAAAAA"
  (77 characters), equal to photocode.encode of that record; decodes back to the same 64 bytes.
- Proposal for cakelesscoder (not sent; the owner's call): see the reply of 2026-11-11 and docs/PHOTO_CODE.md.
- dr4 (VERSION "v0.27-dev (dial modes 1, photo code 2)"): E1479999.BIN 296fce57…, GUIDES.BIN b829ec4b….

### Camera results dr3 and the fix dr5 (2026-11-11)
- **Camera (dr3): EXIF works.** Two owner photos (read for the two text fields only, copies deleted): ImageDescription
  "FILM 9 Velvia 50" / "FILM 18 Fuji Eterna", UserComment "Caduceus FILM 9 Velvia 50 cd1.<39>" etc. (the cd1 form,
  replaced by om3.1 in dr4 before any release).
- **Camera (dr3): the dial modes work, but** after moving the dial while the camera was off, power-on lagged badly,
  and once the camera half froze (live view on, nothing else; it would not switch off; battery pulled).
- Likely cause (analysis): dr3's power-on path (dm_boot, HLS_EVENT task -> facade SetValue -> sx_set -> dm_turn)
  wrote settings with the manager (the last position 1285 and the previous position's COLOR choice) from that task;
  db1, which only set the family and loaded the film there, was fine on the camera.
- dr5: no setting is written at power-on or on a dial turn. `dm_turn` only reads (position -> mode -> its choice) and
  keeps the position in RAM (`dm_pos`). Each position's choice is written when the owner changes the COLOR choice:
  `dm_rec` from sx_set's SetValue(901) (super control panel, Picture Mode menu, film list), for the position the dial
  is on when that position is on COLOR (and only when the value changed). The last-position setting (1285) is gone.
- om-emu: same test as dr3 (COLOR -> FILM 19, CRT -> FILM 18, MONO -> FILM 17 on the super control panel; turning back
  shows each; memory 4029 / 4028 / 4027). Power-on with a moved dial: to test on the camera.
- dr5 (VERSION "v0.27-dev (dial modes 2, photo code 2)"): E1479999.BIN bfdf1763…, GUIDES.BIN 611ace28….
- **Camera (dr5): still hangs** at power-on after the dial was moved while off: live view only, nothing else, would
  not switch off; battery pulled. So the writes were not (or not the only) cause.
- dr6, two changes (analysis / guess, the emulator does not show the hang): (1) the power-on mapping (dm_boot) no
  longer runs in the HLS_EVENT task from pf_load; our SDLOAD worker calls it as it stands down, polling dm_ok (up to 60
  x SDL_POLL_TICKS) for the films, then one poll more, then GetValue / SetValue(897) through the facade. Reasoning:
  with the dial moved while off the camera's GUI starts with its own dial work; a facade SetValue from the task the GUI
  may be waiting on (HLS_EVENT) can deadlock; our worker is waited on by nobody. (2) sx_set / dm_turn / dm_rec / dm_ok
  keep a0 / a1 / values on the stack instead of globals (the camera's dial handler and the power-on mapping may run them
  at the same time). om-emu: per-position films as dr3 / dr5; power-on at MONO / CRT starts and the menu opens.
- If dr6 still hangs: drop the power-on mapping (half-press or a dial turn applies it, as before db1) and look for a
  GUI-task moment after the films load.
- dr6 (VERSION "v0.27-dev (dial modes 4, photo code 2)"): E1479999.BIN f31e5420…, GUIDES.BIN 59ce54a5….
- **Camera (dr6): still lags / hangs** at power-on after the dial was moved while off. Owner: take the fallback.
- dr7 (fallback): the power-on mapping is gone (dm_boot and its call from the SDLOAD worker removed). At power-on the
  camera starts in the dial's own mode; a half-press or a dial turn applies the position's mapped mode / film (as
  before db1). Everything else as dr6. om-emu: power-on at MONO and CRT starts and the menu opens.
  Open: why a mapping at power-on hangs only with the dial moved while off (db1, family only, was fine; dr3+ also read
  the per-position settings and switch the film). A later try needs a GUI-task moment after the films load.
- dr7 (VERSION "v0.27-dev (dial modes 5, photo code 2)"): E1479999.BIN 07032d36…, GUIDES.BIN 99473777….
- **Camera (dr7): works** (owner, 2026-11-11): power-on is normal after moving the dial while off; the owner keeps it this way.
- **Camera (dr7): om3.1 code camera-tested.** Owner photo on FILM 4 (read for the UserComment only, copy deleted):
  "Caduceus FILM 4 Portra 800 om3.1.ABEREP7wAAABACIQ8AD-7t3vEg8AAOAgABD3EBAAAAA" = exactly the Control Panel's default
  Portra 800 code (devkit/photo-code/examples.json); devkit reader and firmware/photocode.py decode it.

### v0.27 release (2026-11-11)
- Owner: release v0.27; the photo code kit as a developer folder and a release download; `DEBUG.TXT` only as an optional
  download (never in the default card files: patch.py copies GUIDES / LABELS / TONES only).
- Firmware = dr7 byte for byte (E1479999.BIN 07032d36…, GUIDES.BIN 99473777…), rebuilt after merging main and by
  `patch.py --release v0.27`. VERSION string left as built ("v0.27-dev (dial modes 5, photo code 2)", shown only in
  CADLOG.TXT) so the release is the camera-tested bytes.
- Optional LOOKS.BIN regenerated from the Control Panel defaults (fw 26): Gold 200 / CineStill 800T split tone on the
  Highlights wheel (main c7c5f4f); other 18 records equal v0.26.2's. Devkit examples regenerated to match; the
  firmware example is now the owner's camera photo (FILM 4 Portra 800).
- Workflow `releases.yml` also attaches `DEBUG.TXT` and `*.zip` from a release folder.

### Sporadic power-on hang on v0.27 (camera, 2026-11-11)
- Owner, v0.27 release (= dr7, no power-on mapping): once, at switch-on the live view started but nothing else loaded,
  and the power switch did not turn the camera off: battery pull. Sporadic, can't be forced. Same symptom as the dr3
  "half froze" report and the dr5 / dr6 hangs, so dm_boot was not (or not the only) cause (analysis).
- The card's last camera save before this (BUNDLES.NEW / .BAK, LOOKS.NEW, EDITS.BIN) is from the same session time.
- Debug log put on the owner's card (OM3MOD/DEBUG.TXT, 29aa0c06…). Limit: the log writes only at shutter-button
  events, so a hang before the first half-press leaves the previous power-on's log on the card (useful as "what came
  before"). Open: whether the dial was moved while off; a log from a power-on that hangs needs a write at start-up.
- Suspect (analysis, owner agrees): the v0.26.2 automatic film load (SDLOAD worker + sdl_poke's SetValue from the
  HLS_EVENT task while the GUI builds the start screen; NOTES "sd1 quirks", "watch for a hang"). Moving the dial while
  off gives the GUI more start-up work, so a collision is likelier.
- **Build na1** (branch `experiment/no-autoload`, VERSION "v0.27-na1 (no auto-load)"): v0.27 without `.hook_hb` /
  `.hook_hr` (0x60af0fb9 / 0x60af101c stay stock: no worker, no OK trigger, no poke). Films load at the first
  half-press, as v0.26.1. E1479999.BIN 8c4374d7…, GUIDES.BIN 32f490d1…; LABELS / TONES as v0.27. om-emu (no worker
  entry): LPTR 0 until the half-press, then set; menu opens. Emulator only. Owner to use it for a few days.
- **Camera (na1, 2026-11-11): "works much better"** (owner, after use the same morning). Released as **v0.27.1** (owner).
  Open: a longer run will tell whether the freeze is gone for good.
- After the release (owner-approved): `devkit/photo-code/sample-film19-astia-100f.jpg`, the owner's OM-3 photo (CC0),
  resized to 1600 x 1200 with the camera's own APP1 kept (ExifImageWidth / Height patched); Artist, Copyright and the
  body / internal / lens serials blanked with spaces in place. The camera writes UserComment with a blank character
  code (8 zero bytes), not "ASCII": docs corrected. The v0.27 zip on the release is unchanged (no sample).
- Further speed, if needed: several spans per row (the span is one range from the leftmost to the rightmost op, so a
  line and a cleaning rectangle on the same row make one wide span), `dg_pad` from the end, fewer per-row op scans.
