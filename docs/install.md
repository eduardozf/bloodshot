# Installing Bloodshot

Needs a 64-bit Intel or AMD computer. Every download below is checked against a checksum written on this page, so nothing is installed if the file isn't the published one. Run the commands in an empty folder.

- [Ubuntu and Debian](#ubuntu-and-debian)
- [Arch](#arch)
- [Without sudo](#without-sudo)
- [From source](#from-source)
- [Updates](#updates)
- [Upgrading from 0.3.0 or earlier](#upgrading-from-030-or-earlier)

## Ubuntu and Debian

For Ubuntu 22.04, Debian 12 or newer.

```sh
curl -fLO https://github.com/eduardozf/bloodshot/releases/download/v0.5.0/bloodshot_amd64.deb &&
echo "5decec0cc44c6d2a64136eecfcc3519fb0ccac983b3c9a39c35d595f3bf99571  bloodshot_amd64.deb" | sha256sum -c &&
sudo apt install ./bloodshot_amd64.deb &&
bloodshot-setup --autostart
```

`bloodshot-setup` gives Bloodshot GNOME's Print key. Each user of the computer runs it once. Leave out `--autostart` if it shouldn't start at login.

To remove it, each user runs `bloodshot-setup --remove`, and then `sudo apt remove bloodshot`.

## Arch

```sh
curl -fLO https://github.com/eduardozf/bloodshot/releases/download/v0.5.0/PKGBUILD &&
echo "3000bffd0f6c5426ab77a7636eaaba98e0c2431915f6f0625839b8cd85212f3a  PKGBUILD" | sha256sum -c &&
makepkg -si &&
bloodshot-setup --autostart
```

The [AUR package called `bloodshot-bin`](https://aur.archlinux.org/packages/bloodshot-bin) belongs to a different project. Check the source before accepting updates from an AUR helper.

## Without sudo

This goes into `~/.local`, for you only.

```sh
curl -fLO https://github.com/eduardozf/bloodshot/releases/download/v0.5.0/bloodshot-linux-x86_64.tar.gz &&
echo "44c239da51959ada08f93b610aa479f773378b224c61af832d2e0e6164c05669  bloodshot-linux-x86_64.tar.gz" | sha256sum -c &&
tar xzf bloodshot-linux-x86_64.tar.gz &&
cd bloodshot-linux-x86_64 &&
./install.sh --autostart &&
./shortcuts.sh
```

`./shortcuts.sh` is for GNOME. It makes Print capture an area and Shift+Print the screen.

For copying text, QR codes, uploads and file dialogs, also install `tesseract-ocr zbar-tools curl zenity`.

`./install.sh --remove` removes the app and restores the GNOME shortcuts saved by `./shortcuts.sh`. Your pictures and settings stay. Version 0.1.0 didn't keep a backup, so its shortcuts can only be reset to GNOME's defaults.

Use either this or a package, not both. To switch to a package, run `./install.sh --remove` first.

## From source

With [Blood 0.0.26](https://github.com/anomalyco/blood/releases) on your `PATH`:

```sh
sudo apt install clang lld libx11-dev libxrandr-dev libxtst-dev libdbus-1-dev
git clone https://github.com/eduardozf/bloodshot
cd bloodshot
./install.sh --autostart
```

## Updates

Bloodshot asks GitHub for new versions shortly after it starts and then once a day. You can turn that off in the settings.

- **Download** saves a verified file and stops reminders for that version. **Check now** brings it back.
- **Download and install** also replaces the installed copy.

Both use `curl`. Bloodshot checks the signature itself before saving or installing anything.

## Upgrading from 0.3.0 or earlier

Install the new version by hand once, with the steps above. The updater in 0.3.0 only checks a checksum from the same release. From 0.3.2, Bloodshot verifies updates with its built-in public key.
