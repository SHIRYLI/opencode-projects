# Changelog

All notable changes to OpenCode Projects are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses [Semantic Versioning](https://semver.org/).

## [0.1.1] - 2026-11-27

Maintenance release. The packaged `app.asar` is byte-identical to v0.1.0; a working
v0.1.0 installation does not need to be reinstalled.

### Fixed

- Replaced the v0.1.0 patch with a regenerated version that applies cleanly to
  OpenCode Desktop 2.4.2. The published patch failed on `ru.ts` because of corrupted
  Cyrillic context lines. See [docs/REPRODUCIBILITY.md](docs/REPRODUCIBILITY.md).
- Release archive now follows the documented layout: `dist/`, `scripts/`, `patch/`,
  `docs/` and the root documentation. The v0.1.0 archive kept the scripts at the
  archive root and omitted the patch and docs.
- Installer and rollback scripts now resolve the artifact from `..\dist`, matching
  both the repository and the archive layout, and write state files to the archive
  root.

### Added

- Issue forms for bugs, feature requests, compatibility requests and installation
  problems.
- `CONTRIBUTING.md`, `SECURITY.md` and `SUPPORT.md`.
- Compatibility matrix, upstream update runbook, reproducibility notes and baseline
  statistics in `docs/`.
- `scripts/package-release.ps1` for assembling and checksumming the release archive.
- Monochrome release, license, platform, compatibility and download badges in both
  READMEs.
- Direct download links and support/contributing/security links.

### Changed

- Project version synchronized across scripts, issue forms, READMEs and docs.
- Release archive includes the corrected patch, all scripts, and compatibility,
  update and reproducibility documentation.
- Both READMEs document the archive layout and the v0.1.0/v0.1.1 compatibility
  relationship.

### Unchanged

- Application functionality, the renderer payload and the OpenCode Desktop 2.4.2
  compatibility target.
- `dist/app.asar` SHA-256
  `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1`.

## [0.1.0] - 2026-11-27

Initial public release.

### Added

- Virtual project folders in the OpenCode Desktop sidebar ("Projects" section).
- Folder creation, renaming and deletion.
- "Move to project" submenu in the session and tab context menus, with the current
  folder checked.
- Moving the active session between folders without closing it.
- Collapsible folders with the stock chevron, session counters and persisted state.
- "No project" group for unassigned sessions.
- Russian and English localization.
- Installer (`install-after-exit.ps1`, `apply.ps1`) and rollback (`restore.ps1`)
  with version and SHA-256 validation, backup creation and process checks.
- Reproducible build pipeline (`build.ps1`, `verify.mjs`) that replaces only
  `out/renderer` in the pristine OpenCode 2.4.2 `app.asar`.

### Compatibility

- OpenCode Desktop 2.4.2.
- Windows 10/11 x64.
- Requires the Customize sidebar mode and Project grouping.

### Notes

- Unofficial interface modification, not an official OpenCode GUI plugin.
- The database, settings, working directories and session history are never modified
  by the installer or by the modification.
