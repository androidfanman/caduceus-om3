# Using Caduceus for OM-3

This page is for **v0.42.1**, the latest version. Not installed yet? Start with [Install](INSTALL.md).

> [!NOTE]
> Caduceus works on the **COLOR** profiles (COLOR 1–4) and your **films** (FILM 1–20). The Monochrome profiles keep
> the camera's own settings.

## In one minute

- Your films are ready as soon as you switch on (from v0.30; earlier versions loaded them at the first half-press).
- Turn the creative dial to **COLOR** and open **Picture Mode**. After COLOR 1–4 the list shows your films,
  **FILM 1–20**. Pick one: its name becomes the big title, and the shooting screen and viewfinder show it.
- Change anything on the rows below: the film changes at once, and so does live view (from v0.40-beta split toning,
  Split Tone Balance, the RGB curves and B/W too; before, they showed after a half-press).
- Your changes stay with that film, even after you switch the camera off.
- **Hold OK** on a film to put it back the way it was built.

<!-- picture: Picture Mode list with FILM 1 (Portra 400) selected -->

## Choosing a film

1. Turn the creative dial to **COLOR**.
2. Open **Picture Mode** (from the super control panel or the menu).
3. The top row lists **COLOR 1–4, then FILM 1–20**. Turn to the film you want.

Your films load from the camera's own memory as it starts. New card files (`FILMS.BIN`, or the older `LOOKS.BIN` and `CURVES.BIN`) are read at
the first half-press. The camera remembers the film you were on when you switch it off.

What each of the 20 film sims looks like: [the film sims](../README.md#the-20-film-sims).

From v0.40-alpha Picture Mode stays open 30 s when you leave it alone (8 s before); other screens still close after 8 s.

**Quicker:** on the super control panel, select the Picture Mode cell and turn a dial. It steps through COLOR 1–4, then
FILM 1–20.

**Fewer films in the list:** on the menu's **Picture Mode Settings** page, take the tick off a film as you do for the camera's own
picture modes. The films come after COLOR 4 there. P/A/S/M and each custom mode keep their own ticks. Take the tick off
the film you are on and the camera goes to COLOR 1.

**In RAW Data Edit** the films are in the Picture Mode list too. A RAW developed on a film uses that film's own color,
contrast and tone settings, and the new photo's EXIF names it. JPEG Edit offers no COLOR profile and no film.

**In video and S&Q** there are no COLOR profiles and no films. Video has its own **Picture Mode** setting, on the video
menu's Picture Mode/WB page. With **Same as photo** (the photo camera icon) and the Creative Dial on COLOR, video uses the
camera's own pictures, Natural at first, and Picture Mode lists those. The other dial positions work as on the original
firmware. Your COLOR or film is back, with your changes, as soon as you switch to photo mode, and nothing you set in video
changes it. With any other choice it lists the camera's own
video presets (Cine1, Cine2, Flat, OM-Log400, HLG), as on the original firmware. H.265 has only OM-Log400 and HLG.

## Naming COLOR 1–4

*Not in v0.42.1: this comes with the next release.*

In Picture Mode, on COLOR 1, 2, 3 or 4, press **INFO** ("Name INFO" above the title). Type a name (up to 12
characters) and choose **End**; **MENU**, a half-press, the mode dial or the power switch leaves it as it was. Picture Mode then shows it in place of "Color Profile 1". Delete all the letters to get the camera's own name back. The same is in
**Shooting Menu 1 > Custom Mode**, below C1–C5, which keep their own names.

<!-- picture: super control panel with the Picture Mode cell showing a film name -->

## Changing a film

The rows under Picture Mode change the film (or the COLOR) you're on, straight away:

| Row | What it does |
|---|---|
| **Tone Curve** (Highlight & Shadow) | A five-point tone curve, then a curve for each of red, green and blue. It opens on **Tone**, the five-point curve: the front dial picks a point, from black to white (Blacks, Shadows, Midtones, Highlights, Whites), and the rear dial moves it (−7 to +7). On Blacks and Whites plus lifts the blacks or brightens the whites, minus deepens or softens them. **INFO** steps on to **Red**, **Green** and **Blue**, which work the same way, and back to Tone; the colour curves are for photos only. Up to v0.41.1 the red, green and blue curves had their own **RGB** row, and INFO stepped the five-point curve through Sh / Hi, Mid and Blk / Wht pages. |
| **Color wheel (HSL)** | The colour wheel: change each colour's saturation, hue and brightness, and split toning (see below). |
| **Split toning** | From v0.41: its own row. A bar for the tint's colour, **Shadows**, **Balance** and **Highlights**; **INFO** steps them. Shadows and Highlights each tint the dark or the bright parts toward one colour (front dial: the colour, rear dial: the strength, 0 to 10, 0 = off). On **Balance** the rear dial moves where the two meet (−5 to +5). On the wheel, the dot is the tint you change and the ring is the other one. On Balance both are rings, and the white dot between them is the value. |
| **Color Mix** | Red, green and blue as dots on a color wheel: the rear dial makes the chosen colour stronger or weaker (Sat), the front dial turns it toward its neighbour (Hue), −10 to +10; **INFO** steps from red to blue to green, clockwise round the wheel. The larger white ring is Sat 0, the small one Sat −10, and a tick on the larger ring marks where each color starts. Greys stay grey. Photos only. One step is 10 units of Lightroom's Calibration sliders, so +5 here is +50 there. Up to v0.42.1 the range was −7 to +7 in other steps: your own mixes are converted once after the update and can look slightly different if they were strong. Up to v0.42.1 the front dial also moved the dot the other way round; now it goes the way the color wheel's marker does. Up to v0.42-beta the page showed the dots on a plain ring, and INFO stepped red, green, blue. |
| **Color Channels** | Called Channel Swap from v0.41 to v0.42-beta. Off, B&W, R-G, G-B, R-B, GBR or BRG. B&W makes the film black and white. The others swap the camera's colour channels before the film's Color Mix, for false-colour looks such as infrared film (with R-G, green leaves turn red). Photos only. See [Color Channels](#color-channels). |
| **Color Filter** | Only while Color Channels is on B&W: the camera's own Color Filter page, None or one of eight colours, each with a level. |
| **WB Compensation** | Shifts the colour balance: A–B (amber to blue) and G–M (green to magenta), −7 to +7. It is the camera's own WB compensation for the film's white balance mode, so the super control panel's White Balance screen shows the same value. Press **OK** to open the camera's own grid; **MENU** or **OK** brings you back. |
| **Contrast** | The camera's own contrast. |
| **Sharpness** | −5 = off, −4 to −1 softer, 0 the camera's normal, +1 and +2 crisper. |
| **Corrections** | One page, two values. **Noise Filter** (front dial): Off, Low, Std or High. On a COLOR, a "*" shows when it differs from the camera's own Noise Filter setting. **Vignette** (rear dial): On (the default) follows the camera's own **Shading Comp.** setting, so the dark corners from the lens are corrected only when Shading Comp. is on too (Shooting Menu 1 › 1. Basic Settings/Image Quality › Shading Comp.). Off = never corrected on this film, even with Shading Comp. on. Up to v0.41.1 each had its own row. |
| **Shading** | The camera's own Shading setting, −5 to +5: darker or lighter corners, as an effect. |
| **Glow / Clarity** | One page, one value (either dial). +1 to +5 adds Clarity (crisper local contrast). −1 to −5 adds a soft glow. Both show in live view. 0 = off. Up to v0.42-beta the signs were the other way round; saved settings keep their look. |
| **Halation** | One page, two values. **Strength** (rear dial), 0 to 5: a red-orange glow around bright lights, as on cinema film (CineStill). Works with or without Glow; fades out in bright daylight scenes. The halo fades away from the light. Saving takes a little longer with it on (much less since v0.30.3, and less again since v0.40-beta3). **Radius** (front dial): Tight, Medium or Wide, how far the glow spreads (about 32, 64 and 128 pixels). Each film keeps its own. Up to v0.41.1 Radius had its own row, and up to v0.42-beta a fourth setting, Bloom; a film set to Bloom now uses Medium. |
| **Film Grain** | One page, two values. **Strength** (rear dial): our own colour grain, Off and 1 to 5 (a film's Low / Med / High become 2 / 3 / 5); highlights stay white and Halation keeps its glow. Added in colour, with no extra wait after the photo. **Size** (front dial): Fine, Medium or Coarse. Up to v0.41.1 Size had its own row. |
| **Border** | −5 to +5, the same width on every side: minus is black, plus is white, 0 is off. JPEG only: the photo keeps its size and the border covers its outer edge; RAW is untouched. From v0.41 live view shows the whole band, on the rear screen and in the viewfinder, and on the COLOR / FILM pages; the grid stops at it. Not in video. |

The rows come five to a page, in the order of the table above: the tone curve and the color rows first (Tone Curve to Color
Channels, and Color Filter on B&W), then WB Compensation and Contrast, then Sharpness and Corrections, then the effects
(Shading, Glow / Clarity, Halation, Film Grain) and Border last. The 20 film sims have their own Color Mix and RGB
curves once the camera has taken `CURVES.BIN` (from v0.30); changing them on a film gives it a "*" like any other row.

<!-- picture: the Picture Mode rows for one film -->

## The colour wheel (HSL)

1. Go to the **color wheel** row and open it.
2. The **H / S / L bar** under the wheel shows the chosen colour's **Hue**, **Saturation** and **Lightness** together.
   It opens on **Hue**; **INFO** steps Hue → Saturation → Lightness.
3. The **front dial** picks the colour, the **rear dial** sets the value.
4. Each step has its own wheel. A dot sits on the color its slider gives: −5 near the middle, 0 on the ring halfway,
   +5 near the rim. The wheel shows one slider at a time, as if the other two were at 0.

The 12 colours run clockwise from Yellow at 12 o'clock: Yellow, Orange, Orange-red, Red, Magenta, Violet, Blue,
Blue-cyan, Cyan, Green-cyan, Green, Yellow-green.

- **Hue**, −5 to +5: plus turns a colour toward its clockwise neighbour (Yellow toward Orange).
- **Lightness**, −5 to +5: makes that colour darker or brighter.

**Split toning** has its own row under the wheel (from v0.41; before, the wheel's Shadows and Highlights pages). For a
classic split tone use both: for example blue shadows and orange highlights.

<!-- picture: the colour wheel with its H / S / L bar; the Split toning row -->

## Your changes are kept

- Change a film and the change stays: switch to another film and back, or switch the camera off and on, and it's
  still there. COLOR 1–4 keep their own changes the same way: a film never touches them.
- The camera saves your changes in its own memory when you go back to shooting and when you switch off.
- A **`*`** after a name means it's changed: after FILM n, something differs from how the film was built; after
  COLOR n, something differs from the camera's factory settings. A row with its own `*` is one of the changes.

**To start over:**

- **Hold OK on a film** in the Picture Mode list: the film goes back to how it was built.
- **Hold OK on the Color wheel row:** Hue, Saturation and Luminance go back, to the film's values or, on a
  COLOR, the factory ones. The rest of the profile stays.
- **Hold OK on the Split toning row:** Shadows, Highlights and Balance go back the same way.
- **Hold OK on COLOR n:** that COLOR goes back to the camera's factory settings.
- **Initialize All Settings** (the camera's own reset): each film's colors, contrast, tone and ticks go back to how it was
  built, as COLOR 1–4 go back to the factory ones. The Extras (split toning, Halation, Border and so on) stay.
- **Hold OK on the Tone Curve row:** Tone, Red, Green and Blue all go back together, whichever of the four is open.

## Buttons and the Creative Dial

Both are in the camera's **Button Function** menu, with the other buttons.

- **Arrow keys:** set the arrow pad (✥) to **Direct Function**. Then ▲ ◀ ▶ ▼ each have their own row: pick most functions
  for each. Press, long press, and hold with a dial turned work as on the other buttons. Nine
  functions are not offered. Magnify, Multi Function, HDR, High Res Shot, Live ND and Live GND use the arrows
  themselves; an arrow cannot turn Keystone Comp. and Flicker Scan off again; and REC does nothing on one. Put them on
  Fn, Delete or another button. An arrow that had Keystone Comp., Flicker Scan or REC set before reads as Off.
- **Delete button** (v0.29.3): its row (the trash can, after ▼) takes any function Fn can, in photo and video mode.
  Playback still erases with it; Off keeps it as before.
- **Creative Dial:** the rows **CRT, ART, COLOR and MONO** are the four positions of the front dial. Set each to
  **Normal** (its usual mode), **CRT**, **ART**, **COLOR** or **MONO**.
- **A film per position:** every position set to COLOR remembers the COLOR 1–4 or FILM 1–20 you pick while the dial is
  on it. Set all four to COLOR and you have four films on the dial.
- When you switch the camera on, your films are ready and the dial position's setting is in effect.

## The film's white balance

Each film and COLOR remembers the white balance mode you last used with it (any mode, Custom WB with its Kelvin), as it
keeps its HSL. Picking the film brings that mode back; one that never had its own gets Auto. The camera's own picture
modes (Natural, Vivid, ...) keep the white balance mode the last film left.

WB compensation (the A-B / G-M shift) is kept apart for films and for the camera's own picture modes. Each film and
COLOR has one shift of its own: on a film, the super control panel's White Balance screen shows the film's shift, a
change you make there goes into the film at once (it gets a "*"; resetting the film brings its own back), and your
photos use the film's shift in place of the camera's. Turn the Creative Dial to the camera's own picture modes and the
camera's own compensation is there, as you left it; a change there is the camera's and never reaches a film. No
half-press is needed in between. Set a film's shift in LookLab too.

On a film, the "*" on a WB mode means you changed the shift. Only the WB mode in use shows it, and it goes when the shift
is the film's own again. On a COLOR, any shift other than 0 counts as a change. On the fine-tune screen
itself the "*" still shows for any shift that is not 0.

## The film in your photos

Every JPEG taken on a FILM keeps the film in its EXIF: the name (Image Description, for example `FILM 9 Velvia 50`) and
the whole recipe as a short code in the User Comment: the film as it was set when you took the photo, with your
changes on the camera and the white balance. Open the JPEG in LookLab (**Open...**), or paste the
comment into **Open…**, and the film is added to your films. Photos on COLOR 1–4 with your own settings, CRT, ART
and MONO don't get one. From v0.40.3-beta playback shows each photo's own film, read from the photo (a photo taken
with no film shows "COLOR n").

## New films from LookLab

The [LookLab](https://androidfanman.github.io/caduceus-om3/looklab/) is a web page for making and changing films on your
computer, with a preview. It starts with the same 20 film sims.

1. Make or change your films in LookLab.
2. Under **Export › Firmware on the camera** choose **v0.43 or later**.
3. **Save to card** (Chrome or Edge): it writes `OM3MOD/FILMS.BIN`, your films with their names, curves, grain,
   Halation Radius, Color Channels, and ISOs in one file. (Or download the card folder and copy it to the card.) Then
   switch on and half-press once.

The camera takes the card's films into its own memory when they differ from its own. Swapping cards swaps the films;
the same card again changes nothing. A film you changed in LookLab starts again as you built it there; the other films
keep the changes you made on the camera, and your selection and Extras stay. To put one film back as built, hold OK on
it in Picture Mode. (Older firmware reads the separate `LOOKS.BIN`, `NAMES.BIN`, `CURVES.BIN` and `FILMISO.BIN`: pick
its version under *Firmware on the camera*.)

More on LookLab: [how to use it](CONTROL_PANEL.md).

## Crop modes: XPan, 21:9 and 5:4 (from v0.40; built in from v0.42)

Image Aspect has three more choices, on the super control panel and in the Image Aspect menus: **5:4**, **XPan**
(65:24, the panoramic film camera's shape) and **21:9**. From v0.42 they work as if the
camera had them from the start ([#204](https://github.com/androidfanman/caduceus-om3/issues/204)).

- **Photos:** JPEGs are saved at that shape: XPan 5184 × 1920, 21:9 5184 × 2224, 5:4 4864 × 3888. RAW keeps the whole
  sensor with the crop marked, as for the camera's own ratios. The JPEG's XMP names the crop (`cad:Crop`, see
  [the file formats](FORMATS.md)), because the camera's own photo data calls XPan 7:6 and 21:9 6:5.
- **Shooting:** live view shows the crop. The grid lines, the green frame lines (also at viewfinder Styles 1 and 2),
  the histogram and a film's Border fit inside it.
- **Focus:** the focus target, its area and subject detection's frames stay inside the crop, and the camera focuses
  where the target is.
- **Magnify** stays inside the crop.
- **RAW Data Edit and JPEG Edit** offer 5:4, XPan and 21:9 under Aspect, and the JPEG they make carries its own crop.
- **Image review and playback** show XPan, 21:9 or 5:4 with the quality (for example LSF+RAW).
- **Switching on:** the camera saves the crop as its own setting, so it is there at every switch-on, in custom modes
  too. A crop saved by an older build starts once in 16:9: set it again.
- **Before you flash the stock firmware, set Image Aspect to a stock ratio** (4:3, 16:9, ...), in each custom mode
  too. The stock firmware doesn't know the crops: with XPan saved, its ratio label is blank and photos come out in its
  hidden 7:6 shape (4544 x 3888) until you pick a ratio again; focus works. The SD card build has the crops too; started without its card files it sets a crop to 4:3 itself. Before you
  take `SDFULL.BIN` off the card, set a stock ratio.
- The phone app's live view shows a crop in 4:3's shape. Photos only. LookLab previews the crops.

## Centre lines: Cross and Ticks (from v0.41)

Custom menu → **5. Grid/Other Displays** → **Grid Settings** → **Displayed Grid** has two more choices after the
camera's own: **Cross** (a line down the middle and one across) and **Ticks** (short marks at the middle of each edge
and a small cross in the centre, so the picture stays clear). They help keep the horizon level and split a photo into
two halves, and in XPan, 21:9 and 5:4 they sit inside the crop. With a film's Border on, Ticks shows only its centre
cross beside the frame. Like the camera's own grids, they also show in video.

## The level gauge: a line across the picture (from v0.42)

Custom menu → **5. Grid/Other Displays** → **Grid Settings** has four rows for the level gauge, after the camera's own:

| Row | Choices | Default |
|---|---|---|
| **Level Gauge** | **Standard**: the camera's own gauge. **Caduceus**: one line across the picture that turns and moves with the camera | Standard |
| **Level Color (Tilted)** | The line's color while the camera is not level: White, Red, Yellow, Orange, Green, Light Blue, Blue or Magenta | White |
| **Level Color (Level)** | Its color when the camera is level: the same eight | Green |
| **Level Line Shows** | **Both**; **Horizontal**: the line only turns, for a camera leaning to one side; **Vertical**: it only moves up and down, for a camera pointing up or down | Both |

The last three change only the Caduceus line. To see the level, press **INFO** until the display that has it comes up. The
line works with the camera held upright too, and in the viewfinder.

## Choosing what the shooting screen shows (v0.40-beta)

Custom menu → **4. Information** → **Camera Info Settings** → **Information 1**, **2** or **3** (press ▶): after the
camera's own four rows come 18 tick rows (Shooting Mode, Shutter Speed, Aperture Value, Exposure Comp., Exposure Level
Meter, ISO, WB, Picture Mode, Image Stabilizer, AF Mode, Subject Detection, Drive Mode, Metering, Image Aspect, Record
Mode, Remaining Files, Remaining Movie Time, Touch screen; Exposure Level Meter, Subject Detection and Image Aspect from
v0.40-beta2). Remaining Files is the number of photos left; Remaining Movie Time is the video time left beside it, such
as [10:45] (its own row from test build rt1; before, Remaining Files hid both). Untick a row and that item leaves that
display; INFO steps through your displays as before. Rear screen only, from the first
half-press after switch-on; the viewfinder, video and playback are unchanged.

The camera's **Firmware Version** page (wrench tab, page 6) shows Caduceus's version under OM's.

## A film's own ISO (Film ISO, from v0.41)

A film sim can have an ISO of its own, like a roll of film: ISO L80, L100, or 200 to 102400. While that film is the
Picture Mode, the camera holds its ISO in the photo modes (P, A, S, M, B and the custom modes): the ISO changes to it
when the Picture Mode screen closes, and turning ISO on the super control panel or the ISO screen leaves it there.
Pick a film without one, or take the card out, and the ISO you had before comes back. Video and S&Q are left alone.
A mode that doesn't allow the film's ISO (the camera refuses it) keeps its own until the mode or film changes.

The ISO is chosen for each film in LookLab and saved to the card with the films (in `FILMS.BIN` from v0.41,
`FILMISO.BIN` before); the code is `CODE.BIN` from the release (`ISOLOCK.BIN` up to v0.41-beta9). Without them the camera works as before. In LookLab,
pick the ISO in the film's Film ISO row and choose "v0.43 or later" under Export › Firmware on the camera.

## The Fn lever keeps Drive and Subject Detection (from v0.41)

Each position of the Fn lever remembers its own **Drive** mode and **Subject Detection**, as the camera already does
for the AF settings in mode2. Set them while the lever is on a position, any way you like (menu, super control panel,
a button, a custom mode); flip the lever and the other position's come back. Flipping the lever while the camera is
off works too: the right ones are there when it comes on, with no half-press needed.

**Per custom mode (from v0.41.1):** P, A, S, M and B share one set, and C1 to C5 each keep their own, as they do
for the films. A custom mode follows its Save Settings (Hold keeps lever changes made in it, Reset forgets them when
you leave it), and Assign › Set / Recall copy the lever's settings with the rest.

Photo modes only (P, A, S, M, B and the custom modes): in video and S&Q the lever does what the camera does. Nothing
happens with Fn Lever Function set to Off, or with the lever used as a power lever. A Drive mode the shooting mode
doesn't allow is left as it is. Nothing to put on the card: it's kept in the camera's memory.

## Peaking from the menu (from v0.41)

Two rows at the bottom of the camera's **MF Assist** page (AF tab › 7. MF › MF Assist) change how the peaking you
switch on with a button (a button set to **Peaking**) behaves:

- **Peaking at half-press:** **Off** (as the camera came), **Keep on** (peaking stays on while you half-press; it goes
  off for the shot and comes back after), or **Half-press only** (after the button, peaking shows only while you
  half-press).
- **Peaking stays on:** **On** brings the button's peaking back by itself after the menu, the control panel, the mode
  dial or a lens change; pressing the button again switches it off. With a manual lens (no contacts) it comes on at
  the first half-press after you switch the camera on. Photo modes only.

Press **OK** on a row to step to its next choice. While the first row is not Off and the button's peaking is on,
**PEAK** shows in the top row of the shooting screen. Both rows start Off, and the camera keeps your choices.

The rows work on the **button's** peaking only. The camera's own MF Assist › **Peaking** (peaking when you turn the
focus ring in manual focus) is not changed: with it On, the focus ring's peaking comes on by itself in MF and the
Peaking button switches it off. Set it to Off if you want the button and these rows to decide.

## Dial Swap: a button that swaps the dials (from v0.41)

**Dial Swap** is a new choice in every Button Function list (Custom Menu › Button Settings › Button Function), just
before **Picture Mode** and Off (up to v0.42, just after Off). A press gives the front and rear dials the jobs you set for the Fn lever's position 2 in Custom Menu › Dial
Settings › Dial Function (each mode has its own); another press gives back position 1's. The dial marks on the
shooting screen move with it at once, as when you flip the lever.

- The lever wins: flipping the Fn lever ends a swap, so after a flip the dials always do what the lever says.
- With Fn Lever Function mode1 the button swaps whatever the lever chose; with mode2 or Off the button alone switches.
- Every power-on starts unswapped. Nothing to put on the card.

**Picture Mode** is for the photo buttons only: Caduceus is for photos, so the video buttons' lists don't offer it. A video
button you set to it before reads as Off and does nothing.

## Metering and Image Aspect on a button

**Metering** and **Image Aspect** are two choices in every photo button's Button Function list (Custom Menu › Button
Settings › Button Function), near the end, before **Night Mode**. A press opens the camera's own row of choices at the
bottom of the screen, as a Drive button does:

- **Metering:** ESP, Center-Weighted, Spot, Spot Hilight, Spot Shadow.
- **Image Aspect:** 4:3, 16:9, 3:2, 1:1, 3:4, and the crop modes 5:4, XPan and 21:9.

Turn a dial or press ◀ ▶ to pick, then press OK or half-press the shutter. The camera keeps your choice as if you had set
it in the Super Control Panel. The video buttons' lists don't offer these two. Nothing to put on the card.

## Night Mode: red menus and dim screens on a button

**Night Mode** is a choice in every Button Function list (Custom Menu › Button Settings › Button Function), just before
**Dial Swap**. A press turns all text, icons and menus red and dims both the rear screen and the viewfinder, so the
camera spares your eyes in the dark; another press gives back the colors and your own brightness.

- The live picture and your photos in playback keep their colors and only look dimmer. Your photos don't change.
- The screens go to the camera's own lowest brightness, -7. Your brightness settings are not touched.
- Everything drawn over the picture turns red, so the histogram and our color pages lose their colors while it is on.
- Every power-on starts with it off. Nothing to put on the card.

## A minimum shutter speed on a dial in A (from v0.41)

In A mode a dial can set the camera's own **ISO-A Lowest S/S** (Shooting Menu 1 › 3. ISO/Noise Reduction: the slowest
shutter speed Auto ISO lets A use before it raises the ISO). Choose **ISO-A Lowest S/S** for a dial in Custom Menu ›
Dial Settings › Dial Function › **A** (on either dial, on either Fn lever position; it moves with the lever and Dial
Swap like any other choice).

- Turn that dial to step the minimum in 1/3 steps from 60" to 1/8000. **Off** (the camera's "Auto", as it came) is one
  step below 60". From Off, a step toward faster speeds switches it on at the speed it last had (1/250 the first time);
  a step toward slower speeds while Off does nothing.
- While a dial has it, the shutter speed is lit with that dial's mark, so you can see which dial sets it. For about 2 s
  after a click, the minimum shows in the shutter speed's place, as S mode shows its speed; then the metered speed
  comes back, still lit.
- The exposure is the camera's own: with ISO Auto the camera keeps the shutter at or faster than the minimum and raises
  the ISO; once the ISO reaches its upper limit the shutter goes slower. With a fixed ISO, or a film with its own ISO
  (Film ISO), the minimum has no effect, as on the camera without Caduceus.
- P, S, M and video are unchanged. The camera keeps the value over power off.

## An ISO upper limit on a dial in A (from v0.41)

In A mode a dial can also set the camera's own **ISO-Auto upper limit** (Shooting Menu 1 › 3. ISO/Noise Reduction ›
ISO-A Upper/Default, the first number: the highest ISO Auto ISO may use). Choose **ISO-A Upper Limit** (the box says
"ISO Limit") for a dial in Custom Menu › Dial Settings › Dial Function › **A**, on either dial and lever position.

- Turn that dial to step the limit in 1/3 steps from ISO 200 to 102400. It stops at the ISO-A default (the second
  number), so the limit is never below it.
- While a dial has it, the ISO on the shooting screen is lit with that dial's mark. For about 2 s after a click, the
  limit shows in the ISO's place; then the ISO the camera picked comes back, still lit.
- Only with ISO Auto. Together with ISO-A Lowest S/S on the other dial: the shutter stays at or faster than the
  minimum while the ISO rises to the limit; past it, the shutter goes slower.

## Color Channels

This row is under Color Mix in COLOR 1–4 › Picture Mode. From v0.41 to v0.42-beta it is called Channel Swap.

- **Off:** the film's own colors.
- **B&W:** a black and white film.
- **R-G**, **G-B**, **R-B**, **GBR**, and **BRG** swap two of the camera's color channels, or turn all three round, before
  the film's Color Mix. They give false-color looks such as infrared film. With **R-G**, green leaves turn red and red
  things turn green. Grays stay gray.

Each COLOR and film keeps its own. The row works on photos only, like Color Mix, and leaves video alone. A film made in
LookLab can carry its own choice, and picking the film sets the row. A choice that you change on the camera stays until you
pick the film again or reset the Mix row.

**Color Filter:** on B&W, the row **Color Filter** appears right under Color Channels. Its cell in the
left column reads "Color Level", as on MONO 1–4. It opens the page that the camera's own MONO 1–4 use. Turn one dial for the filter and the other for its level, Off to +3. Hold OK to go back to
the film's own filter, or to None on a COLOR. The filter is kept while another choice is on, and MONO 1–4 keep
their own.

| Filter | Effect |
|---|---|
| None | Keeps each color's natural brightness |
| Yellow, Orange, Red | Darken blue skies: a little, more, and a lot. Skin and reds get lighter |
| Green, Yellow-Green | Lighten leaves and darken reds |
| Magenta | Lightens reds and blues, darkens greens |
| Blue, Cyan | Lighten blues and darken reds |

- The film's Color Mix still works first, as a color filter of your own; the curves, contrast and split toning (a
  warm or cool tint on the grays) work as usual. The color wheel has no color left to change.
- Halation glows gray and Film Grain is gray on a black and white film.
## The look in the photo's XMP (from v0.42)

The camera writes the settings a JPEG was shot with on COLOR 1–4 into the photo's XMP (`cad:` fields: the film's
number and name, the three colour wheels as 12-number lists, tone, white balance, Glow / Clarity, Border, NR,
VigFix, Grain, Sharp, split toning, Halation, Tone Balance and the film's WB; the list is in `docs/FORMATS.md`, "XMP
fields"). Unlike the photo code, they are plain text, so photo apps that read XMP can show them, and they are there
for COLOR's own settings too. RAW files don't get them. LookLab's **Open…** takes such a photo. To see the fields in
exiftool by name:

```
exiftool -config docs/caduceus-xmp.config -XMP-cad:all photo.jpg
```

## Questions

See the [questions and answers](FAQ.md): no films in the list, settings that don't show in the photo, freezes, lost changes, video and more.

## The files on the card

From v0.29 the camera keeps your films, your changes and the Extras settings in its own memory, and Caduceus's code,
labels and guides are part of the firmware. The card only brings films in, in the `OM3MOD` folder at its top:

| File | What it is | Where it comes from |
|---|---|---|
| `FILMS.BIN` | From v0.41: the films and everything that goes with them in one file (`LOOKS.BIN`, `NAMES.BIN`, `CURVES.BIN`, `FILMISO.BIN` inside). The camera reads it first; a card without it works with the separate files as before | The release or LookLab |
| `CODE.BIN` | From v0.41: Film ISO's code (keep it with its firmware; `ISOLOCK.BIN` before) | The release |
| `LOOKS.BIN` | Films FILM 1–20, with their names: the camera takes them when they differ from its own (before v0.41-beta7: once, if it never had that set) | The release or LookLab |
| `CURVES.BIN` | The films' Color Mix and RGB curves (from v0.30; from v0.41-beta6 also their Film Grain, Grain Size and Halation Radius). Keep it with its `LOOKS.BIN` | The release or LookLab |
| `EDITS.BIN`, `BUNDLES.BIN` | Your changes and Extras from versions before v0.29: copied into the camera at the first start | Written by the camera before v0.29 |
| `GUIDES.BIN`, `LABELS.BIN`, `TONES.BIN` | Code, labels and guides of versions before v0.29 (ignored from v0.29) | The release, before v0.29 |
| `ISOLOCK.BIN`, `FILMISO.BIN` | Film ISO up to v0.41-beta9: its code (keep it with its firmware), and each film's own ISO | The release; LookLab |
| `FILMROLL/` | Film Rolls, only in the v0.41-beta2 to beta4 test versions: later versions never read it, so it can be deleted | The release, v0.41-beta2 to beta4 |

[`DEBUG.TXT`](https://github.com/androidfanman/caduceus-om3/releases/latest/download/DEBUG.TXT) (optional) turns on a debug log: the camera then writes `CADLOG.TXT`, and versions from v0.42 keep the one before as `CADPREV.TXT`. Only
add it if you're asked for a log, and delete it afterwards. Older versions also used `NAMES.BIN`; it's harmless. Technical details: [FORMATS.md](FORMATS.md).
