<!-- Sources: docs/INSTALL.md steps 1-5; firmware/patch.py. -->
{{i:Flashed version, installing;Installing}}If something does not go as described, see {{p:trouble:Troubleshooting}}.

## if-get | Get Caduceus

1. Open **github.com/androidfanman/caduceus-om3/releases/latest** in your browser.
2. Under **Assets**, download the file whose name ends in **-install.zip**.
3. Unzip it, for example on your Desktop.

## if-make | Make the update file

1. Open the unzipped folder and start the launcher for your computer.

|Computer|How to start it|
|---|
|Mac|Right-click **Make SD card files (Mac).command** and choose **Open**. If macOS blocks it, open **System Settings** {{arrow}} **Privacy & Security**, scroll down and click **Open Anyway**|
|Windows|Double-click **Make SD card files (Windows).bat**. If Windows warns you, click **More info**, then **Run anyway**|
|Linux|Double-click **Make SD card files (Linux).sh** and choose **Run**, or start it from a terminal|

2. When it asks which build you want, choose **1, Firmware build**. This is the flashed version.
3. Wait until it says **Done**.
  - The first time, it may download a small helper program.
  - If it says **Stopped**, no update file was made. {{see:trouble}}

{{i:Restore file}}You now have two new folders:

|Folder|What to do with it|
|---|
|SD card files|Copy what is inside it to the SD card|
|Keep on your computer|Keep it. It holds the official firmware, for going back to stock. Never copy the whole folder to the card|

## if-copy | Copy the files to the card

{{i:DCOLYMP folder;OM3MOD folder;Card files}}The launcher offers to copy the files for you. Put the card in your computer, type **y** and press Enter. If you have films of your own, on the card or in the camera, read
{{p:up-own:Keeping films of your own}} first.

To copy by hand, put the two folders **DCOLYMP** and **OM3MOD** at the top of the card, next to **DCIM** and not inside it:

<div class="tree"><div><b>DCIM</b><span>Your photos</span></div><div><b>DCOLYMP</b><span></span></div><div class="in"><b>E1479999.BIN</b><span>The update for the camera</span></div><div><b>OM3MOD</b><span></span></div><div class="in"><b>FILMS.BIN</b><span>The 20 films</span></div><div class="in"><b>CODE.BIN</b><span>For films with an ISO of their own</span></div></div>

Eject the card properly before you take it out.

## if-flash | Update the camera

{{i:Flashing;Light, blinking or steady}}
1. Make sure that the battery is **fully charged**. Put the card in, with the camera **off**.
2. **Hold the OK button and switch the camera on.** Keep holding OK until the update starts.
3. Wait while the light is **steady**. This can take about five minutes.
4. When the light starts to **blink**, the update is finished. Switch the camera off.

!! While the light is steady, do not switch the camera off, open the battery door or take the card out.
!! If the light blinks straight away, without a steady phase, the camera did not accept the file and nothing changed. Copy the **DCOLYMP** folder again and check the battery.

## ! if-finish | Finish

1. Put the card back in your computer and delete **E1479999.BIN** from the **DCOLYMP** folder. This keeps the camera from updating again by accident.
2. Put the card in the camera, switch it on and **half-press the shutter button once**. The camera takes in the films. After that, any card works.

!! If a card has a **FILMS.BIN** with other films, the camera takes those films instead. Use the same **FILMS.BIN** on all your cards.

?? To check the version, open the Setup Menu {{arrow}} **6. Reset/Clock/Language/Others** {{arrow}} **Firmware Version**. A line that says "Caduceus" shows it. Take off a flash or other accessory first, because the line needs room on the page.
