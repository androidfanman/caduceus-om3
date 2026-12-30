<!-- Sources: docs/INSTALL.md "Going back to the camera's own firmware". -->
{{i:Stock firmware, going back;Going back to stock;Uninstalling}}You can put the official firmware 1.1 back at any time.

1. Set **Image Aspect** to **4:3** if it is on XPan, 21:9 or 5:4. Do the same in every custom mode that uses one. The stock firmware does not know these shapes.
2. On your computer, open the folder **Keep on your computer** {{arrow}} **restore**. Copy **E1479999.BIN** from there into the **DCOLYMP** folder of the card.
  - No longer have it? Run the launcher again. It makes the file each time.
3. Update the camera as you did when you installed Caduceus. Follow {{p:if-flash:Update the camera}}.
4. {{i:Initialize All Settings}}Reset the camera: Setup Menu {{arrow}} **6. Reset/Clock/Language/Others** {{arrow}} **Reset/Initialize Settings** {{arrow}} **Initialize All Settings**.
5. Load the settings that you saved before you installed Caduceus: in OM Workspace, choose **Camera** {{arrow}} **Customer Settings** {{arrow}} **Load**.
6. Delete **E1479999.BIN** from the card. You can also delete the **OM3MOD** folder.

!! The reset in step 4 clears your own settings too, custom modes included. Do not skip it: an update changes the firmware, but not the settings that the camera has saved. A button set to a
  Caduceus function, for example, would stay that way, and the stock firmware does not know that function.
!! Do not load settings that you saved while Caduceus was installed. They can bring its values back.

## st-sd | A quick way with the SD card version (beta)

Take the card out, or use one without the **OM3MOD** folder, and switch the camera on. It then runs as stock until you put the card back. The loader stays in the camera but does nothing.

!! First set Image Aspect to a stock shape in every custom mode, and set buttons and dials with Caduceus functions back to stock ones. They stay as they are when the card is out. Do the same before you remove **SDFULL.BIN** from the card.
!! If you forget the shape, the loader sets the Image Aspect in use to 4:3 when you switch on in a photo mode. It does not change the ones stored in custom modes.
