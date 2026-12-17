# Changelog

All notable changes to OpenCode Projects are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses [Semantic Versioning](https://semver.org/).

## [0.2.0] - 2026-12-18

Complete reimplementation as a standalone plugin for the official OpenCode Desktop
Plugin API (contract `1.21`), replacing the patched `app.asar` of v0.1.x.

### Added

- Plugin `opencode-projects` with a `sidebar.section` contribution: a dedicated
  **Projects** section in the sidebar next to the untouched native session list.
- Folder creation, renaming and deletion through host menus and dialogs; deleting a
  folder returns its sessions to **No project** without deleting sessions.
- Session menu (**Move to** folder / **No project** / **New folder…**) and
  experimental pointer drag-and-drop (not fully tested) onto folders or **No project**.
- Opening a session from a folder row in a tab; active session highlight.
- Collapsible folders with persisted state, per-folder counters and a `!N` badge for
  saved links to sessions missing from OpenCode.
- Plugin-scoped Store (`folders`, `assignments`, `collapsed`, `meta`); no capabilities
  requested, no network calls, no telemetry.
- Read-only migration `scripts/migrate-v0.1.mjs`, which copies the old desktop and
  server databases to a temporary folder, normalizes legacy `sidecar` keys to `local`,
  keeps missing sessions as dangling links and generates `legacy-data.js` only in the
  installed copy. One-time idempotent import with a toast summary.
- Installer `scripts/install.ps1`: channel/data-folder selection, backup of an existing
  installation, automatic import when a v0.1.x profile exists, transactional rollback
  on failure, SHA-256 report and `install-state.json`; never terminates processes and
  never writes to OpenCode's databases.
- `scripts/uninstall.ps1`: moves the plugin out of `plugins\` into a backup folder,
  supports `-RestoreBackup` and `-Purge`; Store data in OpenCode is left untouched.
- `scripts/verify.mjs`: manifest/layout, syntax, locale parity, synthetic migration
  smoke test, empty-stub check, repository hygiene scan and unit tests.
- `scripts/package-release.ps1`: release ZIP with top-level folder plus inner and outer
  `SHA256SUMS.txt`.
- Unit tests in `tests/lib.test.mjs` (`node --test tests/`, 13 tests).
- Documentation for compatibility, migration from v0.1.x, upstream update policy,
  reproducibility and project statistics.

### Fixed

- **Projects sidebar layout**: the section header stays fixed, the body scrolls when
  several folders are expanded, and each expanded folder (or **No project**) shows at
  most four session rows in its own bounded scroll box, so a large folder no longer
  pushes the remaining folders out of the section.
- The active session is revealed automatically when a folder is expanded or when the
  routed session changes, and the bounded list re-reveals it after collapse/expand.
- Folder rows and **No project** show a folder icon in the native style.

### Changed

- Installation is now copying a plugin folder under `<data>/plugins/opencode-projects/`
  and approving it in OpenCode; approval is tied to the SHA-256 of the plugin files.
- Project state lives in the plugin's own Store instead of `drafts.sqlite`
  (`virtual-projects` / `sidebar.view` keys).
- Supported target is OpenCode Desktop 2.6.1 with Plugin API contract `1.21` instead of
  OpenCode Desktop 2.4.2. Other versions, including 2.6.3, are not claimed supported
  until they pass runtime testing (the 2.6.3 plugin spec still declares contract `1.21`).
- Localization moved to `plugin/opencode-projects/locales/en.json` and `ru.json`
  (29 keys).
- Old v0.1.x patch, source snapshot, scripts and screenshots moved to `legacy/v0.1/`
  for history only.

### Removed

- The `app.asar` patch build pipeline and asar replacement scripts from the active
  tooling (`scripts/apply.ps1`, `build.ps1`, `install-after-exit.ps1`, `restore.ps1`,
  `package-release.ps1`, `verify.mjs`); archived under `legacy/v0.1/scripts/`.

### Compatibility

- OpenCode Desktop 2.6.1 with Plugin API contract `1.21` (runtime-tested).
- Windows 11 x64 runtime-tested; installer scripts target Windows 10/11 x64 with
  PowerShell 5.1+; the plugin itself is portable CommonJS.
- Upgrading from v0.1.x requires an official OpenCode Desktop 2.6.1 installation; the
  old 2.4.2 patched `app.asar` must not be carried over.
- Known Plugin API limitation: the stock OpenCode sessions/tabs list remains visible
  below **Projects**; the API does not provide a way to hide or collapse it while keeping
  plugin sidebar sections visible.
- Pointer drag-and-drop is experimental and not fully tested: automated headless checks
  do not exercise it and it was not separately confirmed during user acceptance. Moving a
  session via the **Move to** menu is covered instead.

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
