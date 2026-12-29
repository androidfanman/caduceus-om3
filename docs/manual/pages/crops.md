<!-- Sources: crop.s, firmware/crop.py, docs/USING.md "Crop modes", research/notes/areas/crop.md. -->
{{i:XPan;21:9;5:4;Image Aspect;Panorama;Crop shapes}}Caduceus adds three shapes to the camera's Image Aspect. XPan is the long panorama of a famous film camera, 21:9 is a cinema shape, and 5:4 is close to a large-format print.

@ Super control panel: **OK** {{arrow}} **Image Aspect**
@ Menu: {{menu:Shooting Menu 1|1. Basic Settings/Image Quality|Image Aspect}}

1. {{scr:scp-xpan:The super control panel with Image Aspect on XPan}}Select the Image Aspect cell on the super control panel.
2. Turn a dial to **5:4**, **XPan** or **21:9**. Live view shows the new shape.

{{pics:crop-54=5:4|crop-219=21:9|crop-xpan=XPan}}
cap: Illustration. The bright part is what the JPEG keeps.

|Shape|Size of a Large JPEG|Good for|
|---|
|[5:4]|4864 x 3888|Portraits, prints|
|[21:9]|5184 x 2224|Cinema-style scenes|
|[XPan]|5184 x 1920|Landscapes, streets, long rows of things|

## cr-same | What works inside the shape

- The focus target, subject detection, Magnify, the grid and the histogram stay inside the shape.
- A film's border fits it too. {{see:border}}
- The camera keeps the shape after you switch it off, and in custom modes.
- {{i:RAW files and image shape}}RAW files keep the full picture with the shape marked, as with the camera's own shapes.

?? You can also change the shape later, in the camera. {{see:edit}}

## cr-limits | Limits

!! **Set Image Aspect to a stock shape, such as 4:3, before you go back to stock firmware.** Do this in every custom mode that uses XPan, 21:9 or 5:4. {{see:stock}}
!! <span class="ver">SD card version (beta)</span> Do the same before you use the camera without the card, or remove **SDFULL.BIN** from the card.
!! For photos only.
!! {{i:Phone app, live view}}Live view in the phone app stays in the 4:3 shape.
