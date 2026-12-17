# Security policy

## Supported versions

| Version | Supported |
| --- | --- |
| 0.2.x | Yes, until a newer release supersedes it |
| 0.1.x | No; archived under `legacy/v0.1/` (patched OpenCode 2.4.2) |
| < 0.1.0 | No public release existed |

Only release artifacts from
[SHIRYLI/opencode-projects/releases](https://github.com/SHIRYLI/opencode-projects/releases)
are supported. Builds from forks, repacked installers and modified archives are not.

## Reporting a vulnerability

Use GitHub's private vulnerability reporting:

1. Open the **Security** tab of this repository.
2. Choose **Report a vulnerability**.
3. Describe the issue, affected release, OpenCode version, Windows version and
   reproduction steps.

If private reporting is unavailable, open a minimal public issue asking for a private
channel. Do **not** put exploit details, tokens, credentials, session databases,
`legacy-data.js` or personal data in a public issue.

Do not test against other people's machines, installations or data. Use an isolated
Windows profile / `RUNE_DIRS_ROOT` and a disposable OpenCode installation.

## In scope

- The installer, uninstaller and backup/restore scripts: path handling, checksum
  validation, privilege boundaries, unsafe process handling, writes outside the plugin
  folder and backup folder.
- The migration script: read-only handling of the source databases, temporary copy
  cleanup, output path handling, data leaks into tracked files.
- The plugin: injection or unsafe HTML in the sidebar section, data exposure beyond the
  intended plugin-scoped Store `plugin.opencode-projects`, missing capability
  declarations, or writes to OpenCode's databases or files.
- The release tooling and artifacts: archive packing, verification gaps, unintended
  files in the release ZIP, missing checksums, mismatch between the published archive
  and its manifest.

## Out of scope

- Vulnerabilities in OpenCode Desktop, its plugin host, Chromium or bundled
  dependencies. Report those to [anomalyco/opencode](https://github.com/anomalyco/opencode)
  or the upstream vendor.
- Issues that require an already compromised Windows account, administrator access,
  disabled antivirus or a modified OpenCode installation.
- Missing hardening that does not cross a security boundary.
- Social engineering, spam or denial-of-service against GitHub.

## What to expect

- Acknowledgement is best effort; this is a single-maintainer project.
- Valid reports are investigated against the supported version.
- A fix is released as a new version. Published tags and release assets are not
  rewritten.
- Credit is given in the release notes if requested.
- No bug bounty or payment is offered.

## Verifying a download

Each release publishes a ZIP archive and `SHA256SUMS.txt`. Before running the installer:

```powershell
Get-FileHash .\opencode-projects-v0.2.0.zip -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

The values must match. The archive's `SHA256SUMS.txt` also lists every extracted file.
The installer prints the SHA-256 of every installed plugin file and records them in
`install-state.json`; OpenCode asks for approval the first time an installed plugin
runs and ties that approval to the file hashes. Keep `install-state.json` and the
backup folder until you have verified the plugin and your rollback path, and never
share the generated `legacy-data.js`.
