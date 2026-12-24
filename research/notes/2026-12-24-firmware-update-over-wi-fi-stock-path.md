---
date: 2026-12-24
status: analysis
areas: [tooling]
stock-index: none
---

## Firmware update over Wi-Fi: the stock path is there; no stock way to put a file on the card (analysis only)
Question (owner): could an app of ours update the films and the firmware over the camera's Wi-Fi, as OI.Share does?
Read from the decoded main block of 1.1 (runtime base 0x60021020). Nothing was sent to a camera.

**The Wi-Fi server.** HTTP at 192.168.0.10. `get_commandlist.cgi` answers with the XML at 0x619368c4 (version 5.30), which lists
`<support func="firmup"/>` and `mysetbackup`. OM's own page on updating by phone names the OM-1, OM-1 II, OM-5 and
E-M1 III, not the OM-3; the OM-3's firmware has the commands all the same. No `Access-Control` string in the block, so
a web page from another site cannot read the answers (a native app can).

**The update commands** (handlers in the table at 0x61942bb0, {name, handler}; dispatcher 0x6181b28d):

| Command | Handler | What it does |
|---|---|---|
| `fwup_updatemode.cgi` | 0x6181b314 | Answers mode 0x00000001 |
| `fwup_getversions.cgi` | 0x6181b3bf | Answers the versions |
| `fwup_sendinfo.cgi?ObjectCompressSize=N` | 0x6181b457 | Stores the size at 0xa320eff4. Refuses 0 and more than 260167552 bytes. Buffer 0xa5525600. The package is 240517120 bytes, so it fits |
| `fwup_sendsplit.cgi?OffsetPos=&Byte=` (POST) | 0x6181b50a | Receives a piece into the buffer; `Byte` must equal the body's length |
| `fwup_check.cgi` | 0x6181b5ff | Only when all bytes came: starts task `WIFI_FWUP` (0x6181b743), which queues request type 3 |
| `fwup_getfirmstatus.cgi` | 0x6181b7ba | `Busy`, `Success`, `BodyError` or `LangError` (0xa320eff0) |
| `fwup_update.cgi` | 0x6181b897 | Only after `Success`: posts event 0x041b0048; 0x6181b9cd queues request type 20 (reboot flag 1) |

The number format of the parameters (string 0x61942c42) and the order around `switch_cammode.cgi?mode=maintenance`
are not traced. No battery or version check seen in these handlers; the callers of 0x6181b9cd are not traced.

**Same installer as the card.** Both requests go to the update server 0x6106bff1 (jump table 0x612eaf08, by type):
type 1 `TYPE_FIRMUP_USR` (the card), type 3 `TYPE_FIRMUP_CHECK`, types 4 and 20 `TYPE_FIRMUP_USBUP`. All call the same routine
0x6106c561, with d1 = 0 card, 2 check, 1 update. The check is the word sum our packages already satisfy
(0x6106d231); no signature check seen on this path.
- **Watch out:** 0x6106c561 runs the first check (0x6106c5e0) for d1 = 0 and 2 only. With 1 (the update) it is skipped, so
  bytes changed in the buffer between the check and the update may not be caught. Whether anything of ours uses
  memory inside 0xa5525600 + 260167552 in this mode is not checked. Check it before any Wi-Fi update with
  Caduceus running.

**Films.** No stock command writes a chosen file to the card. `send_partialmysetdata.cgi` restores a settings backup
and is not a file upload. So films need a small receiver of ours. `debugshell.cgi` (0x6182e0ab) answers 200 and does
nothing, and could be the place: take a FILMS.BIN, check it, write `OM3MOD/FILMS.BIN`. Its row allows GET with no
body, so the row would need changing to POST with a size. Idea only.

**Compared with xulfr's OM-5 II note** (github.com/xulfr/caduceus-om5, branch `claude/project-thread-zmngwl`,
`research/OM5II-WIFI-FILE-ACCESS-2026-12-22.md`; also static reading). Checked in the OM-3's own files:
- Same server: the Linux image in block 02 (squashfs at 0x2eb0fe0) runs `lighttpd` on port 80, hands `.cgi` to `isc_cgi`
  (the main CPU's tables) and card files to `isc_file`. GET and POST only.
- One request is at most 4096 KB (`server.max-request-size`), so a firmware package goes in pieces of under 4 MB, about
  60 of them. The films' file (about 62 KB) fits in one.
- The table with the `fwup_*` rows (0x619394dc, {name, handler, method, largest body}) holds only the settings backup and
  update commands. The photo table (0x61938e9c) has no `fwup_*`. So the camera must first be switched to the mode that
  uses it, probably `switch_cammode.cgi?mode=maintenance` (inferred).
- `isc_file` serves by extension: JPG, WAV, ORI, ORF, MPO, MOV, AVI, LOG, SNS. xulfr read that it does not check for
  `DCIM`, so a `.LOG` in any card folder may be readable on stock. The OM-3's `isc_file` holds no `DCIM` string either.
  Our `CADLOG.TXT` is a `.TXT` and is not served.
- xulfr's owner tried a `.LOG` address in a browser on 2026-12-22 and it timed out, cause not known. Ask `get_caminfo.cgi`
  first, then `switch_cammode.cgi?mode=play`, then the file.
- xulfr's plan for writing: own commands, files uploaded to a staging folder, checked, then swapped in, and **the sender page
  served by the camera itself**. A page from the camera has no cross-site limit, so a phone's browser would do and no
  app is needed. This corrects the first version of this note's conclusion that only a native app could work.
- xulfr rules out using or changing `fwup_*` for file copying. We agree: films get their own command.

Next, not done: with stock commands only, ask the versions, send a package and run `fwup_check` without
`fwup_update`. That should write nothing to flash (analysis). Any test on the camera needs the owner's OK.
