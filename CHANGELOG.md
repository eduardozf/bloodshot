# Changelog

Versions follow [Semantic Versioning](https://semver.org). Before 1.0, settings and commands may still change between minor versions.

## Unreleased

- On GNOME, installing Bloodshot no longer adds its GNOME Shell extension. You can still capture GNOME's open menus with **Capture in 3 seconds**. To use Print on those menus, run `./install.sh --extension`, or `bloodshot-setup --extension` with a package, and log out and in once.
- If you have the extension, it stays as it is, on or off, and updates keep it up to date. `--remove-extension` takes out only the extension.
- `install.sh` says so when it doesn't know an option, instead of installing.
- Bloodshot's menu no longer asks you to log out for an extension you've switched off.
- Scrolling captures work on Wayland too. Drag over the part that scrolls, then scroll through the page yourself while Bloodshot joins the pictures. Press **Done**, or the shortcut for a scrolling capture again, when you have all of it.
- A damaged TrueType font with nested or self-referencing glyphs can no longer hang the text tool.
- On GNOME with several screens, capturing the screen while a mouse button is held takes the one the pointer has moved to, not the one it came from. This needs Bloodshot's GNOME extension. After updating, log out and in once.
- Uploads with the secret key in KeePassXC work when the database is locked: you have a minute to type its password, instead of five seconds. If you let KeePassXC remember that Bloodshot may read the key, it no longer asks at every upload, only once until you quit Bloodshot. A new key replaces the earlier one there. If you clear the key but don't unlock the database, Bloodshot no longer takes it for gone.
- Open and Save As preserve spaces at the end of a filename, so they no longer target a different file.

## 0.4.0 – 2026-12-27

- **If you're on 0.3.0 or earlier, follow the [manual installation instructions](https://github.com/eduardozf/bloodshot#install) for this upgrade.** From 0.3.2, you can update from within Bloodshot.
- Accents typed with a dead key go to their letter: ´ and e make é. The Compose key and input methods such as IBus work too, in the editor and in the settings.
- The text tool has lists for the font and the size of a text, and the next text begins with what you chose last. Under **Text** in the settings you can choose a font and size that every capture begins with instead.
- While you type a text, the arrow keys, Home and End move through it. Select with Shift or by dragging, or double-click a word. Ctrl+A, Ctrl+C, Ctrl+X and Ctrl+V work on the selected text. To move the text itself, press Esc first.

## 0.3.2 – 2026-12-26

- **If you're on 0.3.0, follow the [manual installation instructions](https://github.com/eduardozf/bloodshot#install) for this upgrade.** Starting with 0.3.2, Bloodshot verifies each update's signature itself, with no extra software to install.
- Home installations reject stale updates, check that the new program runs successfully and restore previous files if replacement fails. Downloading keeps existing files with the same name.

## 0.3.0 – 2026-12-26

- Bloodshot tells you when a new version is out, and can download and install it, only download it, or ignore it. An installation in `~/.local` is replaced in place, and the `.deb` asks for your password. On Arch it only downloads the new `PKGBUILD`.
- For that, an installed Bloodshot now asks GitHub for the newest version shortly after it starts, and then once a day. **Tell me about new versions** in the settings turns it off, and **Check now** asks right away.

## 0.2.1 – 2026-12-26

- Ctrl+C always copies the picture, even with an annotation selected. To copy just that annotation and paste it in the editor, press Ctrl+Shift+C.
- With the text tool, dragging while you're still typing a text places the next one right away. A plain click still only finishes the one you're typing.

## 0.2.0 – 2026-12-26

- `bloodshot --diagnose` describes your computer for a bug report: versions, desktop, screens, and which parts and helpers were found. It names no files, windows or settings.
- Open menus and panels can be captured on GNOME 47 to 51 too, not just 46. Run `install.sh` again, then log out and in once.
- Capturing the active window no longer fails on GNOME 47 and newer when that's a Wayland window. It lets you pick, as on GNOME 46.
- The secret key for uploads is kept in your desktop's keyring instead of the settings file. One that's in the file already moves at your next upload. If there is no keyring, or you turn down its password prompt, the key stays in the settings file. If you go back to an older version, type the key again.
- Packages: `bloodshot_amd64.deb` for Debian 12, Ubuntu 22.04 and newer, and a `PKGBUILD` for Arch. After installing one, `bloodshot-setup` puts Bloodshot on GNOME's Print key.
- **Check for updates** in the settings asks GitHub whether there's a newer version. Bloodshot still never does that by itself.
- Setting up the GNOME shortcuts leaves Print or Shift+Print alone when another shortcut of yours is on it.
- `install.sh --remove` keeps Bloodshot if it can't give your GNOME shortcuts back. Where `gsettings` is missing altogether, `--remove --force` removes it anyway.

## 0.1.1 – 2026-12-25

- With a blur or eraser mark selected, Ctrl+C copies the edited picture to the clipboard.
- Save As asks before replacing an existing file, even when it adds `.png` to the name. It rejects unsupported extensions.
- Overlapping uploads now keep separate temporary files. If one fails, the others can still finish.
- Copying text or QR codes in the editor now reads the same picture as Ctrl+Shift+C, including the crop and annotations.
- Save As keeps the picture you started saving even if you open another one before choosing a file.
- Both programs in the Linux download now start on Ubuntu 22.04.
- Removing Bloodshot restores your previous GNOME screenshot shortcuts and leaves later changes alone.

## 0.1.0 – 2026-12-25

The first public version.

- Captures an area, a window, the whole screen, the last area again, or after a countdown. Scrolling captures on X11.
- On GNOME 46, an extension holds the screen still, so that open menus and panels can be captured.
- An editor with arrows, text, shapes, pen, highlighter, numbered steps, blur, spotlight, eraser, magnifier, crop and backdrops. Everything drawn can be moved and resized later.
- Measures gaps and elements in pixels, and picks colours with their contrast.
- Copies the text and QR codes in a picture, with Tesseract and ZBar.
- Uploads to your own S3-compatible bucket.
- Can be driven by commands and `bloodshot://` links.
