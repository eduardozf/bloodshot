# Security review — Bloodshot 0.3.0 updater

- **Date** 2026-12-26
- **Scope** [PR #27](https://github.com/eduardozf/bloodshot/pull/27), `4c6de23..2ca4602`, the release workflow, repository controls and [published v0.3.0 files](https://github.com/eduardozf/bloodshot/releases/tag/v0.3.0)
- **Reviewer** Codex, manual review and local testing
- **Standards** [OWASP Top 10:2025](https://top10.owasp.org/2025/) and [MITRE CWE](https://cwe.mitre.org/top25/), including weaknesses outside the Top 25

## Remediation status

The findings and line numbers below describe the original v0.3.0 release. [Version 0.3.2](https://github.com/eduardozf/bloodshot/releases/tag/v0.3.2) addresses all five findings. The [manual upgrade procedure](README.md#install) covers the transition from v0.3.0.

| Finding | Change | Verification |
| --- | --- | --- |
| SR-001 | Both download paths verify detached Ed25519 signatures with the installed public key. The publishing job checks the GitHub attestation before signing. | The compiled verifier accepted independently signed fixtures for all three formats and rejected changes. Desktop tests also passed using a temporary test key. |
| SR-002 | Admin-only release tags, immutable future releases and a tag-only release environment are live. The new workflow checks main and separates building from signing. | Checked the repository settings, linted the workflows and exercised the tag gate locally. The [0.3.2 release workflow](https://github.com/eduardozf/bloodshot/actions/runs/52039455466) verified all three signatures before publication. |
| SR-003 | Manual and automatic home installs share a lock and compare the version on disk. | A pending 99.0.0 update left a concurrent 100.0.0 install intact. |
| SR-004 | Stage files beside their destinations, rename the executable last and restore previous files on failure. | Both a staging failure and a failed final rename preserved the previous installation. A sudden power loss can still interrupt a sequence of filesystem changes. |
| SR-005 | Check the exit status and exact output separately. | A fixture printing the correct version and exiting 1 was rejected. |

The follow-up passed 52 Blood tests, 10 installer checks, 21 desktop update checks and the Ubuntu 22.04 package suite. The repository's end-to-end tests use a stand-in for approving simulated releases. I also reran the desktop tests with real signatures and a temporary key, then completed a real APT upgrade in an isolated Ubuntu 22.04 filesystem without GitHub CLI or OpenSSL installed. The helper rejected a different signing key, a different version and a modified package with a matching replacement checksum. The [0.3.1 workflow](https://github.com/eduardozf/bloodshot/actions/runs/52037961983) stopped before publishing because the caller did not pass the signing secret. The tag remains in place. No 0.3.1 release was published.

All three published 0.3.2 artifacts matched the build output and passed independent provenance and signature checks. The released executable verified all three and rejected each under a different version number. After a manual upgrade from 0.3.0 in a temporary home directory, the updater downloaded and verified all three files without GitHub CLI or OpenSSL on its search path. It rejected a modified Arch recipe with a matching replacement checksum.

The workflow scanner flags the first-party `publish.yml@main` reference as mutable. The publishing job checks that protected branch's exact workflow identity before signing. Clients trust the built-in public key. Blood marks its standard-library verifier as pre-alpha and unaudited. The tag rules also protect a tag named `main` from shadowing that branch. Third-party actions use commit hashes. Keep branch and tag protection in place.

## Executive summary

I found no way for an ordinary website, a fork contributor or a network observer without control of trusted HTTPS traffic to trigger an unattended install. The main risk is a compromised release credential. Someone who can publish release files and matching checksums can supply code that runs when a user chooses **Download and install**, with root privileges on Debian after authorization. All three v0.3.0 artifacts passed independent verification against the expected workflow, tag and commit during this review.

| Severity | Count |
| --- | ---: |
| Critical | 0 |
| High | 2 |
| Medium | 1 |
| Low | 2 |
| Info | 0 |

**Before the next release**, protect how releases are authorized (SR-002) and require proof of origin in both installers (SR-001). Existing v0.3.0 clients will still use their current checks to fetch the first fixed version. Publish verification instructions for that upgrade and encourage manual verification before installation.

## Findings

### SR-001 — A release writer controls both the executable and its checksum

- **Severity** High · **Confidence** Confirmed
- **Category** OWASP A08, software or data integrity failures · [CWE-494](https://cwe.mitre.org/data/definitions/494.html)
- **Location** `app/update.blood:69–94`, `packaging/install-update.sh:7–18`, `.github/workflows/release.yml:36–47`, `SECURITY.md:12`

**What can go wrong**

The two installers fetch the artifact and its SHA-256 file from the same GitHub release. The repository's immutable releases setting was off, and GitHub reported `immutable: false` for v0.3.0. A credential with sufficient release write access could replace both files on a version offered to users or publish a new pair. The digest would match. The home path runs the downloaded binary for its version, so execution begins before the restart prompt. The Debian helper downloads independently into a root-owned directory, which protects it from a local file swap. A substituted package can still declare the expected name and version and run maintainer scripts during installation.

**Evidence**

```sh
get "$file"; get "$file.sha256"
want=$(cut -d' ' -f1 "$file.sha256"); got=$(sha256sum "$file"); [ "$want" = "${got%% *}" ] || fail "the download is damaged"
```

The workflow already attests all three artifacts. Neither installer checks those attestations. The security policy acknowledges the limitation.

**Remediation**

Require a valid attestation for the exact repository, release workflow, expected tag and artifact digest before extraction, execution or package parsing. Alternatively, verify a signed manifest binding version, platform, filename, size and digest with a public key shipped in the installed app and a separately protected signing key. The privileged helper must verify its own bytes using a root-owned verifier and trust policy. Fail closed if verification is unavailable. Offer manual download with a clear verification status. Test missing attestations, wrong tags or workflows, and changed files with matching replacement checksums. Enable immutable releases for future publications as an additional safeguard.

I used the following verification policy for the published Debian package. I repeated it for the tarball and Arch recipe. For a future release, obtain the expected commit independently from the approved release process.

```sh
gh attestation verify bloodshot_amd64.deb --repo eduardozf/bloodshot \
  --signer-workflow eduardozf/bloodshot/.github/workflows/release.yml \
  --source-ref refs/tags/v0.3.0 \
  --source-digest 2ca46023151730045e8e376f53601d250635f0be \
  --deny-self-hosted-runners
```

**References** · [GitHub release asset permissions](https://docs.github.com/en/rest/releases/assets) · [Immutable releases](https://docs.github.com/en/code-security/concepts/supply-chain-security/immutable-releases) · [Attestation verification](https://cli.github.com/manual/gh_attestation_verify) · [Debian maintainer scripts](https://www.debian.org/doc/debian-policy/ch-maintainerscripts.html)

### SR-002 — The release workflow can sign a commit outside protected main

- **Severity** High · **Confidence** Confirmed configuration, conditional on tag push access
- **Category** OWASP A03, software supply chain failures · [CWE-862](https://cwe.mitre.org/data/definitions/862.html)
- **Location** `.github/workflows/release.yml:3–5,10–47`, `.github/workflows/ci.yml:3–11`

**What can go wrong**

GitHub returned one active ruleset, covering the default branch. I found no tag ruleset. The release job accepts a matching tag, runs CI and build scripts from that revision, and can attest and publish the result. A writer able to push such a tag can select code that never passed review on main. Even a valid attestation for this workflow and tag would then describe a build of unreviewed code. A fork pull request alone lacks that permission.

**Evidence**

```yaml
on:
  push:
    tags: ['v*']
```

The release command's `--verify-tag` checks that the tag exists. The version and changelog checks do not establish ancestry or authorization.

**Remediation**

Restrict creation, movement and deletion of `v*` tags to the release process. Have a trusted workflow on protected main select an approved commit and create the tag. Enforce that the tag resolves to that commit before signing. Keep the approval rule outside the control of the tagged revision. Separate the read-only build from the signing and publishing job, and restrict the latter with a protected environment. Test that an off-branch tag cannot reach publication. Use an exact version match in place of `grep -Fw`.

**References** · [Rules for tags](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets) · [GitHub CLI release creation](https://cli.github.com/manual/gh_release_create)

### SR-003 — A stale notification can roll back a home installation

- **Severity** Medium · **Confidence** Reproduced
- **Category** OWASP A08 · [CWE-367, time of check versus time of use](https://cwe.mitre.org/data/definitions/367.html)
- **Location** `app/app.blood:139,973–1001,1363–1366,1872–1876`, `app/update.blood:90–94`, `install.sh:89–93`

**What can go wrong**

The app compares the offered version with its in-memory version. Another session, a detached install or a manual upgrade can change the executable while the notice stays open. A stale install can undo a security fix. This requires an intervening installation and acceptance of the older offer.

**Evidence**

```text
Running app 0.3.0  →  offered 99.0.0  →  installed 100.0.0 separately
Accepted the pending offer  →  installed version became 99.0.0
```

I reproduced this through the actual popup using test versions in a private home. APT's default simulated transaction refused the equivalent downgrade.

**Remediation**

Serialize home installations, including manual runs, with a shared lock. Under the lock, compare the authenticated target with the current on-disk version immediately before switching files. Reject an equal or older target and refresh the notice. Test parallel installs completing in reverse order.

### SR-004 — A failed home install can leave the new executable active

- **Severity** Low · **Confidence** Reproduced
- **Category** OWASP A10, mishandling of exceptional conditions · [CWE-755](https://cwe.mitre.org/data/definitions/755.html)
- **Location** `install.sh:89–116`, `app/update.blood:91–94`, `app/app.blood:1363–1366`

**What can go wrong**

The installer replaces the program and helper before updating fonts, the desktop entry and GNOME integration. A later failure reports a failed installation while the executable has changed. Quitting safely during a download does not cover a write failure during installation.

**Evidence**

With a test 0.2.1 installation, I forced the desktop entry write at line 96 to fail. The installer returned 1 and the installed program reported 0.3.0.

**Remediation**

Stage and validate the complete version before switching it into place. Keep a recoverable previous version. Report optional desktop integration failures separately and reconcile the UI with the version actually installed. Test a failure after the first file replacement.

### SR-005 — The version check accepts a failed process

- **Severity** Low · **Confidence** Reproduced
- **Category** OWASP A10 · [CWE-252, unchecked return value](https://cwe.mitre.org/data/definitions/252.html)
- **Location** `app/update.blood:90–93`, `e2e/update.sh:65–74`

**What can go wrong**

The shell tests the output of the version command and discards its exit status. A test executable that printed the expected version and exited 1 was installed successfully. An incompatible build could pass this check.

**Evidence and remediation**

After authenticating the archive, check both the process result and its output.

```diff
-    [ "$(bin/bloodshot --version)" = "bloodshot $version" ] || fail "the new version doesn't run here"
+    reported=$(bin/bloodshot --version) || fail "the new version doesn't run here"
+    [ "$reported" = "bloodshot $version" ] || fail "the download is another version"
```

I tested this change in a temporary copy. It rejected the failing executable and preserved the prior binary.

## Automated scan summary

| Tool | Layer | Ran | Raw results | Confirmed |
| --- | --- | --- | --- | --- |
| Gitleaks | Merge history | Yes | 4 commits scanned, 0 leaks | 0 |
| ShellCheck | Embedded updater, packaging, installer and tests | Yes | 5 warnings and 40 notes | No additional security findings |
| zizmor | Both Actions workflows, offline auditor mode | Yes | 4 low, 1 informational | No additional security findings. The flagged matrix values are constants |
| Blood 0.0.22 | Type check and tests | Yes | Check passed, 51/51 tests passed | Includes parser, configuration and package selection |
| Xvfb and Openbox | Published app with simulated updates | Yes | 16/16 existing checks passed | Additional cases exposed SR-003 through SR-005 |
| GitHub CLI | Release provenance | Yes | 3/3 artifacts verified | All matched their SHA-256 files too |
| APT simulation | Debian helper | Yes | Upgrade accepted, same version unchanged, downgrade refused | Invalid paths, corrupt checksum and wrong version rejected |
| Semgrep, Trivy, OSV | General static and dependency scanning | No | Unavailable locally | Reviewed the Blood code, dependency pins and workflows manually |

## Coverage statement

- **Reviewed** All 21 changed files, plus the command parser, installer, package layout, CI setup, toolchain pin and lockfile. I read repository rulesets, Actions permissions and release metadata without changing them.
- **Verified** The archive, Debian package and Arch recipe were attested by `eduardozf/bloodshot/.github/workflows/release.yml` on GitHub-hosted runners at `refs/tags/v0.3.0`, commit `2ca46023151730045e8e376f53601d250635f0be`. The packaged installer and privileged helper matched the reviewed sources. The Debian helper and parent directories were root-owned and lacked group or other write permission.
- **Tested** A temporary home and virtual X display isolated the updater tests. I also confirmed that disabling background checks prevented the startup request and still allowed a manual check. The Debian harness substituted local downloads and an isolated APT simulation for live network and installation.
- **Limits** No live privilege elevation, system package changes, full Docker distribution matrix, independent binary rebuild or audit of unrelated screenshot and upload features. Docker was unavailable to this user. The review assumes normal TLS verification, a trusted local account and standard polkit policy. Repository settings and published files can change after this review.

## Recommended follow-ups

- Make verification the default in `README.md:85–97,110–116`. For a specific release, constrain the [verifier](https://cli.github.com/manual/gh_attestation_verify) to the expected workflow, source ref and trusted commit. Avoid passing an unverified archive straight into tar.
- In `app/update.blood:85–89`, avoid silently overwriting an existing download. I confirmed that `mv -f` replaced a same-named placeholder. Choose a unique filename or request confirmation. Explain that downloading also suppresses reminders for that version at `app/app.blood:1357–1361`.
- Bound artifact and checksum sizes before reading them into memory or extracting files. Apply the same three-component version syntax in both parsers and check the Debian architecture explicitly.
