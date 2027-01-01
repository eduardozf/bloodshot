# Using Bloodshot

- [The basics](#the-basics)
- [Shortcuts](#shortcuts)
- [Open menus](#open-menus)
- [Scrolling captures](#scrolling-captures)
- [Several screens](#several-screens)
- [Uploads](#uploads)
- [Scripts](#scripts)

## The basics

### Pick an area

Press Print and drag. The size shows as you go. Space picks a whole window instead.

<img src="../assets/readme/pick.png" alt="The price box of a web page being picked on a dimmed screen, with its size above it" width="720">

### Hide something

Press B and drag over keys, names or addresses.

<img src="../assets/readme/hide.png" alt="Three API keys, pixelated" width="720">

### Measure

Point at a button or a gap and press an arrow key to see its size in pixels.

<img src="../assets/readme/measure.png" alt="A button measured in pixels, with its distance to the picture beside it" width="600">

### Magnify

Press M and drag from the small thing to where the big one should go.

<img src="../assets/readme/magnify.png" alt="Fine print enlarged by a magnifier" width="720">

### Add a backdrop

The picture button in the toolbar adds a backdrop, rounded corners and a shadow.

<img src="../assets/readme/backdrop.png" alt="Code on an orange backdrop with rounded corners and a shadow" width="720">

## Shortcuts

| In the picker | What it does |
| --- | --- |
| Space | Pick a window instead |
| Z | Zoom in, to the pixel |
| Shift | Keep it square |
| Enter | Take the whole screen |

| In the editor | What it does |
| --- | --- |
| A T R O P H | Arrow, text, rectangle, oval, pen, highlighter |
| B N S E M | Blur, numbered step, spotlight, erase, magnifier |
| Arrow keys | Measure across or down what's under the pointer |
| Scroll while measuring | How different a colour has to be to count as an edge |
| Tab | Copy the colour under the pointer |
| Drag, then Enter | Crop |
| Ctrl+C | Copy the edited picture |
| Ctrl+Shift+C | Copy just the selected annotation, to paste it in the editor with Ctrl+V. With none selected, or a blur or eraser mark, copy the picture. |
| Ctrl+V | Paste that annotation, or the picture on the clipboard |
| Arrow keys, Home, End while typing | Move through the text, and select with Shift |
| Ctrl+A, Ctrl+C, Ctrl+X while typing | Select all of the text, copy or cut what's selected |
| Ctrl+S | Save |
| Ctrl+O | Read text or a QR code from the selection or the edited picture |
| Ctrl+Shift+S | Save the current picture as a new file |

## Open menus

On GNOME, choose **Capture in 3 seconds** in Bloodshot's menu, open the menu or panel you want in the picture, and wait. If you have several screens, it takes the one where you chose it. Bloodshot's menu is in the tray, and also opens when you start Bloodshot again.

A shortcut can't do that by itself, as GNOME ignores shortcuts while one of its own menus is open, such as the calendar or the quick settings. If you want Print to work there, add Bloodshot's extension for GNOME 46 to 51. With a program's menu open, Print works either way, but only the extension closes that menu for you. Without it, your first click in the picker does.

The extension also helps **Capture screen** follow the pointer across monitors in GNOME’s overview or while you hold a mouse button. It runs inside GNOME Shell, so new installations leave it off unless you ask for it.

```sh
./install.sh --extension           # run from the release folder (0.5.0 or later), then log out and in once
./install.sh --remove-extension    # takes out only the extension
```

With a package, that's `bloodshot-setup --extension` and `bloodshot-setup --remove-extension`. Updates keep the extension as you have it: on, off or not there. You can also switch it off in GNOME's Extensions app.

These options first appeared in 0.5.0. In 0.4.0 and earlier, `install.sh` adds the extension even if you pass `--remove-extension`. With one of those versions, switch it off in the Extensions app. It then stays off when you update.

## Scrolling captures

On X11, Bloodshot scrolls the page for you. On Wayland only the desktop can do that, so you scroll, and Bloodshot joins what it sees until you press **Done**.

## Several screens

**Capture screen** takes the one the pointer is on. In GNOME's overview, or with a mouse button held, that needs Bloodshot's [GNOME extension](#open-menus). Without it, you may get the screen the pointer was on before.

## Uploads

They go to your own S3-compatible bucket, and nowhere else. The bucket's secret key is kept in your keyring, or in the settings file if that can't be used.

## Scripts

Everything also works from a script:

```sh
bloodshot area                          # pick an area
bloodshot 'grab/area?then=copy,save'    # and say what happens next
bloodshot grab/delayed=5                # wait five seconds
bloodshot --help                        # all the commands
```
