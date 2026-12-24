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
nothing, and could be the place: take a FILMS.BIN, check it, write `OM3MOD/FILMS.BIN`. Idea only.

Next, not done: with stock commands only, ask the versions, send a package and run `fwup_check` without
`fwup_update`. That should write nothing to flash (analysis). Any test on the camera needs the owner's OK.
