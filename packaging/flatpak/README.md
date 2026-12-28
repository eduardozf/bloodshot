# Bloodshot as a Flatpak

It isn't on Flathub. You can build it from a working copy, and CI does that for every pull request.

```sh
packaging/flatpak/build.sh                              # build/bloodshot.flatpak
flatpak install --user build/bloodshot.flatpak
flatpak run io.github.eduardozf.bloodshot
e2e/flatpak.sh ubuntu:24.04                             # try it in a hidden GNOME, in Docker
```

`build.sh` needs `flatpak`, `flatpak-builder`, `elfutils` and an SVG loader (`librsvg2-common` on Ubuntu). It installs the runtime and SDK from Flathub for your user. It fetches all sources first, and builds without the network after that.

## What's different in it

If you can, install Bloodshot [the usual way](../../README.md#install). In a Flatpak it can do less:

- **Captures on Wayland come from the desktop's portal.** `bloodshot-frame` asks Mutter for the screen directly, and a sandbox can't, so it isn't in the package. The portal is slower, and GNOME asks once whether Bloodshot may take screenshots. If you say no, only the desktop's settings for apps can change that.
- **No GNOME extension.** An app in a sandbox can't install one, so the screen doesn't hold still while you pick, and open menus can't be captured.
- **The Print key is yours to set.** In GNOME's keyboard settings, turn off or move its own shortcut for Print, and add one that runs `flatpak run io.github.eduardozf.bloodshot area`.
- **The upload key is in the settings file**, not in the keyring.
- **Silent and without printing.** Files can't be dragged in from a file manager either, unless Bloodshot may read their folder.
- **Flatpak brings new versions.** Bloodshot doesn't ask GitHub for them.
- **It's separate from an installed copy.** Both can run at once, each with its own settings, and commands go to the copy they were given to. Only one of them can have a key at a time.

Tesseract, ZBar and what they need are built in, along with Tesseract's data for English, German, French, Italian, Portuguese, Spanish, Russian, Japanese, Korean and simplified Chinese. `curl` and `zenity` are part of the runtime.

## What it may do, and why

| Permission | Why |
| --- | --- |
| `--socket=x11` | Its windows are X11 windows, through XWayland on Wayland. On X11, captures and shortcuts come through it too. |
| `--share=ipc` | Bloodshot itself doesn't need it. Flathub's linter demands it wherever `x11` is, and grants no exceptions. |
| `--share=network` | Uploads to your own bucket. Nothing else uses it. |
| `--filesystem=xdg-pictures:create` | Captures are saved to `Bloodshot` in your pictures folder. GNOME's portal also writes a picture of the whole screen into that folder for every capture, and leaves it to the app to delete. Without this permission Bloodshot could read that file but not delete it, so they would pile up. It does let Bloodshot read your other pictures. Files anywhere else go through the desktop's file dialog, which lets in just the one you pick. |

It doesn't ask for these, though something would work better with them:

| Left out | What it would give away |
| --- | --- |
| `--socket=wayland` | Nothing here uses it. |
| `--socket=pulseaudio` | The microphone, for the sake of a click. |
| `--talk-name=org.freedesktop.secrets` | Every password in the keyring, to keep one key. |
| `--talk-name=org.gnome.Shell` and `org.gnome.Mutter.*` | The screen without asking, and control over the desktop. |
| `--filesystem=home` | Every file, so that another folder can be chosen for captures. |

To save somewhere else, let it in yourself, then choose the folder in the settings:

```sh
flatpak override --user --filesystem=~/Screenshots io.github.eduardozf.bloodshot
```

## Changing it

- The manifest pins Blood three times: the compiler's archive, its checksum, and the tag and commit of the repository its packages come from. They change together with `.github/setup.sh`.
- Every release needs a `<release>` in the metainfo. `build.sh` stops if the version in `app/main.blood` has none.

## Before it can go to Flathub

Only a maintainer can do this, in person. The rules are in [Flathub's requirements](https://docs.flathub.org/docs/for-app-authors/requirements), read on 28 December 2026.

1. **Write the manifest by hand.** Flathub accepts no manifest that AI wrote or helped with, and saying so doesn't exempt it. The one in this folder was written by an AI agent, so it must not be submitted, whole or in part. Nor may AI open the submission, or write its text or the replies to reviewers.
2. **Say what else AI helped with.** Code, documentation and packaging have to be disclosed. Much of this repository's history names a co-author.
3. **Ask about Blood.** Everything has to be built from source, and the compiler is a finished download here. There are exceptions, but a little-known toolchain may not get one. Blood would then have to be built from its source first, or come to Flathub as an SDK extension.
4. **Expect to be told to wait.** Flathub generally turns down apps that have only existed for a very short time, and Bloodshot's first release was on 25 December 2026.
5. **Point it at a release.** Its source has to be a tag or an archive with a checksum, not the working copy. That release has to have the metainfo in it.
6. **Build for x86_64 only**, with a `flathub.json` beside the manifest that holds `{"only-arches": ["x86_64"]}`.
7. Run Flathub's linter over the manifest and the built repository, open the submission against its `new-pr` branch, and afterwards verify the app through the GitHub account its name comes from.

## What could come next

- **Pictures without a file**, through the screen cast portal and PipeWire. Bloodshot would only need its own folder then, not all of your pictures.
- **A key through the global shortcuts portal.** GNOME 46 doesn't have it. On GNOME 50 another key works, but Print doesn't: GNOME says it's added, and still opens its own tool. Taking the key away from that tool afterwards didn't help. So the portal could offer a different key, and Print would still be yours to set.
- **The upload key** through the Secret portal, which gives each app a secret of its own and nothing else.
- **Starting at login** through the Background portal, and **printing** through the one for that.
