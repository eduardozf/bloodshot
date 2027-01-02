# Security

Please report a vulnerability privately, through [Report a vulnerability](https://github.com/eduardozf/bloodshot/security/advisories/new), and not in a public issue. Say which version you use, what an attacker could do, and how to reproduce it.

Fixes go into the latest release only.

## What Bloodshot touches

- **Your screen**, when you ask for a capture. On GNOME it also keeps a screen recording ready through PipeWire; GNOME shows its recording sign while a picture is taken, and for as long as you scroll in a scrolling capture.
- **Files:** captures in the folder you chose, and settings in `~/.config/bloodshot`, readable only by you. If you set up uploads, the secret key of your bucket goes to your desktop's keyring. If there is no keyring, or it can't be used or stays locked, the key is in the settings too, as plain text. KeePassXC moves a key you replace or clear to its recycle bin, so empty that too if the key has to be gone.
- **The network:** only for uploads you set up yourself, and for new versions. Shortly after it starts and then once a day, or every 15 minutes until that works, an installed Bloodshot asks GitHub which version is the newest, without sending anything about you or your computer beyond what any request shows, such as your address. **Tell me about new versions** in the settings turns that off. There is no telemetry.
- **Its own program**, when you click **Download and install**. Both download buttons verify an Ed25519 signature with a public key built into the installed program. The signature covers the requested version, package filename, byte count and SHA-256 digest. A missing or invalid signature stops the update before the file is saved, unpacked or run. For the `.deb`, the privileged helper accepts only a version, downloads its own copy and runs the system’s installed verifier before reading package metadata. Verification works locally without a GitHub login.
- **`bloodshot://` links** can be opened by other programs, web pages included. They can start the commands in `bloodshot --help`, such as opening the picker. One that does more than that is a vulnerability.

Version 0.3.0 only checked the published checksum. For the first upgrade from that version, follow the [manual verification instructions](docs/install.md#upgrading-from-030-or-earlier). The checks in the new updater protect subsequent upgrades. They rely on the integrity of the first installation, the local system, the protected source, the release workflow and its signing key. A release asset writer alone cannot produce a valid signature.

The release job checks GitHub provenance before signing. Clients trust the pinned release key directly. The [Ed25519 implementation in Blood 0.0.30](https://github.com/anomalyco/blood/blob/c28f09053cb2fdabfd3bd6ee6aa8222ad3614309/std/crypto/ed25519.blood) is marked pre-alpha and unaudited by its authors. The tests include an independently generated signature and check that changes to the signed data are rejected.
