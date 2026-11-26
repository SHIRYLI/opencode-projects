# Security policy

## Supported versions

| Version | Supported |
| --- | --- |
| 0.1.x | Yes, until a newer release supersedes it |
| < 0.1.0 | No public release existed |

Only release artifacts from
[SHIRYLI/opencode-projects/releases](https://github.com/SHIRYLI/opencode-projects/releases)
are supported. Builds from forks, repacked installers and modified archives are not.

## Reporting a vulnerability

Use GitHub's private vulnerability reporting:

1. Open the **Security** tab of this repository.
2. Choose **Report a vulnerability**.
3. Describe the issue, affected release, Windows version and reproduction steps.

If private reporting is unavailable, open a minimal public issue asking for a private
channel. Do **not** put exploit details, tokens, credentials, session databases or
personal data in a public issue.

Do not test against other people's machines, installations or data. Use an isolated
Windows profile and a disposable OpenCode installation.

## In scope

- The installer, `apply.ps1` and `restore.ps1`: path handling, checksum or version
  validation bypass, privilege boundaries, unsafe process handling.
- The build pipeline: archive packing, verification gaps, unintended files in
  `app.asar`, supply-chain issues in project-owned scripts.
- The renderer modification: injection, unsafe HTML, data exposure beyond the intended
  local `virtual-projects` key, or writes outside the documented persistence location.
- Release artifacts: tampering, missing checksums, mismatch between the published
  archive and its manifest.

## Out of scope

- Vulnerabilities in OpenCode Desktop, Electron, Chromium or bundled dependencies.
  Report those to [anomalyco/opencode](https://github.com/anomalyco/opencode) or the
  upstream vendor.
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
Get-FileHash .\opencode-projects-v0.1.1-windows-x64.zip -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

The values must match. The installer also validates the OpenCode version and the
pristine `resources\app.asar` checksum before writing anything. Keep the generated
`app.asar.backup-2.4.2-original` until you have verified the modification and your
rollback path.
