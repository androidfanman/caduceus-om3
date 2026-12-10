---
date: 2026-11-21
status: emulator
areas: [film-rolls]
seq: 235
---

## Film Rolls v2, round 2: the viewfinder's count, a simpler rewind; playback lock not found yet (2026-11-21; emulator only, camera test pending)
- **r1 on the camera (owner, via cad):** "its a good first test. it shows it is working"; no count in the viewfinder;
  "The rewind was clunky and didnt really work"; does the camera keep shooting at 0? Log: 25 photos (RAW+JPEG, a
  burst), 24 counted, 12 mode changes (C1, C2, B, S, A), no restart, 12 ISO put back, 1 roll out. So the count is once
  per photo with RAW+JPEG and bursts, and the camera kept shooting past 0 (as r1 was built). Camera-tested.
- **Viewfinder (om-emu, `DEVICE=evf`):** the default viewfinder style shows our number (19 with 5 of 24 shot), Styles 1
  and 2 (Custom menu, 4. Information, EVF Style) showed the card's 803 in their bottom bar. A memory search found 803
  only in GUI variable 34 +8, yet our write there was not seen: in Styles 1 / 2 another part sets var 34 (si_upd's
  updater did not run in the viewfinder boot). **Fix:** `.hook_rv` at the GUI variable setter 0x610cd5c4 (its first 7
  bytes `mov a0,a2; mov (0x6036f6e4),a0`, replayed, back at 0x610cd5cb = `rlv_back`) -> `rl_vs`: for var 34 with a
  roll in (rl_on 1, STATE, a number at +8) the frames left go into the value being set. om-emu: Style 1's bar shows 19.
  rl_upd (rear) now writes when +8 holds a number, not by +12 (Styles 1 / 2 draw it with +12 at 0).
  **New hook site for review:** 0x610cd5c4, 7 bytes; the setter runs for every GUI variable from the camera's start on;
  rl_vs only compares d0 with 34 and reads our RAM until the first half-press (rl_on 0).
- **Rewind (owner's pick, of: one Rewind choice / a 3-click crank / picking a new length):** the row is always None /
  24 / 36 / 72. With frames shot, picking another value takes the roll out; None leaves no roll, a length loads a new
  one (nothing locked until its first photo). The title names it: "Rewind: the roll comes out" / "Rewind and load 36
  exp"; on the roll's own value "FILM 15 - ISO 400 - 14 left". The 12-step rewind is gone (RL_NV unused).
- **Playback lock: not done.** The Playback press is event 0x01000022 (release 0x23) in the GUI's state block walk
  (dl_look, om-emu WATCH). Walking it as its release in both state machines (a test build, not kept) did not stop
  playback: the camera application switches to playback on the key by itself, and the GUI follows with event
  0x06000001. Blocking it needs the camera application's key path (UI_IN code 0x0087): research, next round.
- **Not done yet:** the shutter at 0 (cad asks the owner), the cassette picture.
