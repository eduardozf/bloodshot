# Changelog

Versions follow [Semantic Versioning](https://semver.org). Before 1.0, settings and commands may still change between minor versions.

## 0.5.0 – 2027-01-01

- **If you're on 0.3.0 or earlier, follow the [manual installation instructions](https://github.com/eduardozf/bloodshot#install) for this upgrade.** From 0.3.2, you can update from within Bloodshot.
- **Scrolling captures now work on Wayland.** Drag over the part of the page that scrolls, then scroll it yourself. Bloodshot joins the pictures as you go. Press **Done** or use the scrolling capture shortcut again to finish.
- **The GNOME Shell extension is now opt-in.** New installations leave it off. Updates keep your existing choice. To capture GNOME's open menus without the extension, choose **Capture in 3 seconds** and then open the menu.
- To use Print while a GNOME menu is open, run `./install.sh --extension` or, with a package, `bloodshot-setup --extension`. Log out and back in once. Use `--remove-extension` to remove the extension or disable it for a packaged installation.
- On GNOME with several monitors, **Capture screen** now follows the pointer even while you hold a mouse button. This requires the updated extension. Log out and back in once after updating it.
- Bloodshot no longer asks you to log out for an extension you've switched off. `install.sh` now reports unknown options instead of going ahead with installation.
- Uploads now give you a minute to unlock KeePassXC. If you let KeePassXC remember access to the key, it asks only once per Bloodshot session. Replacing the key removes the previous one, and Bloodshot reports when it can't clear a key because the database stayed locked.
- A damaged TrueType font with nested or self-referencing glyphs can no longer hang the text tool.
- **Open** and **Save As** preserve spaces at the end of a filename so they no longer target a different file.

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
