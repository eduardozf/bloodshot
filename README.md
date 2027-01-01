<div align="center">

<img src="assets/bloodshot.svg" alt="" width="96">

# Bloodshot

A fast screenshot tool for Linux.<br>
Capture an area, mark it up, copy it.

[![Release](https://img.shields.io/github/v/release/eduardozf/bloodshot?color=b3142c)](https://github.com/eduardozf/bloodshot/releases/latest) [![CI](https://github.com/eduardozf/bloodshot/actions/workflows/ci.yml/badge.svg)](https://github.com/eduardozf/bloodshot/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/license-MIT-b3142c)](LICENSE)

<img src="assets/readme/editor.png" alt="A capture in Bloodshot's editor, with a box, numbered steps, a label, a highlight and a blurred address" width="760">

</div>

## Install

**Ubuntu 22.04+, Debian 12+**

```sh
curl -fLO https://github.com/eduardozf/bloodshot/releases/download/v0.5.0/bloodshot_amd64.deb &&
echo "5decec0cc44c6d2a64136eecfcc3519fb0ccac983b3c9a39c35d595f3bf99571  bloodshot_amd64.deb" | sha256sum -c &&
sudo apt install ./bloodshot_amd64.deb &&
bloodshot-setup --autostart
```

The last line gives Bloodshot GNOME's Print key and starts it at login.

Bloodshot is made for GNOME on Wayland, and also works on X11 and on Sway-like desktops.

**Something else?** [Arch](docs/install.md#arch) · [Without sudo](docs/install.md#without-sudo) · [From source](docs/install.md#from-source) · [Upgrading from 0.3.0 or earlier](docs/install.md#upgrading-from-030-or-earlier)

## Use

1. Press <kbd>Print</kbd> and drag over what you want. <kbd>Shift</kbd>+<kbd>Print</kbd> takes the whole screen.
2. Mark it up in the editor that opens.
3. Press <kbd>Ctrl</kbd>+<kbd>C</kbd> to copy it, or <kbd>Ctrl</kbd>+<kbd>S</kbd> to save it.

The keys you'll use most:

| Key | In the editor |
| --- | --- |
| <kbd>A</kbd> | Arrow |
| <kbd>T</kbd> | Text |
| <kbd>R</kbd> | Rectangle |
| <kbd>N</kbd> | Numbered step |
| <kbd>B</kbd> | Blur |
| <kbd>Ctrl</kbd>+<kbd>O</kbd> | Copy the text or QR code in the picture |

[All shortcuts](docs/guide.md#shortcuts) · [Capturing open menus](docs/guide.md#open-menus) · [Scripts](docs/guide.md#scripts)

## Benchmark

| | **Bloodshot** | GNOME | Flameshot |
| --- | ---: | ---: | ---: |
| Open the picker | **62 ms** | 200 ms | 772 ms |
| Save an area | **8 ms** | 69 ms | 37 ms |
| Save the screen | **177 ms** | 324 ms | 590 ms |

GNOME 46 on Wayland, with Bloodshot's [optional GNOME extension](docs/guide.md#open-menus). [More tools and how it's measured](docs/comparison.md)

---

Written in [Blood](https://github.com/anomalyco/blood). Inspired by [Shottr](https://shottr.cc) for macOS, and not affiliated with it. [MIT License](LICENSE).
