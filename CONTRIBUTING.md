# Working on Bloodshot

Bug reports, ideas and pull requests are welcome. For anything bigger than a fix, open an issue first, so that nobody works for nothing. Everyone is expected to follow the [code of conduct](CODE_OF_CONDUCT.md).

## Where things are

| Folder | Holds |
| --- | --- |
| `shot` | Everything that needs no screen: the document, drawing, measuring, stitching, the capture sound |
| `app` | The Linux program. It calls X11 and D-Bus directly from Blood |
| `frames` | `bloodshot-frame`, which takes pictures through PipeWire on GNOME |
| `gnome` | The GNOME Shell extension that freezes the screen, hears shortcuts over open menus and tells which monitor the pointer is on |
| `e2e` | Tests that drive the real program on hidden displays |
| `bench` | The comparison with other tools |

## Building and testing

You need [Blood 0.0.30](https://github.com/anomalyco/blood/releases) and the packages named in [Installing Bloodshot](docs/install.md#from-source). The frame helper and its tests also need the PipeWire runtime library (`libpipewire-0.3-0t64` on Ubuntu 24.04).

```sh
blood test --all-reaching                          # unit and property tests
blood build bloodshot.main --release -o build/bloodshot
sh frames/build.sh                                 # build/bloodshot-frame, next to it
e2e/run.sh                                         # the real program on hidden X11 and Sway displays
STILL=1 STEPS=$PWD/e2e/gnome_still.py BIN=$PWD/build/bloodshot sh e2e/gnome.sh   # and in a hidden GNOME
```

`STILL=1` runs the hidden GNOME with the extension, and leaving it out runs it without. Both must work. Neither these nor `e2e/run.sh` touch your own desktop. What `e2e/run.sh` needs installed is in its first lines.

CI runs the unit tests, `e2e/run.sh` and most of the GNOME checks on every pull request: those that the `gnome` job in `.github/workflows/ci.yml` names. There are a few more, `e2e/gnome_*.py`, so run the ones that cover what you change. `e2e/gnome_container.sh` runs them in Docker, for example `e2e/gnome_container.sh ubuntu:24.04 text ruler`. If PipeWire hands over no pictures there, they stop right away, since Bloodshot would quietly take them another way.

`e2e/wallets.sh ubuntu:26.04` keeps the upload key in the real KWallet and the real KeePassXC, in Docker, and types their passwords. Run it when you change `app/keyring.blood`. `e2e/run.sh keyring` does the same with GNOME Keyring, and with stand-ins for what's hard to make a real one do.

`e2e/run.sh update` installs a made-up newer version, in a home folder of its own. It needs the download, too.

Run `e2e/run.sh export` to check OCR and Save As in the editor. For the download, build with `.github/package.sh` first. Then `e2e/install.sh` checks installation and removal with a private settings store and `e2e/ubuntu.sh` runs both packaged programs in an Ubuntu 22.04 Docker container. `e2e/packages.sh` installs, sets up and removes the `.deb` on Ubuntu and the Arch package, in Docker too. What goes where in a package is in `packaging/tree.sh`.

To check for unused code, duplication, dependency cycles and complex functions, install [Bandage 0.2.1](https://github.com/anveld-dev/bandage/releases/tag/v0.2.1) on your `PATH` and run both checks from the workspace root.

```sh
bandage --fail-on warn
bandage complexity --fail-on warn
```

## How a capture works on Wayland

Bloodshot's windows run through XWayland. The optional GNOME extension handles shortcuts over GNOME's own open menus and helps identify the monitor under the pointer.

- **GNOME:** the extension shows a still picture of the screen, the picker opens over it, and `bloodshot-frame` takes the area through PipeWire. GNOME shows its recording sign for that moment, but it's never in the picture. Without the extension, the picker lies over a picture the helper took of the whole desktop, with the real top bar put back in afterwards. Without the helper, or if anything goes wrong with it, pictures come from the desktop portal.
  X isn't told where the pointer moves while GNOME's overview is open or a program's window has a mouse button held, so the extension says which monitor to capture. Without it, that can be the wrong one, and `e2e/gnome_steps.py` leaves the overview first.
- **Sway, Hyprland and similar:** `grim` takes the picture first and the picker shows it.
- **Elsewhere:** the desktop portal.

A scrolling capture only watches there, since nothing but the desktop can turn the wheel. The person scrolls, and `app/watch.blood` hands each new picture of the area to the stitcher in `shot/stitch.blood`, which finds out how far the page went, or came back. The pictures come from `bloodshot-frame` on GNOME, which shows its recording sign for that long, from `grim` where there is one, and from the desktop portal elsewhere. The portal takes the whole screen each time, so there one has to scroll slowly.

Wayland hides other programs' windows, so only X11 windows can be picked, and keeps shortcuts to itself, so they're set in the desktop's settings.

## What's next

[The roadmap](https://github.com/eduardozf/bloodshot/issues?q=is%3Aissue+is%3Aopen+label%3Aroadmap) is in the issues: what's planned or wanted, what's known about it, and where to begin. The [good first issues](https://github.com/eduardozf/bloodshot/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22) don't need you to know the whole program. Say in the issue that you're on it, so nobody does the same work twice.

## Good to know

- Text is set in Inter Medium (`assets/fonts`, SIL Open Font License, hints and layout tables taken out), which `install.sh` puts in `~/.local/share/bloodshot`. `BLOODSHOT_FONT=/path/to.ttf` tries another. It has to be TrueType; OpenType fonts with CFF outlines aren't read.
- The extension only loads on versions of GNOME it was tried on, 46 to 51. For a new one, add it to `gnome/metadata.json` and run `e2e/gnome_container.sh fedora:46 still steps` with an image that has it. Keep it there if both pass.

## Moving to a new Blood

Bloodshot builds with exactly one version of Blood. Unpack the new one in a folder of its own, put that first on your `PATH`, set `BLOOD_TOOLCHAIN=local`, and read its `UPGRADE.md`. Then change the version in `workspace.blood`, run `blood pkg update` for `package.lock`, and put the version and the hash of the archive in `.github/setup.sh`. The version is also in `docs/install.md`, here, in `install.sh` and, with a link to the source, in `SECURITY.md`.

`.github/setup.sh` falls back to a copy of the archive in our own releases, tagged `blood-VERSION` and checked against the same hash. Blood's licence and third-party notices allow the copy, and they're inside the archive. Publish it unchanged and as a prerelease: `releases/latest`, where Bloodshot looks for updates, has to stay on Bloodshot itself. The packages in `package.lock` come from Blood's Git repository, which the copy doesn't replace.

## Making a release

Change `VERSION` in `app/main.blood` and describe it in `CHANGELOG.md`. After merging, a repository admin pushes a tag such as `v0.3.2` at the current tip of `main`. Use three decimal numbers of up to six digits each without leading zeroes. The protected `publish.yml` workflow checks the tag, runs CI and builds with read-only access. A separate job in the `release` environment verifies GitHub provenance and signs each file with the preinstalled OpenSSL on the hosted runner. The job checks the public key against the pin in `app/verify.blood` and verifies all signatures before publishing. Keep the protected main branch, admin-only `v*` and `main` tags, tag-only `release` environment and immutable releases enabled.

The Ed25519 private key is the `BLOODSHOT_UPDATE_KEY` environment secret (PEM). Keep it out of builds, tests, repository secrets and release assets. Treat any workflow that can run on a protected release tag with that environment as trusted. To rotate the key, ship a transition version signed by the current key that also trusts the next one, then switch signers. If the key is lost or compromised, stop publishing and distribute a fresh trusted installation through the manual instructions.

Keep the release filenames and their `.sig` and `.sha256` files stable. The signature covers the three newline-terminated lines in `app/verify.blood`. The checksum files and Sigstore bundle are for independent verification. Keep `install.sh` compatible with both no arguments and `--update VERSION`: a Bloodshot that updates itself runs the new version's `install.sh` that way, and tells people to log out if it prints a line that begins with `Log out and in once`.

After publication, update the tag and hash of the `.deb` in the README, and the tag and hash of all three downloads in `docs/install.md`, through a pull request. Take the hashes from the protected publishing job’s summary.

Distribute the signed `PKGBUILD` through the GitHub release. The [`bloodshot-bin` repository on the AUR](https://aur.archlinux.org/packages/bloodshot-bin) belongs to a different project.
