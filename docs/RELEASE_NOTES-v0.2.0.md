# OpenCode Projects v0.2.0 — Release Notes

Release date: 2026-12-18

Русская версия: [docs/RELEASE_NOTES-v0.2.0.ru.md](https://github.com/SHIRYLI/opencode-projects/blob/main/docs/RELEASE_NOTES-v0.2.0.ru.md)

OpenCode Projects is an independent, community-developed plugin maintained by CODELITH
TECHNOLOGIES. It is not affiliated with, endorsed by, or officially supported by the
OpenCode development team.

## Summary

v0.2.0 is a complete reimplementation of OpenCode Projects as a standalone plugin for
the official OpenCode Desktop Plugin API (contract `1.21`), replacing the patched
`app.asar` builds of v0.1.x. OpenCode itself is not patched or modified. The release
also includes the P5.1 sidebar layout and active-session fixes.

Supported and runtime-tested setup: **OpenCode Desktop 2.6.1** on **Windows 11 x64**.
The plugin requests no capabilities, makes no network calls and has no telemetry.

## What's new

### Added

- **Projects sidebar section** (`sidebar.section` slot) next to the stock session list:
  - create, rename and delete folders through host menus and dialogs; deleting a folder
    returns its sessions to **No project** without deleting any session;
  - move a session via the **Move to** menu (folder, **No project**, **New folder…**);
    the **Move to** menu is the primary tested path. Pointer drag-and-drop onto a folder
    or **No project** is **experimental and not fully tested**;
  - open a session from a folder row in a tab, with the active session highlighted;
  - collapsible folders with persisted state, per-folder counters and a `!N` badge for
    saved links to sessions that OpenCode no longer reports;
  - **No project** group for root sessions without a folder, collapsed by default.
- **Plugin-scoped Store** (`plugin.opencode-projects`): `folders`, `assignments`,
  `collapsed`, `meta`. State survives restarts and OpenCode updates; no writes to
  OpenCode's own tables.
- **One-time v0.1.x import** (`scripts/migrate-v0.1.mjs`): reads temporary copies of the
  old desktop/server databases read-only, normalizes legacy `sidecar` keys to `local`,
  keeps links to missing sessions as dangling entries, and writes real migration data
  only into the installed plugin copy's `legacy-data.js`. The repository and archive
  ship an empty stub. Existing plugin data always wins; the import is idempotent and
  reports counts in a toast.
- **Installer** (`scripts/install.ps1`): channel/data-folder selection, backup of an
  existing plugin installation, optional automatic v0.1.x import, transactional
  rollback on failure, SHA-256 report and `install-state.json`. It never terminates
  processes and never writes to OpenCode's databases.
- **Uninstaller** (`scripts/uninstall.ps1`): moves the plugin into a backup folder,
  supports `-RestoreBackup` and `-Purge`, and leaves Store data in place so a reinstall
  reuses it.
- **Release tooling**: `scripts/verify.mjs`, `scripts/package-release.ps1`, 13 unit
  tests in `tests/lib.test.mjs`, release ZIP with top-level folder and inner/outer
  `SHA256SUMS.txt`.
- **Documentation**: compatibility matrix, migration guide, upstream update policy,
  reproducibility notes, project statistics and anonymized EN/RU screenshots.

### Fixed (P5.1 sidebar update)

- The **Projects** section header stays fixed and the section body scrolls when several
  folders are expanded.
- Each expanded folder (and **No project**) shows at most four session rows in its own
  bounded scroll box, so a large folder no longer pushes the other folders out of the
  section.
- The active session is revealed automatically when a folder is expanded, when the
  routed session changes, and after collapse/expand or scrolling.
- Folder rows and **No project** show a folder icon in the native style.

### Changed

- Installation is now copying a plugin folder to `<data>/plugins/opencode-projects/`
  and approving it in OpenCode; approval is tied to the SHA-256 of the plugin files.
- Project state lives in the plugin's own Store instead of `drafts.sqlite`
  (`virtual-projects` / `sidebar.view`).
- Localization moved to `plugin/opencode-projects/locales/en.json` and `ru.json`
  (29 keys each).
- Active `app.asar` patch tooling was removed from the current tooling and archived
  under `legacy/v0.1/` for history only. The v0.1.0/v0.1.1 tags and release assets are
  unchanged.

## Compatibility

| OpenCode Projects | OpenCode Desktop | Plugin API contract | Platform | Status |
| --- | --- | --- | --- | --- |
| v0.2.0 | 2.6.1 | `1.21` | Windows 11 x64 tested (installer scripts target Windows 10/11 x64) | Supported; user acceptance passed 2026-12-18 |
| — | 2.6.3 | `1.21` declared in its plugin spec | not runtime-tested | Not claimed supported until runtime-tested |
| v0.1.1 / v0.1.0 | 2.4.2 | — (patched `app.asar`) | Windows 10/11 x64 | Legacy; archived in `legacy/v0.1/` |
| — | any other version | — | any | Not supported |

Only OpenCode Desktop 2.6.1 is claimed supported. Windows 10 x64, macOS and Linux were
not runtime-tested. See [docs/COMPATIBILITY.md](COMPATIBILITY.md) for details.

## Known limitations

- **Stock sessions/tabs list remains visible.** OpenCode's Plugin API exposes only
  additive sidebar sections, so the plugin cannot hide or collapse the native
  sessions/tabs list while keeping the **Projects** section visible. This duplication is
  a known Plugin API limitation, not a release blocker.
- **Pointer drag-and-drop is experimental and not fully tested.** It is implemented with
  the public `ui.dragItem` / `ui.dropZone` API and shares the assignment code with the
  **Move to** menu, but it could not be exercised by the automated headless runner. No
  separate drag-and-drop evidence was recorded during user acceptance; use **Move to** if
  dragging does not respond.
- The active session reveal relies on the session list reported by the host; links to
  sessions missing from OpenCode stay stored and are shown only as a `!N` badge.

## Requirements

- OpenCode Desktop 2.6.1 with Plugin API contract `1.21` on Windows 11 x64.
- PowerShell 5.1+ for `scripts/install.ps1`, `uninstall.ps1` and `package-release.ps1`.
- Node.js 22.5+ only when importing v0.1.x data or running developer scripts. Node.js
  is not required to install or use the plugin when there is no v0.1.x profile to
  import (or `-NoMigration` is used).

## Installation

1. Download `opencode-projects-v0.2.0.zip` and the published `SHA256SUMS.txt` from the
   GitHub release.
2. Verify the archive hash:

   ```powershell
   Get-FileHash .\opencode-projects-v0.2.0.zip -Algorithm SHA256
   ```

   The value must match the first line of `SHA256SUMS.txt`.
3. Extract the archive to any folder.
4. Close OpenCode Desktop normally. The installer never terminates processes.
5. Run from the extracted folder:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
   ```

   Useful options: `-WaitMinutes 10`, `-Channel beta|dev`, `-DataDir <path>`,
   `-NoMigration`, `-Drafts <path>`, `-ServerDb <path>`.
6. Start OpenCode Desktop and approve **Enable plugin "OpenCode Projects"?** The
   capability list is empty. The plugin can later be inspected, reloaded or switched
   off in **Settings → Extensions → Plugins**.

### Updating an existing v0.2.0 installation

Close OpenCode Desktop normally and run the installer from the extracted new archive
with `-NoMigration`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 -NoMigration -WaitMinutes 10
```

The previous plugin folder is backed up under
`%APPDATA%\rune-opencode.stable\plugin-backups\opencode-projects-<timestamp>\` before
replacement. OpenCode's plugin Store is not touched, so folders, assignments and
collapse state remain. The installed `legacy-data.js` becomes the empty stub, while the
backup keeps the previous copy (including any generated migration data). Approve the
updated plugin when prompted because file hashes changed.

### Upgrading from v0.1.x

v0.1.x replaced `resources\app.asar` in OpenCode Desktop 2.4.2. Restore an official
OpenCode Desktop installation and update it to 2.6.1; do **not** apply an old 2.4.2
`app.asar` backup over a newer OpenCode version. Then install v0.2.0 with
`scripts\install.ps1`. If `%APPDATA%\ai.opencode.desktop\drafts.sqlite` still exists,
the installer imports the old folders and session links from read-only temporary copies.
The import runs once and never overwrites existing plugin data. See
[docs/MIGRATION-v0.1.md](MIGRATION-v0.1.md).

### Uninstall and rollback

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1
```

The plugin folder is moved out of `plugins\` into a backup folder; OpenCode's own files
and the plugin Store stay intact. Restore a specific backup with
`-RestoreBackup <path>`; `-Purge` removes the plugin Store data as well.

## Checksums

The release publishes `SHA256SUMS.txt` next to the ZIP. Its first line is the SHA-256 of
`opencode-projects-v0.2.0.zip`; the remaining lines list every extracted file. The
extracted archive contains the same per-file manifest as `SHA256SUMS.txt`. Verify the
downloaded archive against the first line of the published outer `SHA256SUMS.txt`.

Plugin files shipped in v0.2.0:

| File | SHA-256 |
| --- | --- |
| `plugin/opencode-projects/init.js` | `9a5fb129a5bf551498cbe89dea579f97c70b63f1b3d890eb7ff76054cfaf566e` |
| `plugin/opencode-projects/lib.js` | `7a08da5077d7755741fcb1776c2190c14e6241bbb1e74297ca0fc94660738d91` |
| `plugin/opencode-projects/plugin.toml` | `71e843437e479d5dfaebbd5a6591da20b1d5197745edfac9ec31cee13bcdee15` |
| `plugin/opencode-projects/locales/en.json` | `dbcef090404dd7e6dd7bc8f738ae7ab00efad062e83f572902878b63c04c54ac` |
| `plugin/opencode-projects/locales/ru.json` | `2a081e6518659b9d6829a31a21b3c8961e7d18f01afa429eba66e0858d9f1f5d` |
| `plugin/opencode-projects/legacy-data.js` (empty stub) | `40b0528f1e0f5523e8adf551bd3678531f205c40c008197a1450204f8fad5e08` |

## Verification and test coverage

- `node --test tests/` — 13 tests pass (normalization, CRUD, legacy merge/idempotency,
  view model, dangling links).
- `node scripts/verify.mjs` — 7 checks pass (manifest/layout, syntax, locale parity,
  synthetic migration smoke test, empty repo stub, repository hygiene, unit tests).
- Headless OpenCode Desktop 2.6.1 with synthetic legacy-shaped data — folders, counters,
  missing-session badges, collapse state, migration toast, RU/EN locales, dark/light
  themes; P5.1 layout bounds, body scrolling, folder icons, active-session reveal, and
  interactive flows (open tab, folder menu, rename, delete, **Move to**, expand
  **No project**).
- Isolated-profile persistence — Store keys written to `opencode.sqlite`; state survives
  restart; import is not repeated; no duplicate folders.
- Real-machine user acceptance on OpenCode Desktop 2.6.1, Windows 11 x64 — the P5.1
  build was installed into the working profile and the user reported on 2026-12-18 that
  the interface and basic functions work correctly. A read-only snapshot after
  acceptance confirmed the installed files match the release source and the plugin
  Store kept 5 folders, 19 unique assignments, 14 present and 5 missing sessions, and
  collapse flags.
- Installer/uninstaller/backup restore — tested on a temporary data folder with
  synthetic databases, including installation and uninstall from the final v0.2.0
  archive, without touching the working profile or running OpenCode process.

Not confirmed by automated or separate manual evidence: pointer drag-and-drop
(experimental, not fully tested), OpenCode Desktop 2.6.3, Windows 10 x64 runtime, macOS
and Linux. See
[docs/COMPATIBILITY.md](COMPATIBILITY.md#not-confirmed-by-automated-checks).

## Security and privacy

- No capabilities requested; no telemetry, analytics, accounts or network calls.
- The plugin writes only its own Store keys in OpenCode's profile.
- The migration script never opens old databases for writing; it works on temporary
  copies and writes real migration data only to the installed copy's `legacy-data.js`.
- Never share the generated `legacy-data.js`, `install-state.json`, databases or
  screenshots containing personal data in issues.

## License

MIT. Copyright (c) 2025 opencode; Copyright (c) 2026 CODELITH TECHNOLOGIES
(modifications to the OpenCode Desktop interface). See [LICENSE](../LICENSE) and
[THIRD-PARTY-NOTICES.md](../THIRD-PARTY-NOTICES.md).
