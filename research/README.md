# Research

How Caduceus for OM-3 was worked out, and the tools to keep going. Nothing here is needed to build or install a
release: that is `firmware/`, `card/` and `webapp/`. No OM firmware, decoded firmware, disassembly dumps or camera
graphics are stored here. The tools make them from the official firmware file you download yourself.

## Finding something

The lab notebook is [`notes/`](notes/): one file per entry, each a dated finding, test or decision with every
address, result and dead end. Start from [`notes/INDEX.md`](notes/INDEX.md), one line per entry, newest first:

```sh
grep ' halation' research/notes/INDEX.md            # every entry on an area
grep -l 'Picture-mode sliders' research/notes/*.md   # a section title quoted in a source comment or an older doc
grep -l '0x60415216' research/notes/*.md             # every entry naming an address
```

Read the entries for an area before changing it, newest first: a later entry often corrects an earlier one. Each
entry's header says what kind of evidence it holds (`status`, below). Never report an `emulator` or `analysis`
result as a camera result.

[`../docs/DEVELOPER_NOTES.md`](../docs/DEVELOPER_NOTES.md) is the cleaned-up summary per release.
[`../docs/FILM_SIMULATION_ROADMAP.md`](../docs/FILM_SIMULATION_ROADMAP.md) and [`../ROADMAP.md`](../ROADMAP.md) hold
what is planned and its status.

## Adding a note

Write a new file in `notes/` for each finding, test build, camera result or decision. Never append to an old entry
except to correct it. A new file per entry means two branches never conflict over the notebook.

1. Name it `notes/YYYY-MM-DD-short-slug.md`: the date of the work, a slug of five or six words.
2. Start it with this header, then a `## ` heading that says what happened, then the text:

   ```markdown
   ---
   date: 2026-12-09
   status: emulator
   areas: [halation, performance]
   branch: feature/faster-halation
   issues: [92]
   ---

   ## Halation h9: half the passes (emulator only, camera test pending)
   - What was tried, what was seen, the addresses, the build's sha256, what is left to do.
   ```

   `branch` and `issues` are optional. Put the date in the file name and header, not in the heading. Entries moved
   from the old notebook also carry `seq`, their place in it, and `dated` when their date was worked out.
3. Run `python3 research/tools/notes.py index`, then `python3 research/tools/notes.py check`. Commit `INDEX.md` with
   the entry.
4. A camera result for an earlier build gets its own short entry pointing to the build's entry by file name.

### Status

One word for the strongest evidence in the entry.

| Status | Means |
|---|---|
| `camera-tested` | Seen on a real OM-3. The entry may also hold emulator work: say in the text which part ran on the camera. |
| `emulator` | Ran in om-emu, never on a camera. |
| `browser` | LookLab checked in a browser or by vitest. |
| `analysis` | Read from the firmware, a model or someone else's code. Nothing ran. |
| `record` | A release, a decision or a plan: no new evidence. |
| `unstated` | Not stated by the entry. Read its text. |

### Areas

One or more, from the list in [`tools/notes.py`](tools/notes.py) (`AREAS`). `check` rejects any other word, so a
new area is added there first: `grain`, `halation`, `shading`, `split-tone`, `films`, `film-rolls`, `tone-colour`,
`borders`, `crop`, `buttons-dials`, `screen-info`, `menus`, `debug-log`, `code-space`, `start-up`, `video`,
`custom-modes`, `looklab`, `performance`, `bugs`, `releases`, `tooling`, `misc`.

### If `check` fails

- `INDEX.md is stale`: run `python3 research/tools/notes.py index`.
- `NOTES.md has sections below the marker`: someone appended to the old notebook, often through a merge from a branch
  older than `notes/`. Run `python3 research/tools/notes.py split`: it moves each `## ` section into its own entry
  and guesses the header from the heading. Check each new entry's `status` and `areas` against its text.
- A merge conflict in `NOTES.md` from such a branch:
  1. List the branch's new sections: `git diff $(git merge-base HEAD OTHER) OTHER -- research/NOTES.md`.
  2. Keep this branch's pointer file: `git checkout --ours research/NOTES.md`.
  3. Paste the new `## ` sections below its marker line, then run `python3 research/tools/notes.py split`.
  4. Check each new entry's `status` and `areas` against its text.
  5. If the branch changed text in an older section, make the same change in that entry's file
     (`grep -l 'HEADING' research/notes/*.md`).
  6. Run `python3 research/tools/notes.py check`, then `git add research/NOTES.md research/notes`.

## Folders

**Live** folders are used by `firmware/`, `tools/test/` or the site, or are kept current. **Record** folders are kept
as written. Some name paths of the workspace they were written in (`/home/claude/om3/...`): read them as a record,
or change the paths to yours.

| Path | Kind | What it is |
|---|---|---|
| [`notes/`](notes/) | live | The lab notebook, one file per entry. [`INDEX.md`](notes/INDEX.md) lists them. |
| [`TESTING.md`](TESTING.md) | live | Deterministic firmware tests (emulator only): how to run `tools/test/emu_test.py` (emulator tests plus the static build checks of `tools/test/static_check.py`), the pull request check, what om-emu can check, what to test next, and which past regressions it would catch. |
| [`setup.sh`](setup.sh) | live | Sets up the firmware workspace. See "Setting up" below. |
| `tools/` | live | `notes.py` (the notebook's index and checks), `oe_decode.py` (decode the firmware container), `sections.py` (its sections and free tails), `check_anchors.py` (check anchor addresses), `dis.sh` (disassemble a range), `parity/` (the E-P7 / OM-3 feature table, 2026-11-09). |
| `border/` | live | Photo borders: `model.py`, the exact model of `bd_run`; `emu_check.py` checks the firmware against it in om-emu. |
| `colourmix/` | live | `model.py`, the exact model of the colour mix matrix `mx_go` (`firmware/src/colourmix.inc`). |
| `rgbcurves/` | live | `model.py`, the exact model of the per-film R / G / B curves (`cv_prm` / `cv_d`). |
| `grain/` | live | `model.py` (v0.21 in-camera grain), `tile_model.py` (our colour grain tile, `tg_fill`, g1..g4), `g4_measure.py` (g4 against g3 and g2c), `glog3.py` (decodes GLOG.BIN), `fg3_logs.txt`. |
| `halation/` | live | `model.py`, the exact model of `hl_run`; `hr_model.py`, Halation Radius; `emu_check.py` + `emu_hl.mjs` and `emu_hr_check.py` run the pass in om-emu and check every byte against the models (`--profile`: instruction counts per function). |
| `shading/` | live | `emu_check.py`: the gentler Shading vignette (`vg_run`) against `firmware/shading.py`, in om-emu. |
| `splittone/` | live | `curves.py` (the camera's RGB gamma curves and their grey tints), `model.py` (our split-tone curves and preview), `probe_test.py`, `mk_ncall_sel.py`, `copier_test.py`, `stage_test.py` (emulator runs of the stock selector, copier and stage via `ncall`). |
| `film-grading/` | live | Film looks graded on the camera (2026-11-11): the measured slider response, the camera model and the solver behind `webapp/scripts/films.py` `GRADED`. See its README. |
| `showcase/` | live | Makes the tour's pictures (`make.sh`). See its README. |
| `emulator/` | live | More om-emu scripts. The main driver `session_ed1.mjs` and `card_add_file.py` / `card_get_file.py` are in `../tools/emulator/`. Here: `gapprobe.mjs` (which RAM the firmware writes), `nav.mjs` and `trace_edit.mjs` (walk and trace the UI), `issue54_sim.py` (#54's dial turn simulated), `slice_test.py`, `alias.mjs`, `session_probe2.mjs`. |
| [`BUTTONS.md`](BUTTONS.md) | record | Arrow keys and Button Function (2026-11-09, static analysis): the press pipeline, its tables, the up key. |
| `upkey/` | record | Assignable up key for stills (2026-11-10, camera-tested as a test build on v0.26.2): `make_upkey.py`, hooks `up.s` / `upic.s` (`assemble.sh`), om-emu driver `drive.mjs`. Notes: `BUTTONS.md`. |
| `screeninfo/` | record | Shooting-screen items (2026-11-14, emulator only): probe hooks `hk_set.s` and `hk_upd.s`, `mkimg.py` (emulator-only probe images), `run.sh`. |
| `per-mode-settings/` | record | `PLAN.md`: every setting kept per custom mode, research and plan (2026-11-14). |
| `sdload/` | record | `native2.s`, a native SD-load path, and `port_native2.py`, which turns it into a block for `editor.s` (v0.25). |
| `porting/` | record | Map E-P7 1.1 addresses (Caduceus for the E-P7) to OM-3 1.1 code by instruction-shape matching. |
| `osd/` | record | The camera's OSD picture format (type-11 streams) and the first guide and label makers. The current ones are `card/mkguides.py` and `card/mklabels.py`. |
| `archive/editor-tests/` | record | Every editor test build from test 1 to v0.20 test 7, sources and build scripts. |
| `archive/experiments/` | record | Later experiment trees (grain routes `g21`, `gdx`, `glog`, `gprepo`, `gw`, `gwA`; looks `gz`, `gz2`) as patches against v0.21, plus standalone variant sources. |
| `archive/early/` | record | The first proof of concept and early window, grain, frame, looks and profiles scripts. |
| [`NOTES.md`](NOTES.md) | record | The old single-file notebook, now a pointer to `notes/`. |

Work in progress lives on branches, not here: `feature/...` for features meant to ship, `experiment/...` for tests
that answer a question. See their README banners.

## Conventions in the notes

- All addresses are OM-3 runtime addresses: decoded main + 0x60021020. The E-P7 1.1 base is 0x60020020.
- Stock firmware: `OLY_E_147_1100_0000_0000.BIN`, sha256 `8c133084…696d`; its decoded main block `5e8d376e…7d59`.
- Paths like `pp/…`, `osd/…`, `tools/…`, `port/…` and tree names (`gz2`, `g21`, `gxt` …) in early entries were
  workspace folders. Their sources now live under `research/`, mostly in `archive/`.

## Setting up

**One step:** `research/setup.sh` (or `research/setup.sh PATH/TO/OLY_E_147_1100_0000_0000.BIN`). About 2 minutes
the first time; later runs skip what is done. In `~/om3-work` (or `$OM3_WORK`) it:

1. checks the prerequisites (Python 3 with Pillow / NumPy / SciPy, Node, git, a C compiler, mtools);
2. builds GNU binutils 2.42 for MN10300 (AM33) from the GNU release (via Ubuntu's archive, checksum-verified);
3. takes the official OM-3 firmware 1.1 (`OLY_E_147_1100_0000_0000.BIN`, sha256 `8c133084…696d`) from the path you
   give (the file or its folder) or `$OM3_STOCK`; at a terminal it asks for the path, or offers to download it from
   OM's update server. Everyone uses their own copy: it is never committed;
4. decodes its main block (sha256 `5e8d376e…7d59`) for `tools/dis.sh` and analysis;
5. clones [om-emu](https://github.com/flatpanda/om-emu) and unpacks the OM-3 (E147) blocks for it;
6. builds this checkout, says whether it rebuilds the newest release byte for byte, and makes an emulator SD card
   image with this build's `OM3MOD` files; then writes `env.sh` with every path.

Then:

```sh
. ~/om3-work/env.sh
python3 $OM3_REPO/firmware/build.py --stock $OM3_STOCK --toolchain $OM3_TOOLCHAIN --out $OM3_WORK/out-NAME
node $OM3_REPO/tools/emulator/session_ed1.mjs $OM3_EMU $OM3_WORK/out-NAME/main.bin $OM3_CARD out.json saved.omsd 's1 ok ok down shot:a.png'
$OM3_REPO/research/tools/dis.sh 0x611d1041 0x611d104c
```

Emulator tokens: `s1` half-press, key names (`ok`, `down`, `info`, `menu` …), `main+N` / `sub+N` dials, `hold:ok`,
`shot:FILE.png`, `dump:FILE`; env `WATCH=pc,pc` (+ `WSTACK=1`) traces those addresses. Each step prints the editor
state as JSON. A build other than the card's needs its own `GUIDES.BIN` on the card (`tools/emulator/card_add_file.py`).

## Rules learned the hard way

- **Only proven space.** New code goes in the section tails inside the loader's copy ranges (ext1–ext10 in
  `firmware/editor.ld`) or in the GUIDES.BIN code block. The empty stretches between sections are not loaded on the
  camera even though the emulator shows them (see `NOTES.md`, "Space audit" and "Picture-mode sliders").
- **Emulator first, camera second.** Every build is checked in the emulator, then on the camera; only camera-tested
  builds are released.
- **Rebuild must match.** A release's `patch.json` must rebuild the camera-tested package byte for byte
  (`firmware/patch.py --release vX` against its `SHA256SUMS`).
