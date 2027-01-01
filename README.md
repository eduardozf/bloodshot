<div align="center">

<img src="assets/bloodshot.svg" alt="" width="112">

# Bloodshot

**Screenshots on Linux, without the wait.**<br>
Press Print, drag, let go. An area can be on disk in 8 ms.

[![CI](https://github.com/eduardozf/bloodshot/actions/workflows/ci.yml/badge.svg)](https://github.com/eduardozf/bloodshot/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/eduardozf/bloodshot?color=b3142c)](https://github.com/eduardozf/bloodshot/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-b3142c)](LICENSE)

[Benchmark](#the-fastest-one-we-could-find) · [What it does](#one-key-from-capture-to-done) · [Install](#install) · [Shortcuts](#shortcuts)

<img src="assets/readme/film.webp" alt="A race: one press of Print Screen, and Bloodshot's picker could open 12 times before Flameshot's opens once, 62 ms against 772 ms. Then the app: drag, mark up, hide, measure, magnify, catch menus and dress up." width="880">

<sub>[Watch with audio on YouTube](https://youtu.be/l7SXF3AKnAA)</sub>

</div>

## The fastest one we could find

<img src="assets/readme/benchmark.svg" alt="Bar charts of how long Bloodshot, GNOME's own tool, Flameshot, ksnip and gnome-screenshot take. The numbers are in the table below." width="100%">

<details>
<summary><b>All the numbers, memory included</b></summary>

| | **Bloodshot** | GNOME | Flameshot | ksnip | gnome‑screenshot |
| --- | ---: | ---: | ---: | ---: | ---: |
| Open the picker | **62 ms** | 200 ms | 772 ms | 189 ms | –¹ |
| Save an area | **8 ms** | 69 ms | 37 ms | –² | 534 ms |
| Save the screen | **177 ms** | 324 ms | 590 ms | –² | 714 ms |
| Memory, waiting | **3.1 MB** | –³ | 39 MB | 54 MB | –³ |
| Memory, after use | **29 MB** | –³ | 39 MB | 60 MB | –³ |

<sub>¹ Shows nothing until you drag. ² GNOME refuses the way ksnip asks. ³ Part of the desktop, or gone after each capture.<br>Medians of 12 rounds on 25 December 2026. GNOME 46 on Wayland, Intel i7-7700, one 1920×1080 screen, mouse at rest before letting go. Bloodshot with its optional GNOME extension, Flameshot 15.0.0, ksnip 1.10.1, gnome-screenshot 41.0.</sub>

</details>

[How it's measured, how to run it yourself](bench/README.md), and why [Shottr, Spectacle, Satty, Gradia and Shutter](bench/README.md#who-isnt-in-the-table) aren't in it.

## One key from capture to done

<p align="center"><img src="assets/readme/editor.png" alt="A capture in Bloodshot's editor, with a box, numbers and a label that point at things, a highlight and a blurred address" width="780"></p>

<table>
<tr>
<td width="50%" valign="top"><img src="assets/readme/pick.png" alt="An area being picked on a dimmed screen, with its size next to it"><br><b>Pick.</b> The screen holds still while you drag.</td>
<td width="50%" valign="top"><img src="assets/readme/menu.png" alt="An open right-click menu being captured"><br><b>Catch open menus.</b> <a href="#open-menus">You get 3 seconds to open one.</a></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="assets/readme/hide.png" alt="A name, a card number and an address, pixelated"><br><b>Hide.</b> Drag over what nobody should see.</td>
<td width="50%" valign="top"><img src="assets/readme/measure.png" alt="A button measured at 209 by 60 pixels, 44 from the picture beside it"><br><b>Measure.</b> Any gap or button, to the pixel.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="assets/readme/magnify.png" alt="A discount badge enlarged by a magnifier"><br><b>Magnify.</b> Make the small thing big.</td>
<td width="50%" valign="top"><img src="assets/readme/backdrop.png" alt="Code on an orange backdrop with rounded corners and a shadow"><br><b>Dress it up.</b> Backdrop, corners and shadow.</td>
</tr>
</table>

**And also:** arrows, text, numbered steps, highlighter, spotlight, crop, pin on top, colour picking with contrast, and copying the text or QR code out of anything you can see. Whatever you draw can be moved and resized later.

No Electron, no account, no telemetry.

## Next to the others

| | **Bloodshot** | GNOME | Flameshot | ksnip | Gradia | Satty |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| Captures on GNOME Wayland | ✓ | ✓ | ✓ | partly¹ | partly² | – |
| Drawing on captures | ✓ | – | ✓ | ✓ | ✓ | ✓ |
| Numbered steps | ✓ | – | ✓ | ✓ | ✓ | ✓ |
| Copying text | ✓ | – | – | plugin | ✓ | – |
| Reading QR codes | ✓ | – | – | – | – | – |
| Measuring in pixels | ✓ | – | – | – | – | – |

<sub>¹ With a setting, and without its own picker. ² Through GNOME's picker.<br>GNOME 46, Flameshot 15.0, ksnip 1.10, Gradia 1.14, Satty 0.23, from their documentation and source code in December 2026. Something wrong? Please open an issue.</sub>

## Install

For 64-bit Intel and AMD computers on Ubuntu 22.04, Debian 12 or newer. Run this in a fresh folder. The checksum comes from this README on the protected main branch, independently of the download.

**Upgrading from 0.3.0 or earlier?** Follow the manual steps below for this upgrade. The updater in 0.3.0 only checks a checksum from the same release. Once 0.3.2 is installed, Bloodshot verifies future updates with its built-in public key.

```sh
(
  set -eu
  tag=v0.5.0
  file=bloodshot-linux-x86_64.tar.gz
  case "$file" in
    bloodshot-linux-x86_64.tar.gz) sum=44c239da51959ada08f93b610aa479f773378b224c61af832d2e0e6164c05669 ;;
    bloodshot_amd64.deb) sum=5decec0cc44c6d2a64136eecfcc3519fb0ccac983b3c9a39c35d595f3bf99571 ;;
    PKGBUILD) sum=3000bffd0f6c5426ab77a7636eaaba98e0c2431915f6f0625839b8cd85212f3a ;;
    *) exit 1 ;;
  esac
  curl --disable -fsSL --proto '=https' --proto-redir '=https' -o "$file" \
    "https://github.com/eduardozf/bloodshot/releases/download/$tag/$file"
  printf '%s  %s\n' "$sum" "$file" | sha256sum -c -
  [ "$file" = bloodshot-linux-x86_64.tar.gz ] || exit 0
  tar xzf "$file"
  cd bloodshot-linux-x86_64
  ./install.sh --autostart
  ./shortcuts.sh          # GNOME: Print captures an area, Shift+Print the screen
)
```

It goes into `~/.local`, without sudo. For text, QR codes, uploads and file dialogs, also install `tesseract-ocr zbar-tools curl zenity`.

`./install.sh --remove` removes the app and restores the GNOME shortcuts saved by `./shortcuts.sh`. Your pictures and settings stay. Version 0.1.0 didn't keep a backup, so its shortcuts can only be reset to GNOME's defaults.

Bloodshot asks GitHub for new versions shortly after it starts and then once a day. You can turn that off in the settings. **Download** saves a verified file and stops reminders for that version. **Check now** brings it back. **Download and install** also replaces the installed copy. Both use `curl`. Starting with 0.3.2, Bloodshot checks the signature itself before saving or installing anything. You need no additional software or GitHub account for verification.

<details>
<summary><b>As a package, for everyone on the computer</b></summary>

First remove any installation in `~/.local` with `./install.sh --remove` from the folder you installed it from.

On Debian and Ubuntu, run the download block above with `file=bloodshot_amd64.deb`. Once verification succeeds, install the package.

```sh
sudo apt install ./bloodshot_amd64.deb
```

On Arch, run the download block with `file=PKGBUILD` and then `makepkg -si` after verification succeeds. The [AUR package called `bloodshot-bin`](https://aur.archlinux.org/packages/bloodshot-bin) belongs to a different project. Check the source before accepting updates from an AUR helper.

With either package, each user runs `bloodshot-setup` once to set up GNOME’s Print key. Use `bloodshot-setup --autostart` to also start Bloodshot at login. Before removing the package, each user should run `bloodshot-setup --remove`.

</details>

<details>
<summary><b>Build it yourself</b></summary>

With [Blood 0.0.26](https://github.com/anomalyco/blood/releases) on your `PATH`:

```sh
sudo apt install clang lld libx11-dev libxrandr-dev libxtst-dev libdbus-1-dev
git clone https://github.com/eduardozf/bloodshot
cd bloodshot
./install.sh --autostart
```

</details>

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

Everything also works from a script: `bloodshot 'grab/area?then=copy,save'`. See `bloodshot --help`.

<img src="assets/readme/settings.png" alt="Bloodshot's settings" width="480">

## Good to know

- Made for GNOME on Wayland, and works on X11 and on Sway-like desktops.
- In a scrolling capture on X11, Bloodshot scrolls the page for you. On Wayland only the desktop can do that, so you scroll, and Bloodshot joins what it sees until you press **Done**.
- With several screens, **Capture screen** takes the one the pointer is on. In GNOME's overview, or with a mouse button held, that needs Bloodshot's GNOME extension. Without it, you may get the screen the pointer was on before.
- Uploads go to your own S3-compatible bucket, and nowhere else. The bucket's secret key is kept in your keyring, or in the settings file if that can't be used.

---

<div align="center">

Written in [Blood](https://github.com/anomalyco/blood), from the picker to the PNG encoder. Inspired by [Shottr](https://shottr.cc) for macOS, and not affiliated with it.

[Contributing](CONTRIBUTING.md) · [Roadmap](https://github.com/eduardozf/bloodshot/issues?q=is%3Aissue+is%3Aopen+label%3Aroadmap) · [Changelog](CHANGELOG.md) · [Security](SECURITY.md) · [MIT License](LICENSE)

</div>
