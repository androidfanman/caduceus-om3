---
date: 2026-11-21
status: emulator
areas: [film-rolls]
seq: 236
---

## Film Rolls v2, round 3 research: where the camera application lets the shutter fire and starts playback (2026-11-21; analysis + om-emu, nothing built)
cad: round 3 is research only (the owner's "Yes, stop it" for the shutter at 0; "you can't peek at film"); a hook gets
built only after the owner's OK.

### The shutter at 0: a concrete site (analysis + om-emu)
- Strings: `isCtrlReleaseEnable UNRESPONSIVE(Seq=%d)` (0x60de652b, used at 0x60aeac67), `execReleaseCheck TRIG_PRESS2`
  (0x60ed1b6b, at 0x60cf73d6), `isCtrlReleaseEnable API_ERROR_UNRESPONSIVE` (0x60e0d834).
- **`isCtrlReleaseEnable` = 0x60aeac53** (entered `call ..,[],12`, `ret [],12`): d0 = 1 when the camera's sequence state
  (0x60aea838) is 100 or 101, else it logs "UNRESPONSIVE" and returns 0. Three callers: 0x60b0cdad, 0x60b19b45,
  0x60cd959d.
- **om-emu (WATCH): a full press (`s2`, `hold:s2`) reaches the caller at 0x60b0cdad (twice per press), the others not.**
  There a 0 takes the stock refusal: it logs "isCtrlReleaseEnable API_ERROR_UNRESPONSIVE" and returns 0xF0000058 from
  its function (frame 168) without releasing. (om-emu's own sequence state is not 100 / 101: that is why it never takes
  a photo.)
- **Proposed hook (not built):** the call at **0x60b0cdad**, 7 B `dd a6 de fd ff 00 0c` (`call 0x60aeac53,[],12`) ->
  `call rl_rel,[],12` (same length and form). `rl_rel` (section 6, as the call site; release requests come only after
  the camera has started): when Film Rolls is on, a roll is in and its frames are all shot (S >= length), with the films
  in (cm_init) -> `clr d0; ret [],12` (the camera's own "not ready" answer; a counter for the log); else `jmp 0x60aeac53`
  (a tail call in the same frame: the stock answer). Only this caller changes; the other two keep the stock function.
  The way out: the row's rewind (None or a new length) at once; without FILMROLL.TXT from the next power-on.
- **Testable in om-emu:** `s2` reaches the site, so a suite test can show refusals at 0 (log counter) and none after a
  rewind; the shot itself stays camera-only.
- **Camera-only / open:** what the user sees on a refused press (probably nothing: no stock warning on this path;
  "say why" would need our own sign, e.g. the 0 in the top row, or a message we find later), held S2 and bursts
  (retries?), Pro Capture / bracketing / remote release (do they use this caller?), movie recording (expected: its own
  check, isCtrlMovie..., not this caller).

### Playback: traced part of the way (om-emu + analysis); no safe site yet
- The Playback key: event 0x01000022 (press) / 23 / 24 / 25, key code 26 (0x1a) / 27 (key table 0x612f3100 rows
  34..37). Our GUI walk sees it (dl_look), but the camera application acts on the key itself: walking it as its
  release there (r2 test, not kept) did not stop playback; the GUI then gets 0x06000001.
- The play sub-app starts in `startPlaySubAppStatePlay` (0x6109bc5a.., log "INSIDE startPlaySubAppStatePlay 1"),
  which asks `canStartPlayService` (a virtual call, (152, obj)) and goes to "change state 2" or "3": both enter the
  play sub-app, so a "no" there is too late for a clean refusal.
- Call stack (om-emu, WSTACK at 0x6109bc83): `0x61087081` (the sub-app change) <- `0x61087965..` (writes setting 15334
  through the facade, then calls 0x61087081). The values there are the same for MENU and Playback presses (om-emu
  WATCH: d0 4, d2 1 / 0, d3 0), so this is the general sub-app change; the target comes from a request made earlier.
- **Next step (not done):** find where key code 26 becomes that request (the camera application's key control,
  "SubAppMdlKeyCtrl": it already has an event-removal predicate, `isRemoveEventToDispOutputOffMenuOrPlaySubAppMdlKeyCtrl`,
  name at 0x612f4ae9, name table entry 0x61085474). A "remove this key event" answer there for code 26 while a roll
  is in would be the clean refusal, if it exists for that key. Probe: WATCH the key control with code 26 in d0 / d1,
  or WSTACK at 0x61087965 with a deeper stack.
