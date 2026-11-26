# Changelog

All notable changes to OpenCode Projects are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses [Semantic Versioning](https://semver.org/).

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
