# OpenCode Projects

[![Latest release](https://img.shields.io/github/v/release/SHIRYLI/opencode-projects?style=flat-square&label=release&labelColor=111111&color=555555)](https://github.com/SHIRYLI/opencode-projects/releases/latest)
[![License: MIT](https://img.shields.io/github/license/SHIRYLI/opencode-projects?style=flat-square&label=license&labelColor=111111&color=555555)](LICENSE)
[![Windows x64](https://img.shields.io/badge/platform-Windows%20x64-555555?style=flat-square&labelColor=111111)](#requirements)
[![OpenCode 2.6.1](https://img.shields.io/badge/OpenCode-2.6.1-555555?style=flat-square&labelColor=111111)](#compatibility)
[![Downloads](https://img.shields.io/github/downloads/SHIRYLI/opencode-projects/total?style=flat-square&label=downloads&labelColor=111111&color=555555)](https://github.com/SHIRYLI/opencode-projects/releases)

Virtual project folders for **OpenCode Desktop 2.6.1**, implemented as a standalone
plugin for the official Plugin API (contract `1.21`). OpenCode itself is not patched.
2.6.1 is the only OpenCode Desktop version runtime-tested for this release; see
[Compatibility](#compatibility).

Organize sidebar sessions into custom folders without changing real project IDs,
working directories, the databases, or session history.

> **Independent project.** OpenCode Projects is an independent, community-developed plugin maintained by CODELITH TECHNOLOGIES. It is not affiliated with, endorsed by, or officially supported by the OpenCode development team. Use it at your own risk.

![OpenCode Projects sidebar](docs/screenshots/sidebar-en.png)

## Features

- **Projects section** in the sidebar with user-defined folders (the stock Sessions
  list stays intact).
- **Create, rename and delete** folders from the sidebar. Deleting a folder moves its
  sessions to **No project** and removes its saved links (including links to missing
  sessions); sessions themselves are never deleted.
- **Move sessions** between folders from the session menu (**Move to**), including
  creating a new folder on the way. Pointer drag-and-drop onto a folder or **No project**
  is available as an **experimental, not fully tested** alternative.
- **Open sessions** from a folder row in a new tab; the active session is highlighted.
- **Collapsible folders** with a persisted state and a per-folder session counter.
- **Scrollable folders**: an expanded folder shows up to four session rows in its own
  scroll box and reveals the active session; when several folders are expanded, the
  Projects section scrolls while its header stays fixed. Folder rows and **No project**
  show a folder icon.
- **Missing-session badge** (`!N`) when saved links point to sessions that OpenCode no
  longer reports. Those links are kept and summarized in the folder menu; they are not
  opened or shown as rows.
- **"No project"** group for root sessions without a folder, collapsed by default.
- **Persistent**: folders, assignments and collapse state are stored in the plugin's
  own scoped Store and survive restarts and OpenCode updates.
- **One-time v0.1.x import**: folders and assignments from the old `app.asar`
  modification are migrated from read-only copies of the old databases.
- **Russian and English** interface.
- **No capabilities requested**: no network calls, no telemetry, no API keys, no
  changes to OpenCode's own data tables.

**Download:** [v0.2.0](https://github.com/SHIRYLI/opencode-projects/releases/tag/v0.2.0) ·
[ZIP](https://github.com/SHIRYLI/opencode-projects/releases/download/v0.2.0/opencode-projects-v0.2.0.zip) ·
[checksums](https://github.com/SHIRYLI/opencode-projects/releases/download/v0.2.0/SHA256SUMS.txt)

v0.2.0 is a new implementation on the official plugin API. It replaces the v0.1.x
patched `app.asar`; see [Upgrading from v0.1.x](#upgrading-from-v01x).

## Requirements

| Requirement | Value |
| --- | --- |
| OpenCode Desktop | **2.6.1** with Plugin API contract `1.21` (runtime-tested; other versions are not claimed supported until tested) |
| Operating system | Windows 11 x64 tested with OpenCode Desktop 2.6.1; installer scripts target Windows 10/11 x64 with PowerShell 5.1+; the plugin itself is plain CommonJS |
| PowerShell | 5.1 or newer (for `scripts\install.ps1`, `uninstall.ps1`, `package-release.ps1`) |
| Node.js | 22.5 or newer, only for importing v0.1.x data (`node:sqlite`) or running the dev scripts |

No Node.js installation is required to install or use the plugin when there is no
v0.1.x profile to import (or when `-NoMigration` is passed).

## Installation

1. Download `opencode-projects-v0.2.0.zip` from
   [GitHub Releases](https://github.com/SHIRYLI/opencode-projects/releases).
2. Verify the archive checksum against the published `SHA256SUMS.txt`.
3. Extract the archive to any folder, for example
   `C:\Tools\opencode-projects-v0.2.0`.
4. Close OpenCode Desktop normally (the installer never terminates processes).
5. Open a PowerShell window in the extracted folder and run:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
   ```

   Useful options:

   - `-WaitMinutes 10` — wait for OpenCode to exit instead of failing while it runs;
   - `-Channel beta` or `-Channel dev` — install into the beta or dev profile instead
     of stable;
   - `-DataDir <path>` — use an explicit OpenCode data folder;
   - `-NoMigration` — skip the v0.1.x import;
   - `-Drafts <path>` / `-ServerDb <path>` — explicit old databases for the import.

6. What the installer does:

   - copies `plugin\opencode-projects` to
     `%APPDATA%\rune-opencode.stable\plugins\opencode-projects` (stable channel);
   - if an earlier plugin installation exists, saves it first to
     `%APPDATA%\rune-opencode.stable\plugin-backups\opencode-projects-<timestamp>`
     (outside `plugins\`, so it is never loaded);
   - if the v0.1.x profile `%APPDATA%\ai.opencode.desktop\drafts.sqlite` exists, runs
     `scripts\migrate-v0.1.mjs` on read-only temporary copies of the old desktop and
     server databases and writes the result into the installed copy's
     `legacy-data.js`;
   - prints the SHA-256 of every installed file, writes `install-state.json` in the
     extracted folder, and rolls the installation back if the import fails.

   The old databases are never written to, and OpenCode's installation is never
   touched.

7. Start OpenCode Desktop. On first run it asks **Enable plugin "OpenCode Projects"?**
   Review the source path and the (empty) capability list and approve it. The approval
   is tied to the SHA-256 of the plugin files: editing or replacing a file asks again.
   The plugin can also be inspected, reloaded or switched off in
   **Settings → Extensions → Plugins**.

### Updating an existing v0.2.0 installation

Close OpenCode Desktop normally and run the installer from the extracted new archive
with `-NoMigration`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 -NoMigration -WaitMinutes 10
```

The installer first backs up the current plugin folder under
`%APPDATA%\rune-opencode.stable\plugin-backups\opencode-projects-<timestamp>\` and then
replaces only the plugin files. OpenCode's plugin Store (`folders`, `assignments`,
`collapsed`, `meta`) is not touched, so existing folders, session assignments and
collapse state remain in place. `-NoMigration` skips the one-time v0.1.x import; the
installed copy's `legacy-data.js` becomes the empty stub, while the previous copy
(including any generated migration data) stays in the backup. Start OpenCode Desktop and
approve the updated plugin when prompted, because file hashes have changed.

### Manual installation

Copy the `plugin\opencode-projects` folder into OpenCode's data folder, then start
OpenCode and approve the plugin:

| Channel | Windows data folder |
| --- | --- |
| stable | `%APPDATA%\rune-opencode.stable` |
| beta | `%APPDATA%\rune-opencode.beta` |
| dev | `%APPDATA%\rune-opencode` |

```powershell
Copy-Item -Recurse .\plugin\opencode-projects "$env:APPDATA\rune-opencode.stable\plugins\opencode-projects"
# optional: import v0.1.x folders into the installed copy
node .\scripts\migrate-v0.1.mjs --out "$env:APPDATA\rune-opencode.stable\plugins\opencode-projects"
```

On macOS and Linux the same `<data>/plugins/opencode-projects/` layout applies under the
app's data directory for that channel. Those platforms are not covered by the Windows
installer scripts and were not tested.

### Trying the plugin without installing

```powershell
opencode-desktop.exe --plugin-dir .\plugin\opencode-projects
```

A plugin passed with `--plugin-dir` runs for that launch without a trust prompt.

### Archive layout

```
opencode-projects-v0.2.0/
  plugin/opencode-projects/   plugin.toml, init.js, lib.js, locales/, legacy-data.js (empty stub)
  scripts/                    install, uninstall, migrate-v0.1, verify, package-release
  tests/                      lib.test.mjs
  docs/                       compatibility, migration, update policy, reproducibility, statistics, screenshots
  README.md, README.ru.md, CHANGELOG.md, LICENSE, THIRD-PARTY-NOTICES.md, ...
  SHA256SUMS.txt              checksums for every extracted file
```

`install-state.json` is written next to the extracted files. The ZIP itself and
`SHA256SUMS.txt` published on the release page also carry the archive hash.

## Working with folders

- **Create**: click **+** next to **Projects**.
- **Rename or delete**: open the folder menu (`...`) or right-click the folder. Deleting
  a folder keeps every session; its sessions return to **No project**.
- **Move a session**: open the session menu (`...`) → **Move to** → choose a folder,
  **No project**, or **New folder…**. The current folder is checked.
- **Drag and drop (experimental, not fully tested)**: drag a session row onto a folder
  row or onto **No project**. Use **Move to** if dragging does not respond.
- **Open a session**: click the session row. It opens in a tab; the active session is
  highlighted.
- **Collapse**: click the chevron next to the folder. The state is remembered across
  restarts; **No project** starts collapsed and can be expanded.
- **Counters**: the number on the right shows how many sessions the folder currently
  contains. `!N` (with a tooltip) shows how many saved links in this folder point to
  sessions missing from OpenCode.

Folder assignments are presentation state stored in the plugin's own Store
(`plugin.opencode-projects`) inside OpenCode's profile. Moving a session between
folders does not move files or change its working directory, and native OpenCode
groups are never created or modified.

## Upgrading from v0.1.x

v0.1.x replaced `resources\app.asar` in OpenCode Desktop 2.4.2. v0.2.0 is a plugin for
official OpenCode Desktop 2.6.1 and does not patch any OpenCode file.

1. Restore an official OpenCode Desktop installation and update it to 2.6.1.
   Do **not** apply an old 2.4.2 `app.asar` backup over a newer OpenCode version.
2. Install v0.2.0 with `scripts\install.ps1`. If the old
   `%APPDATA%\ai.opencode.desktop\drafts.sqlite` is still present, the installer
   automatically imports the v0.1.x folders and session links:
   - the old desktop database and the server database
     (`~\.local\share\opencode\opencode.db`) are copied to a temporary folder and
     opened read-only; the originals are not modified;
   - legacy `sidecar` server keys are normalized to `local`;
   - links to sessions that no longer exist are kept as dangling entries, counted in
     `!N`, and removed only if you delete that folder;
   - the import runs once (tracked by `meta.legacyImportedAt` in the plugin Store),
     never overwrites existing plugin data, and shows a **Projects imported** toast
     with the number of folders, moved sessions and kept missing sessions.

Real migration data is written only into the installed copy on your machine
(`legacy-data.js`). The `legacy-data.js` in this repository and in the release archive
is an empty stub. See [docs/MIGRATION-v0.1.md](docs/MIGRATION-v0.1.md) for details.

## Rollback and uninstall

Close OpenCode Desktop and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1
```

The plugin folder is moved to
`%APPDATA%\rune-opencode.stable\plugin-backups\opencode-projects-removed-<timestamp>`
(outside `plugins\`), so it can be restored later:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 `
  -RestoreBackup "$env:APPDATA\rune-opencode.stable\plugin-backups\opencode-projects-removed-<timestamp>"
```

`-Purge` removes the plugin folder without keeping a copy. OpenCode itself is not
modified by install, uninstall or rollback. Folder and session assignments remain in
OpenCode's plugin-scoped Store and are reused if the plugin is installed again; they
are not deleted by the uninstaller.

## Compatibility

| OpenCode Projects | OpenCode Desktop | Plugin API | Platform | Status |
| --- | --- | --- | --- | --- |
| v0.2.0 | 2.6.1 | contract `1.21` | Windows 11 x64 tested (installer scripts target Windows 10/11 x64; plugin is portable) | Supported and runtime-tested; user acceptance passed on 2026-12-18 |
| — | 2.6.3 | contract `1.21` declared in its plugin spec | not runtime-tested | Not claimed supported until runtime-tested |
| v0.1.1 / v0.1.0 | 2.4.2 | — (patched `app.asar`) | Windows 10/11 x64 | Legacy; archived in `legacy/v0.1/` |
| — | any other version | — | any | Not supported |

The plugin targets Plugin API contract `1.21` and was runtime-tested only on OpenCode
Desktop 2.6.1 on Windows 11 x64. The OpenCode Desktop 2.6.3 plugin spec still declares
contract `1.21`, but 2.6.3 was not runtime-tested and is not claimed supported. See
[docs/COMPATIBILITY.md](docs/COMPATIBILITY.md) for the full matrix, user acceptance and
verification notes, including functions not covered by automated checks.

## Limitations

- OpenCode requires approving an installed plugin. Changing any plugin file changes
  its hash and asks for approval again.
- Only root sessions are listed (child/subagent sessions are not shown), matching the
  native sidebar session list.
- The stock OpenCode sessions/tabs list stays visible below **Projects**: the official
  Plugin API only adds sidebar sections and cannot hide or collapse OpenCode's own list.
  Native layout choices that hide the sidebar (such as top tabs) hide the Projects
  section together with it.
- Folder order is the creation/import order; folders cannot be reordered and
  pointer drag-and-drop (experimental) moves sessions, not folders.
- Missing sessions are counted per folder (`!N`) and summarized in the folder menu,
  not rendered as individual rows.
- **Pointer drag-and-drop is experimental and not fully tested.** The **Move to** menu
  is the primary way to move a session and is covered by the automated checks.
  Drag-and-drop uses the host's public drag/drop API and the same assignment code, but
  could not be exercised by the headless test runner and was not separately confirmed
  during user acceptance. If dragging does not respond in your build, use the session
  menu.
- The stock OpenCode sessions/tabs list duplication is a known Plugin API limitation,
  not a release blocker: only additive sidebar sections are exposed, so the plugin
  cannot hide or collapse the native list without also losing the Projects section in
  layouts that hide the sidebar.
- Folders and links are local to this machine's OpenCode profile; there is no sync.
- OpenCode's plugin API is versioned by contract. A future OpenCode release with a
  different contract may need a new project release; see
  [docs/UPSTREAM-UPDATES.md](docs/UPSTREAM-UPDATES.md).
- This is an independent, community-developed plugin maintained by CODELITH
  TECHNOLOGIES, not affiliated with, endorsed by, or officially supported by the OpenCode
  development team.
- No telemetry, network calls, API keys or user data are added by this project.

## Development and verification

Requirements: Node.js 22.5+ (uses the built-in `node:sqlite` for the migration check
and tests).

```powershell
node --test tests/              # unit tests for plugin/opencode-projects/lib.js
node scripts\verify.mjs         # manifest, syntax, locales, migration smoke test, hygiene, unit tests
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\package-release.ps1
```

`scripts\verify.mjs` checks that the repository's `legacy-data.js` is still an empty
stub, rejects database/secret files and personal session IDs in repository text files,
and runs the migration script against synthetic databases.

To inspect the plugin in the real app without touching your working profile, launch
OpenCode with an isolated `RUNE_DIRS_ROOT` and `--plugin-dir`, or use the headless
fixture flags (`--fixture <file> --tab-layout vertical --language ru|en`).

## Repository layout

```
.github/                   issue forms
plugin/opencode-projects/  the plugin (manifest, init.js, lib.js, locales, empty legacy-data.js stub)
scripts/                   install.ps1, uninstall.ps1, migrate-v0.1.mjs, verify.mjs, package-release.ps1
tests/                     unit tests (node --test)
docs/                      compatibility, migration, updates, reproducibility, statistics, screenshots
legacy/v0.1/               archived v0.1.x patched-asar tooling, patch and screenshots (not used by v0.2.0)
README.md                  English documentation
README.ru.md               Russian documentation
CHANGELOG.md               release history
CONTRIBUTING.md            contribution rules
SECURITY.md                vulnerability reporting
SUPPORT.md                 support routing
LICENSE                    MIT license (upstream and modifications)
THIRD-PARTY-NOTICES.md     upstream attribution
```

No databases, API keys, personal folder names or real session IDs are stored in Git.
The repository `legacy-data.js` is always an empty stub; migration data is generated
locally in the installed plugin copy.

## Documentation and support

- [Support](SUPPORT.md) — where to ask questions and what to include.
- [Contributing](CONTRIBUTING.md) — issue and pull request rules.
- [Security policy](SECURITY.md) — private vulnerability reporting.
- [Compatibility matrix](docs/COMPATIBILITY.md) — supported OpenCode versions and verification.
- [Release notes v0.2.0 (English)](docs/RELEASE_NOTES-v0.2.0.md) / [(Русский)](docs/RELEASE_NOTES-v0.2.0.ru.md).
- [Migration from v0.1.x](docs/MIGRATION-v0.1.md) — what the old-data import reads and writes.
- [Upstream update policy](docs/UPSTREAM-UPDATES.md) — how new OpenCode releases are handled.
- [Project statistics](docs/PROJECT-STATS.md) — how the project is measured without telemetry.
- [Reproducibility](docs/REPRODUCIBILITY.md) — release provenance and package verification.

## License

MIT. The original OpenCode license and copyright notice are preserved in
[LICENSE](LICENSE). See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for upstream
attribution.

## Links

- Upstream project: <https://github.com/anomalyco/opencode>
- Releases: <https://github.com/SHIRYLI/opencode-projects/releases>

---

Made by **CODELITH TECHNOLOGIES**.
