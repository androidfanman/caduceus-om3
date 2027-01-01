<!-- Sources: docs/INSTALL.md "If something goes wrong", docs/FAQ.md "Problems", debug-log/README.md. -->
{{i:Troubleshooting;Problems}}Find your problem below. If nothing helps, you can always go back to stock. {{see:stock}}

## tr-install | Installing

|Problem|What to do|
|---|
|Holding **OK** does not start the update|Check that the file is **DCOLYMP/E1479999.BIN**, at the top of the card and not inside another folder. Charge the battery. Hold OK before you switch the camera on, and keep holding it|
|The light blinks straight away|The camera did not accept the file, and nothing changed. Copy the **DCOLYMP** folder again and eject the card properly|
|The launcher says "Stopped: this is not the official..."|The firmware file is damaged or for another camera. Delete it and run the launcher again|
|The launcher says "Stopped: download failed"|The server of OM Digital Solutions could not be reached. Check your internet connection. If it still fails, get the official firmware 1.1 file, **OLY_E_147_1100_0000_0000.BIN**, put it in your Downloads folder and run the launcher again|
|The launcher says "Stopped: OM server offered..."|The server now gives out another firmware. Get the official 1.1 file as above, and put it in your Downloads folder|
|Nothing happens when I open the launcher on a Mac|Right-click it and choose **Open**. {{p:if-make:Make the update file}} has more|

## tr-films | Films and settings

|Problem|What to do|
|---|
|{{i:Films, missing}}There are no films after COLOR 4|Put in a card with **OM3MOD/FILMS.BIN** and half-press the shutter button once. Then check the version: Setup Menu {{arrow}} **6. Reset/Clock/Language/Others** {{arrow}} **Firmware Version** must have a line for Caduceus. Take off a flash or other accessory first, because the line needs room on the page|
|New films from LookLab do not appear|Half-press once with that card in the camera. In LookLab, check that **Firmware on the camera** is **v0.43 or later**|
|My changes are gone|The camera saves them when you go back to shooting and when you switch it off. Do not take the battery out before that. In a custom mode, set **Save Settings** to [Hold]. {{see:custom}}|
|My own films were replaced|The card holds a **FILMS.BIN** with other films. Load your films from your LookLab backup, and save them to the card again|
|I cannot see grain or Halation|Live view does not show them. Take a photo and enlarge it in playback|
|I cannot record in S&Q mode|Turn the Creative Dial to its standard position|
|The ISO does not change|Your film may have an ISO of its own. Choose another film. {{see:film-wb}}|
|A <b>&#42;</b> shows on a white balance mode in Natural or another stock Picture Mode|The camera has its own shift for that mode. Open White Balance on the super control panel and set the shift to 0|

## tr-sd | SD card version (beta)

|Problem|What to do|
|---|
|The camera runs as stock|Check that the card's **OM3MOD** folder holds **CORE.BIN**, **CADUCEUS.BIN**, **SDFULL.BIN** and **CODE.BIN**, all from the same version. Formatting the card removes them|
|{{i:Restart after switching on}}The camera restarts just after I switch it on|A known problem of this beta. The cause is not known yet. If it bothers you, change to the flashed version|
|Caduceus is missing right after I switch on|Wait two seconds. If you are holding the shutter button, let it go|

## tr-freeze | The camera freezes or switches off

{{i:Freeze;Battery, taking it out}}
1. Take the battery out for a few seconds, then put it back and switch the camera on.
2. If it happens again, copy the card's **OM3MOD** folder to your computer, delete it from the card and try once more.
  - <span class="ver">SD card version</span> Without this folder, the camera runs as stock. If the freezes stop, make the files again with the launcher.
3. Report it, with a log if you can.

## tr-log | Reporting a problem

{{i:Reporting a problem;Log;DEBUG.TXT;CADLOG.TXT;CADPREV.TXT}}A log tells the developers what the camera was doing.

1. Download **DEBUG.TXT** from the release page, under **Assets**, and put it in the card's **OM3MOD** folder.
2. Use the camera until the problem happens.
3. Go to **github.com/androidfanman/caduceus-om3/issues** and describe what happened. Attach these files from **OM3MOD**: **CADLOG.TXT** and **CADPREV.TXT**, and **SDLOAD.TXT** with the SD card version.
4. Delete **DEBUG.TXT** from the card.

?? Say which version of Caduceus you use, which lens was on, and what you did just before.
