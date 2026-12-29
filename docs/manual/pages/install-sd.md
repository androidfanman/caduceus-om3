<!-- Sources: docs/INSTALL.md "Install the SD card build"; firmware/patch.py. -->
{{i:SD card version, installing;Loader}}You flash a small loader once, and then the camera reads Caduceus from the card each time you switch on.

!! **This version is a beta.** It can sometimes restart just after you switch the camera on. For everyday use, take the flashed version.

1. Get Caduceus. Follow {{p:if-get:Get Caduceus}}.
2. Start the launcher for your computer, and choose **2, SD card build** when it asks. Wait until it says **Done**.
3. Copy **DCOLYMP** and **OM3MOD** to the top of the card, or let the launcher do it.

<div class="tree"><div><b>DCIM</b><span>Your photos</span></div><div><b>DCOLYMP</b><span></span></div><div class="in"><b>E1479999.BIN</b><span>The official firmware with the loader, for one update</span></div><div><b>OM3MOD</b><span></span></div><div class="in"><b>CORE.BIN</b><span>The part that the loader starts</span></div><div class="in"><b>CADUCEUS.BIN</b><span>Caduceus itself</span></div><div class="in"><b>SDFULL.BIN</b><span>The switch that turns Caduceus on</span></div><div class="in"><b>CODE.BIN</b><span>For films with an ISO of their own</span></div><div class="in"><b>FILMS.BIN</b><span>The 20 films</span></div></div>

4. Flash the loader once. Follow {{p:if-flash:Update the camera}}.
5. Put the card back in your computer and delete **E1479999.BIN** from **DCOLYMP**. **Leave everything in OM3MOD.**
6. Switch the camera on, wait a moment, and half-press the shutter button once.

## is-know | Good to know

{{i:Several SD cards;Card, more than one}}
- **Each card needs the files.** Without them, the camera runs as stock. Copy the same **OM3MOD** folder to all your cards: if a card has other films, the camera takes those instead.
- **Caduceus starts about a second and a half after you switch on.** If you hold the shutter button while switching on, it starts when you let go.
- **Formatting a card** removes the **OM3MOD** folder.
