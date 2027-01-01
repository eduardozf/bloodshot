# Benchmarks

`bench/run.sh` times Bloodshot against other screenshot tools and prints a table. `bench/diff.py` compares two saved results.

```sh
blood build bloodshot.main --release -o build/bloodshot && frames/build.sh
OUT=/tmp/bench ROUNDS=12 LIMIT=1500 bench/run.sh
cp /tmp/bench/result.json bench/results/$(date +%F).json
bench/diff.py bench/results/OLD.json bench/results/NEW.json
```

It takes about fifteen minutes with every tool, and should run alone: it says so when other programs keep the computer busy. `ONLY=Bloodshot` leaves the others out, and `OWN_KEYS=` times Bloodshot from the Print key instead of from its command.

## What is measured

Everything happens in a GNOME session of its own, with one 1920×1080 screen that nobody sees, so your desktop is left alone. The key presses, pointer and screen are GNOME's real ones. It runs its own PipeWire too, and `e2e/video.sh` keeps that away from the real sound cards, whose volume it would otherwise set.

| Number | From | Until |
| --- | --- | --- |
| picker ms | the command starts (GNOME: the key goes down) | the first video frame that shows the finished picker |
| save ms | the same | a complete PNG of the whole screen is on disk |
| area ms | the mouse button is let go (GNOME: Enter is pressed) | a complete PNG of that area is on disk |
| idle MB, idle cpu% | five seconds after starting | memory only the tool uses, and its processor time over eight seconds |
| used MB | | the same memory after all rounds and eight quiet seconds |
| move cpu% | two seconds of moving the mouse over the open picker | all programs of the session together, in percent of one core at full speed |
| own cpu% | | the same, less what moving the mouse costs with nothing open |

Times are medians, and p95 is the slow end. The tools take turns within each round, in changing order, so anything else the computer does falls on all of them alike. The first round only warms up. A “finished” picker is one that already looks at least 95% like it does once it has stopped changing.

A processor that slows down to save power looks busier doing the same work, so “move cpu%” is corrected for the clock it ran at. The session's video, which costs processor time of its own, is off meanwhile.

The time to a video frame includes about 30 ms that no program can avoid here: that's how long GNOME takes to show a single changed window.

## Results so far

`results/` holds the raw numbers. `2026-12-25-all.json` is the comparison in the main README and `docs/comparison.md`, with the GNOME extension and gnome-screenshot. `2026-12-25-freeze.json` is an earlier one without gnome-screenshot. `2026-12-25.json` is from just before there was one. `STILL= bench/run.sh` still measures without it. Those of 2026-12-24 are from before Bloodshot took its pictures from GNOME's screen recording: `-by-key` is Bloodshot from the Print key, and `-before-tuning` is Bloodshot earlier that day. They count the processor differently, and have no times for areas.

## What to know before quoting the numbers

- They hold for these versions, on this computer, on GNOME with Wayland. Other desktops capture in other ways.
- Bloodshot takes pictures from the screen recording that GNOME offers, and makes the PNG itself. GNOME's own takes about 300 ms to make one of a whole screen, and so does everyone who asks GNOME for the picture.
- GNOME shows an orange recording sign in the top bar for that moment. With the extension, the still picture covers the bar and the sign. Without it, Bloodshot takes the bar from GNOME's own file instead, of which it only has to wait for the first rows. `e2e/gnome_quick.py` checks that the result is the same as GNOME's picture, pixel for pixel.
- GNOME's area time starts at Enter, because its picker wants a confirmation after the drag. The others start when the button is let go. The time a person takes to press Enter isn't counted.
- Bloodshot takes the area as soon as the mouse rests, with the button still down, and again whenever something in it changes. Letting go only writes the file. The benchmark rests for 0.3 s; from 50 ms or so on it makes no difference. Without any rest it takes 25 to 65 ms, and without the extension an area that includes the top bar takes about 110 ms.
- The window underneath gets the keyboard back when the picker closes, and may look different then, such as a title turning from grey to black. Bloodshot watches for that for another 80 ms and replaces the file if so. The time in the table is until the first complete file.
- Bloodshot's picker opens over the screen itself, which the extension holds still, and takes the picture when you let go. Flameshot and ksnip take it first and then show it. That is most of the difference in picker time.
- ksnip can't save on GNOME here, neither the whole screen by command nor an area: GNOME refuses the way it asks (“Screenshot is not allowed”).
- Bloodshot keeps a clear window ready just off the screen. The X server holds it, not Bloodshot, so it isn't in “idle MB”: 8 MB for each Full HD screen.

## The rivals

They are their projects' own AppImages, unpacked with `--appimage-extract` into `~/.cache/bloodshot-bench` (or `TOOLS`):

- `Flameshot-15.0.0.x86_64/squashfs-root`
- `ksnip-1.10.1-x86_64/squashfs-root`
- `gnome-screenshot`, GNOME's older tool. It's Ubuntu's package 41.0-2build2, unpacked with `dpkg -x` and then `glib-compile-schemas gnome-screenshot/usr/share/glib-2.0/schemas`. Its picker shows nothing until an area is dragged, so there's no picker time; the area is dragged 1.5 s after starting it. It ends after every picture, so it has no memory while waiting.

The rest is `python3-numpy`, `gstreamer1.0-pipewire` and what `e2e/gnome.sh` needs.

## Who isn't in the table

- **Shottr** only runs on macOS.
- **Spectacle** takes its pictures from KDE's own window manager on Wayland, which GNOME doesn't have.
- **Satty** draws on pictures that another program, usually grim, has taken. grim doesn't work on GNOME.
- **Gradia** and **Shutter** ask the desktop's portal for the picture on Wayland. That's GNOME taking it, and handing it over afterwards. They haven't been timed.

## Drawing a chart

`bench/chart.py bench/results/DATE.json > build/benchmark.svg`

## The drawing code alone

`blood bench shot --samples 10` times the parts that need no screen, such as saving a PNG or showing a picture in the editor. `--save NAME` and `--compare NAME` keep and compare those.

## Leaks

`e2e/gnome_memory.py` makes sixty captures, pickers, editors and copies, and fails if memory, open files or the X server keep growing. Run on a build made with `--asan`, it also fails for anything never given back:

```sh
mkdir -p build/asan
blood build frames.main --asan -o build/asan/bloodshot-frame   # after frames/build.sh
blood build bloodshot.main --asan -o build/asan/bloodshot
STEPS=$PWD/e2e/gnome_memory.py BIN=$PWD/build/asan/bloodshot LIMIT=160 e2e/gnome.sh
```
