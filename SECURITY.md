# Security

Please report a vulnerability privately, through [Report a vulnerability](https://github.com/eduardozf/bloodshot/security/advisories/new), and not in a public issue. Say which version you use, what an attacker could do, and how to reproduce it.

Fixes go into the latest release only.

## What Bloodshot touches

- **Your screen**, when you ask for a capture. On GNOME it also keeps a screen recording ready through PipeWire; GNOME shows its recording sign while a picture is taken.
- **Files:** captures in the folder you chose, and settings in `~/.config/bloodshot`, readable only by you. If you set up uploads, the secret key of your bucket goes to your desktop's keyring. If there is no keyring, or it can't be used or stays locked, the key is in the settings too, as plain text.
- **The network:** only for uploads you set up yourself, and for new versions. Shortly after it starts and then once a day, or every 15 minutes until that works, an installed Bloodshot asks GitHub which version is the newest, without sending anything about you or your computer beyond what any request shows, such as your address. **Tell me about new versions** in the settings turns that off. There is no telemetry.
- **Its own program,** when you click **Download and install**. The release comes from this repository over HTTPS, and has to match the checksum published next to it. For the `.deb`, root downloads and checks it by itself, and takes only the version number from the program you see. That catches a damaged download, but not a release someone tampered with on GitHub. To check who built it, choose **Download** and run `gh attestation verify FILE --repo eduardozf/bloodshot`.
- **`bloodshot://` links** can be opened by other programs, web pages included. They can start the commands in `bloodshot --help`, such as opening the picker. One that does more than that is a vulnerability.
