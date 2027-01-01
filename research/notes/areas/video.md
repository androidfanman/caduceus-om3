---
area: video
through: 2026-12-31
---

# Video and Stills & Quick (S&Q)

Our looks and films apply to photos only. Video and S&Q get no films, split toning, curves or Glow. With Same as photo they also get no COLOR (below). This holds from v0.30.4 on (the two fixes below were camera-tested on branch builds, then released) and is unchanged in the newest release, v0.41-beta9 (b9.1). A movie started from the photo switch position is also stock, for a reason not known.

## Now
- The camera's movie Picture Mode setting (video menu, page 2) picks the list in video and S&Q: Same as photo gives the camera's standard pictures with the Creative Dial on COLOR, any other choice gives the video presets, as on the unmodified firmware. With a preset none of our film code runs (emulator, [#283](../2026-12-29-films-kept-out-of-video.md)). The presets are there on the camera (camera-tested, [#283](../2026-12-29-films-kept-out-of-video.md)).
- With Same as photo there is no COLOR and no film in video and S&Q: a dial position on COLOR takes the standard family (897 = 898, Natural first). `sx_set` does it at the camera's own write of 897, at a start, a turn of the switch and a dial turn (camera-tested, [films with their own values](../2026-12-31-films-with-their-own-values-and-ticks.md)). Before #203 video listed COLOR 1-4 (camera-tested, [#283](../2026-12-29-films-kept-out-of-video.md)).
- Assign > Set, Assign > Reset and Recall in the movie tab's Custom Mode menu leave the photo custom modes' films and Fn lever sets alone, in video and S&Q (Assign > Set in video camera-tested, the rest emulator, [#285](../2026-12-29-video-custom-mode-assign.md)).
- The photo film comes back as the photo settings load, with no half-press ([films with their own values](../2026-12-31-films-with-their-own-values-and-ticks.md)). It is saved with its changes before the switch, and also comes back after a restart or a power cut (emulator, [#283](../2026-12-29-films-kept-out-of-video.md)).
- In video and S&Q, nothing puts films back at the first half-press. Fixed in VF1 and VF2 (camera-tested, [video freeze](../2026-11-15-video-freeze-at-the-first-half-press-in-video.md)).
- `rc_go` does no film work while `ss_photo` is 0. A dial turn or Recall made in video is done at the next photo look (emulator, [video freeze](../2026-11-15-video-freeze-at-the-first-half-press-in-video.md)).
- Photo after video, and photo to video to photo while on, keep the film with its photos looking right (camera-tested, [video freeze](../2026-11-15-video-freeze-at-the-first-half-press-in-video.md)).
- `st_run` calls `mx_photo` right after the COLOR key gate, so video and S&Q leave the tone tables stock. Split toning, Tone Balance and RGB curves are photos only (camera-tested, [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- `s_lv` (live view and movie request flags) calls `mx_photo` first, so video and S&Q get no Glow or Art Effect flag (camera-tested, [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- Colour Mix was already `mx_photo`-gated. Grain and halation are stills only (analysis, [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- A movie started with a button mapped to recording while the switch is at photo (mode code 0, switch 2) also looked stock (camera-tested, [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- Mode code 10 means video and S&Q in om-emu. On the camera B reads code 0 and the switch gives photo, so B keeps its looks (analysis, [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- Blacks / Whites, the one tone setting video has, reaches live view in video at once, not at the camera's next rebuild (emulator, [#216](../2026-12-19-live-view-keeps-its-tone-tables.md)).
- Clarity has the same gate as Glow: not in video or S&Q (emulator, [#216](../2026-12-19-live-view-keeps-its-tone-tables.md)).
- 10-bit video (Video Codec H.265, setting 2131 = 1) has only OM-Log400 and HLG. The video buttons do not offer Picture Mode in either codec (camera-tested, [#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)).

## Code and addresses
| What | Where | Status | Entry |
|---|---|---|---|
| `fe_load`, `FE_KEPT`: the last COLOR (1111) is 1 in video when a film is on, since video's start stalls on a film's number, and photo gets the film back. No COLOR holds a film any more, so `videofilm.s` (`vf_*`) is gone | filmearly.s | emulator | [films with their own values](../2026-12-31-films-with-their-own-values-and-ticks.md) |
| `ss_post` leaves nothing for `rc_put` in video and S&Q | firmware/src/modefilms.s, filmsmem.s | camera-tested | [video freeze](../2026-11-15-video-freeze-at-the-first-half-press-in-video.md) |
| `ss_mvp`, the video branches of `ss_pre`, `ss_post` and `ss_phv` | removed | camera-tested | [video freeze](../2026-11-15-video-freeze-at-the-first-half-press-in-video.md) |
| `ss_photo` (video test, MC_B check) | modefilms.s | camera-tested | [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md) |
| `mx_photo` (no MC_B check) | editor.s | camera-tested | [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md) |
| `st_run` gate | after the COLOR key gate | camera-tested | [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md) |
| `s_lv6` (body of `s_lv`) | .ext11, moved because `.ext2` was 7 B short | camera-tested | [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md) |
| Test `video-keeps-the-stock-tables` | tools/test/emu_test.py | emulator | [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md) |

## Rules and dead ends
- Keep films out of video. Putting them back is the path behind #53 (the first half-press in video freezes live view while the overlay updates). Writes at the photo-to-video switch are what to avoid ([#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- VF1 alone was not enough. `cm_go` still ran in video with the dial on C1..C5 and a Recall still put films back, so `rc_go` was gated too ([video freeze](../2026-11-15-video-freeze-at-the-first-half-press-in-video.md)).
- om-emu cannot show the #53 freeze, because its video boot puts back no films on either build. Only the camera shows it ([video freeze](../2026-11-15-video-freeze-at-the-first-half-press-in-video.md)).
- Opening Picture Mode in video writes no film settings (emulator, [films with their own values](../2026-12-31-films-with-their-own-values-and-ticks.md)).
- The v0.24-era changelog line "Movies recorded with such a look get the effect too" no longer holds ([#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- om-emu needs the movie switch set, because it reads an unset switch as photo ([v0.30 test 8](../2026-11-15-v0-30-test-8-issue-54-fixed-on-the-merged.md)).
- `clarity-and-glow-show-in-live-view` calls the Glow / Clarity gate directly in om-emu. The picture stays camera-only ([#216](../2026-12-19-live-view-keeps-its-tone-tables.md)).

## Open
- The id of the movie Picture Mode setting is not known, and the debug log has no line for it ([#283](../2026-12-29-films-kept-out-of-video.md)).
- Recall in the movie Custom Mode menu sets the COLORs and picture mode photo shares, the camera's own way: after a never-assigned C1, photo shows another film and two films as changed (emulator, [#285](../2026-12-29-video-custom-mode-assign.md)).
- SD card builds with a crop saved as itself (Image Aspect 6, the crop built-in draft): video is black and a recording does not save, on sdw2, sdw3 and scs1 (camera-tested). Black with 4:3 saved, with the card out and on the official firmware too; a full reset of the camera brought video back (camera-tested). So it was the camera's saved state, not running code; which value and what wrote it is not known. After the reset scs1 recorded movies at 4:3, XPan and 21:9, and video worked after a start with a crop saved: not seen again ([scs1 on the camera](../2026-12-20-sd-card-build-scs1-on-the-camera.md)).
- Why a movie started from the photo position gets no look is not known. The camera may change the mode code while recording, or the frames may not reach `st_run` / `s_lv6` as a COLOR job. That is a guess, and no recording flag is needed for now ([#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- B reads code 0 on the camera and 62 in om-emu, so om-emu would count B as video in `mx_photo` (analysis, [#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).

## History
- `2026-11-15` #53 found: films put back at an early half-press in video freeze live view. VF1 and VF2 fix it, tested on a contributor's camera ([video freeze](../2026-11-15-video-freeze-at-the-first-half-press-in-video.md)).
- `2026-11-16` #68: split toning, curves and Glow no longer reach video or S&Q. Camera-tested on `feature/dial-label-per-page` ([#68](../2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)).
- `2026-11-17` v0.30.4 test 5 camera check: the movie clip shows no split toning, curve or Glow, the S&Q clip is stock ([#72](../2026-11-16-72-scrolling-the-films-in-the-picture-mode.md)).
- `2026-12-29` #283: films out of the video list, the photo film kept. Camera-tested on 0.42-vf1 with Same as photo and with a video preset; the restart, S&Q and custom modes are emulator only ([#283](../2026-12-29-films-kept-out-of-video.md)).
- `2026-12-29` #285: the movie Custom Mode menu no longer empties or loads the photo custom modes' films. Assign > Set camera-tested ([#285](../2026-12-29-video-custom-mode-assign.md)).
