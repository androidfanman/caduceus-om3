---
date: 2026-11-17
status: analysis
areas: [halation, menus, bugs]
issues: [65]
seq: 93
---

## Issue #65: live view freezes after a Halation photo when the Creative Dial goes to the standard picture modes (2026-11-17; analysis only)
- Report (flrvr, v0.30 `481f3678…`, also v0.29.5 and v0.28): FILM 9 CineStill 800T with **Halation 5**, take a photo,
  turn the Creative Dial to its middle position (Vivid): live view freezes. Turning back to a film position recovers
  it; a shutter press while frozen saves the photo, then the camera hangs (battery out). Halation 0 on the same film:
  fine. RAW+JPEG, custom mode C1 (Save Settings: Hold), drive [11]. Their CADLOG after the hang: shutter events still
  logged (lg_pr runs), no photos; NOW reads mode code 0 at C1, setting 111 = 0, sid 897 = 898 (the standard modes).
- Same family as #27 (v0.26.2, closed, not reproduced here): Creative Dial away from COLOR froze live view, "mostly
  with Glow and / or grain", CineStill 800T. Glow and Halation share the Soft Focus route for photos (`xb_cap`: job flag
  0x80; `xb_wt`: weight 1024 with Glow 0; `xb_gs` runs `HL_RUN` after SF_ENT, through `hl_open`'s bus window under
  LOCK). Guess: something the Soft Focus route (or the halation pass) leaves after a COLOR still stalls the next
  non-COLOR live view. Not found by reading; not reproduced on the owner's camera yet.
- Log nit: for the standard modes the event table's Picture column prints "898 (not a dial position)", which pushes
  Ed / Sv / Photos out of their columns.
- **Owner's camera, v0.30 (2026-11-17; camera-tested): not reproduced.** P/A group (A), FILM 9 CineStill 800T on COLOR 2
  with Halation 5 (the photos' om3.1 code: halation 5, glow 0, grain Off): four RAW+JPEG shots (PB162871..874, single,
  anti-shock), then the Creative Dial to the standard position (events 31-34 log "898", saves fine), back to FILM 9,
  one JPEG (PB162875): no freeze. CADLOG "nothing unusual". Differences from the reporter: custom mode C1 with Save
  Settings Hold (owner: A), drive [11] (owner [0]), AF mode [4] (owner [0]), face / eye [6] (owner [0]), NAMES.BIN and
  the old card files on their card.
- **Owner's camera, v0.30, set up as the reporter (2026-11-17; camera-tested): not reproduced.** C1 assigned with
  COLOR 1-4 = FILM 5 / 9 / 11 / 20 (their COLOR 4 was FILM 16) and FILM 9 CineStill 800T with Halation 5 (the photos'
  om3.1 code), Save Settings Hold; 16 RAW+JPEG shots PB162879..894 with S-AF and C-AF, single with and without
  anti-shock, Face / Eye detection tried; Creative Dial to the standard position after each pair: no freeze. CADLOG
  "nothing unusual", 176 events, 18 photos. Code pairs seen (log code = EXIF): drive 0 = "Single Shot; Anti-shock",
  30 = "Single Shot"; AF 0 = S-AF, 1 = C-AF; face / eye 5 with detection on (owner), 0 off. The reporter's drive 11,
  AF 4, face / eye 6 and image quality 14 (owner 15) are settings not tried yet.
