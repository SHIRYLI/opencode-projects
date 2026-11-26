# Compatibility

OpenCode Projects is bound to one OpenCode Desktop build. The renderer changes are
not version-agnostic, so the installer refuses anything except the exact supported
payload.

## Supported matrix

| OpenCode Projects | OpenCode Desktop | Upstream base | Platform | Status |
| --- | --- | --- | --- | --- |
| v0.1.0 | 2.4.2 | `fc31a485317970bcf6be7b431a9830aaef875731` | Windows 10/11, x64 | Supported |
| — | any other version | — | any | Not supported |

The supported OpenCode Desktop version is checked in three places:

1. `OpenCode.exe` file version must be `2.4.2`.
2. The installed `resources\app.asar` must match the pristine SHA-256
   `A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B`.
3. `resources\app.asar.unpacked` must contain the expected native payload.

If any check fails, the installer stops without writing to the installation.

## What is not supported

- OpenCode Desktop 2.4.1, 2.4.0, 2.3.x and any earlier or later build.
- Windows ARM64, macOS and Linux.
- OpenCode CLI/TUI and the web app.
- A modified or repacked OpenCode installation that no longer matches the pristine
  `app.asar` checksum.
- Running the 2.4.2 rollback script against a different OpenCode version.

## After an OpenCode update

An OpenCode Desktop update replaces `resources\app.asar`. The virtual folders
disappear until a compatible build is installed, but the underlying sessions,
database and working directories are untouched.

Do **not** run the v0.1.0 `restore.ps1` after updating OpenCode: its backup belongs
to 2.4.2. Either wait for a release that names the new version, or build a new
artifact from the new pristine payload. The full procedure is in
[UPSTREAM-UPDATES.md](UPSTREAM-UPDATES.md).

## Verification performed for v0.1.0

| Check | Result |
| --- | --- |
| Patch applies to a clean `v2.4.2` checkout | Pass (regenerated patch on `main`; see [REPRODUCIBILITY.md](REPRODUCIBILITY.md)) |
| Installed `app.asar` is the pristine 2.4.2 payload | Pass |
| `out/main/index.js` and `out/preload/index.cjs` unchanged | Pass |
| `app.asar.unpacked` contains all 23 native files | Pass |
| Release archive checksum matches the published manifest | Pass |
| Install, restart, folder persistence and rollback on an isolated profile | Pass |

## Reporting a compatibility problem

Open a **Compatibility request** issue with:

- the exact OpenCode Desktop version and build;
- the Windows version and architecture;
- the OpenCode Projects release;
- the upstream release or commit, if known;
- what happens when the modification is enabled.

Do not attach tokens, API keys, session databases or personal data.
