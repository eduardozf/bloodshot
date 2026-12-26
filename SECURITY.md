# Security

Please report a vulnerability privately, through [Report a vulnerability](https://github.com/eduardozf/bloodshot/security/advisories/new), and not in a public issue. Say which version you use, what an attacker could do, and how to reproduce it.

Fixes go into the latest release only.

## What Bloodshot touches

- **Your screen**, when you ask for a capture. On GNOME it also keeps a screen recording ready through PipeWire; GNOME shows its recording sign while a picture is taken.
- **Files:** captures in the folder you chose, and settings in `~/.config/bloodshot`, readable only by you. If you set up uploads, the secret key of your bucket goes to your desktop's keyring. If there is no keyring, or it can't be used or stays locked, the key is in the settings too, as plain text.
- **The network:** only for uploads you set up yourself, and to ask GitHub for the newest version when you click **Check for updates** in the settings. It never does that by itself, and there is no telemetry.
- **`bloodshot://` links** can be opened by other programs, web pages included. They can start the commands in `bloodshot --help`, such as opening the picker. One that does more than that is a vulnerability.
