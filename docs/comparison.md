# Bloodshot next to the others

## Speed

| | **Bloodshot** | GNOME | Flameshot | ksnip | gnome‑screenshot |
| --- | ---: | ---: | ---: | ---: | ---: |
| Open the picker | **62 ms** | 200 ms | 772 ms | 189 ms | –¹ |
| Save an area | **8 ms** | 69 ms | 37 ms | –² | 534 ms |
| Save the screen | **177 ms** | 324 ms | 590 ms | –² | 714 ms |
| Memory, waiting | **3.1 MB** | –³ | 39 MB | 54 MB | –³ |
| Memory, after use | **29 MB** | –³ | 39 MB | 60 MB | –³ |

<sub>¹ Shows nothing until you drag. ² GNOME refuses the way ksnip asks. ³ Part of the desktop, or gone after each capture.<br>Medians of 12 rounds on 25 December 2026. GNOME 46 on Wayland, Intel i7-7700, one 1920×1080 screen, mouse at rest before letting go. Bloodshot with its optional GNOME extension, Flameshot 15.0.0, ksnip 1.10.1, gnome-screenshot 41.0.</sub>

[How it's measured, how to run it yourself](../bench/README.md), and why [Shottr, Spectacle, Satty, Gradia and Shutter](../bench/README.md#who-isnt-in-the-table) aren't in it.

## Features

| | **Bloodshot** | GNOME | Flameshot | ksnip | Gradia | Satty |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| Captures on GNOME Wayland | ✓ | ✓ | ✓ | partly¹ | partly² | – |
| Drawing on captures | ✓ | – | ✓ | ✓ | ✓ | ✓ |
| Numbered steps | ✓ | – | ✓ | ✓ | ✓ | ✓ |
| Copying text | ✓ | – | – | plugin | ✓ | – |
| Reading QR codes | ✓ | – | – | – | – | – |
| Measuring in pixels | ✓ | – | – | – | – | – |

<sub>¹ With a setting, and without its own picker. ² Through GNOME's picker.<br>GNOME 46, Flameshot 15.0, ksnip 1.10, Gradia 1.14, Satty 0.23, from their documentation and source code in December 2026. Something wrong? Please open an issue.</sub>

