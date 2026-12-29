---
date: 2026-12-28
status: emulator
areas: [menus]
branch: claude/project-thread-enbjrp
stock-index: none
---

## The "Name [INFO]" hint drawn to the camera's hints; the box round "Reset [OK Hold]" is touch only

- **Request (owner, 2026-12-28):** the hint should match the rest of the firmware. It was `mkguides.build` (bold INFO, a
  66 px key); now `rgbpics.guide5`, as the curve pages: heavier word, 60 px key. Pictures only: no code, hook or place changed.
- **0.42-nh1 (camera):** drawn in the thin grey box om-emu shows round "Reset [OK Hold]". Owner: "it looks good except it
  doesnt need that shaded box around it. the reset hold doesnt have it". 0.42-nh2 has no box (camera test pending).
- **Why Reset has none there (decoded firmware, emulator):** the box is Reset's touch plate, screen byte +4755. The routine
  at 0x611d15eb writes it at 0x611d1691: 2 while touch item 333 is touched, 1 when setting 425 is 1, else 0 = no plate.
  om-emu's 425 is 1. With 425 poked to 0 it draws no plate, rear and viewfinder, and our hint is whole either way.
- **Guess:** 425 is off on the owner's camera; which menu row sets it is not matched (older notes: Touch Lock).
- With touch on, Reset has a box and Name has none: Name is not a touch target.
- Test `color-name-hint-has-the-cameras-key`: caught on main a6d521d.
