---
date: 2026-12-09
status: camera-tested
areas: [start-up, bugs, borders]
branch: feature/border-127
issues: [127]
---

## Boot loop on build 1b08af8: a section-1 hook jumped into section 6
- **Boot loop on build 1b08af8 (camera 2026-12-09):** after the camera was off a while, a quick half-press could make
  it restart over and over. Cause: `.hook_evl` is in section 1 and jumped to `bz_osd1` in `.ext12` (section 6). The
  level setter runs while the camera starts (the viewfinder opening), before section 6 is copied. `static:section-order`
  FAILs on that build; the build went to the card before the suite had run. Fix: `bz_osd1` in `.ext1`, section 1's tail.
