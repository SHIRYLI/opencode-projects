# OpenCode Projects

[![Latest release](https://img.shields.io/github/v/release/SHIRYLI/opencode-projects?style=flat-square&label=release&labelColor=111111&color=555555)](https://github.com/SHIRYLI/opencode-projects/releases/latest)
[![License: MIT](https://img.shields.io/github/license/SHIRYLI/opencode-projects?style=flat-square&label=license&labelColor=111111&color=555555)](LICENSE)
[![Windows x64](https://img.shields.io/badge/platform-Windows%20x64-555555?style=flat-square&labelColor=111111)](#requirements)
[![OpenCode 2.4.2](https://img.shields.io/badge/OpenCode-2.4.2-555555?style=flat-square&labelColor=111111)](#compatibility)
[![Downloads](https://img.shields.io/github/downloads/SHIRYLI/opencode-projects/total?style=flat-square&label=downloads&labelColor=111111&color=555555)](https://github.com/SHIRYLI/opencode-projects/releases)

Virtual project folders for **OpenCode Desktop 2.4.2** on Windows.

Organize sidebar sessions into custom folders without changing real project IDs,
working directories, the database, or session history.

> **This is an unofficial modification of the OpenCode Desktop interface.**
> It is not an official OpenCode GUI plugin, is not published by the OpenCode team,
> and is not affiliated with or endorsed by them. Use it at your own risk.

![OpenCode Projects sidebar](docs/screenshots/window-ru.png)

## Features

- **Projects section** in the Customize sidebar with user-defined folders.
- **Create, rename and delete** folders from the sidebar.
- **Move sessions** between folders from the session or tab context menu.
- **Move the active session** without closing it.
- **Collapsible folders** with a native chevron and a per-folder session counter.
- **"No project"** group for sessions that are not assigned to a folder.
- **Persistent assignments**: folders and their contents survive a restart.
- **Russian and English** interface.
- **Native look and feel**: stock OpenCode rows, icons, menus and dialogs.
- **Safe installation and rollback**: one file is replaced, the original is backed up.

Folder assignments are presentation state stored in the desktop persistence store
(`desktop/drafts.sqlite`, key `virtual-projects`). Real sessions and projects are not
modified.

**Download:** [v0.1.1 for Windows x64](https://github.com/SHIRYLI/opencode-projects/releases/download/v0.1.1/opencode-projects-v0.1.1-windows-x64.zip) ·
[checksums](https://github.com/SHIRYLI/opencode-projects/releases/download/v0.1.1/SHA256SUMS.txt)

v0.1.1 is a maintenance release. Its `app.asar` is byte-identical to v0.1.0; a working
v0.1.0 installation does not need to be reinstalled.

## Requirements

| Requirement | Value |
| --- | --- |
| Operating system | Windows 10 or 11, x64 |
| OpenCode Desktop | **2.4.2** (exact version) |
| PowerShell | 5.1 or newer |
| Sidebar mode | Customize |

The installer checks the OpenCode version and the SHA-256 of the installed
`resources\app.asar`. Other versions are refused.

## Installation

1. Download `opencode-projects-v0.1.1-windows-x64.zip` from
   [GitHub Releases](https://github.com/SHIRYLI/opencode-projects/releases).
2. Verify the archive checksum against the published `SHA256SUMS.txt`.
3. Extract the archive to any folder. The archive contains `dist/`, `scripts/`,
   `patch/`, `docs/` and the root documentation.
4. Close OpenCode completely (normal exit, no forced termination).
5. Open an external PowerShell window in the extracted folder and run:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install-after-exit.ps1
   ```

   Add `-Launch` to start OpenCode when installation finishes:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install-after-exit.ps1 -Launch
   ```

The script waits for OpenCode to exit, verifies the version and checksums, creates
`resources\app.asar.backup-2.4.2-original`, installs the artifact, verifies the result,
and writes `install-state.json` and `INSTALL-STATUS.md` with the installation details.
It never terminates processes and never touches the database, settings or session history.

If you prefer the minimal path, `scripts\apply.ps1` performs the same replacement
without the waiting wrapper:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\apply.ps1
```

### Archive layout

```
opencode-projects-v0.1.1/
  dist/       app.asar, app.asar.sha256, app.asar.meta.json
  scripts/    apply, install-after-exit, restore, build, verify, package-release
  patch/      the upstream git-am patch
  docs/       compatibility, update policy, reproducibility, statistics, screenshots
  README.md, README.ru.md, CHANGELOG.md, LICENSE, THIRD-PARTY-NOTICES.md
  SHA256SUMS.txt   checksums for every extracted file
```

`install-state.json`, `INSTALL-STATUS.md` and `logs/` are written next to the
extracted folder's scripts, at the archive root.

## Activating the Projects section

The modification appears in the **Customize** sidebar mode:

1. Open **Settings** (`Ctrl+,`) → **Experimental**.
2. Set **Organize vertical sidebar** to **Customize**.
3. In the sidebar, open the sliders menu next to **Sessions**.
4. Set **Grouping** to **Project**.

The sidebar now shows the **Sessions** and **Projects** sections. In the default
"single list" mode the interface stays stock by design.

## Working with folders

- **Create**: click **+** next to **Projects**.
- **Rename or delete**: open the folder's context menu (right-click or the menu button).
  Deleting a folder keeps every session; its sessions return to **No project**.
- **Move a session**: open the session's context menu (or the tab context menu) →
  **Move to project** → choose a folder. The current folder is checked.
- **Collapse**: click the chevron next to the folder icon. The state is remembered.
- **Counters**: the number on the right shows how many sessions the folder contains.

Folder assignments are stored locally and are independent of OpenCode's real project
metadata. Moving a session between folders does not move files or change its working
directory.

## Rollback

Close OpenCode completely, then run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\restore.ps1
```

The script verifies the version and the backup checksum, restores the original
`app.asar`, and keeps the backup file. Database, settings, history and
`app.asar.unpacked` are not touched.

Do not restore a 2.4.2 backup on top of a different OpenCode version.

## Compatibility

| Modification | OpenCode Desktop | Platform | Status |
| --- | --- | --- | --- |
| v0.1.1 | 2.4.2 | Windows 10/11, x64 | Supported |
| v0.1.0 | 2.4.2 | Windows 10/11, x64 | Supported (same `app.asar`) |
| — | any other version | any | Not supported |

The supported upstream base is commit
[`fc31a48`](https://github.com/anomalyco/opencode/commit/fc31a485317970bcf6be7b431a9830aaef875731).
The installer checks the OpenCode version and the pristine `app.asar` checksum before
touching the installation. See [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md) for the
full matrix and verification notes.

## Limitations

- The modification lives in the renderer. OpenCode updates replace `app.asar`, so the
  modified interface disappears after an update.
- The Projects section requires the **Customize** sidebar mode and **Project** grouping.
- This is an unofficial interface modification, not an official GUI plugin.
- It is not affiliated with or endorsed by the OpenCode team.
- No telemetry, network calls, API keys or user data are added by this project.

## After an OpenCode update

1. Do **not** run `restore.ps1` against the new version: the 2.4.2 backup does not match.
2. Update OpenCode normally.
3. Either wait for a release that supports the new version, or rebuild from the new
   pristine `app.asar`:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1 -Repo C:\src\opencode
   ```

4. Install the new artifact with `scripts\apply.ps1` or
   `scripts\install-after-exit.ps1`.

Your database, settings and history are not part of the artifact and are preserved
across updates.

## Build from source

The patch applies to OpenCode Desktop **v2.4.2**, commit
[`fc31a48`](https://github.com/anomalyco/opencode/commit/fc31a485317970bcf6be7b431a9830aaef875731).

```powershell
git clone https://github.com/anomalyco/opencode.git C:\src\opencode
git -C C:\src\opencode checkout v2.4.2
git -C C:\src\opencode am .\patch\0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch

# Install dependencies once (Bun is required)
cd C:\src\opencode
bun install

# Build and verify the production app.asar
cd C:\path\to\opencode-projects
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1 -Repo C:\src\opencode
```

`build.ps1` takes the pristine `app.asar` from the installed OpenCode 2.4.2, replaces
only `out/renderer` with a renderer built from the patched sources, packs the archive,
and verifies every file outside `out/renderer` byte-for-byte against the original.
The result is written to `dist\` together with `app.asar.sha256` and
`app.asar.meta.json`. The build reads the installation but never writes to it.

`scripts\verify.mjs` performs the byte-level verification used by the build.

## Repository layout

```
.github/               issue forms and repository automation
patch/                 upstream patch (git am)
scripts/               build, install, restore and verification scripts
src/                   the four modified source files (paths mirror upstream)
docs/                  compatibility, updates, reproducibility, statistics, screenshots
README.md              English documentation
README.ru.md           Russian documentation
CHANGELOG.md           release history
CONTRIBUTING.md        contribution rules
SECURITY.md            vulnerability reporting
SUPPORT.md             support routing
LICENSE                MIT license (upstream and modifications)
THIRD-PARTY-NOTICES.md upstream attribution
```

The compiled `app.asar` is **not** stored in Git. It is published as a release asset
together with the installer scripts and license notices.

## Artifact checksums

| Object | SHA-256 |
| --- | --- |
| Original OpenCode 2.4.2 `app.asar` | `A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B` |
| `opencode-projects` v0.1.1 `app.asar` | `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1` |
| `opencode-projects` v0.1.0 `app.asar` (same) | `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1` |
| `out/main/index.js` (unchanged) | `364565EC521C6087EDC22F110F596653E6DA8DC1F056977EDF44672973B2125A` |
| `out/preload/index.cjs` (unchanged) | `92E3D5378F4BB9C766FFA918E3F079860D949163BB4443D82DF7AD198660F223` |

## Documentation and support

- [Support](SUPPORT.md) — where to ask questions and what to include.
- [Contributing](CONTRIBUTING.md) — issue and pull request rules.
- [Security policy](SECURITY.md) — private vulnerability reporting.
- [Compatibility matrix](docs/COMPATIBILITY.md) — supported OpenCode versions.
- [Upstream update policy](docs/UPSTREAM-UPDATES.md) — how new OpenCode releases are handled.
- [Project statistics](docs/PROJECT-STATS.md) — how the project is measured without telemetry.
- [Reproducibility](docs/REPRODUCIBILITY.md) — release provenance and rebuild results.

## License

MIT. The original OpenCode license and copyright notice are preserved in
[LICENSE](LICENSE). See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for upstream
attribution and redistribution notes.

## Links

- Upstream project: <https://github.com/anomalyco/opencode>
- Upstream tag: <https://github.com/anomalyco/opencode/tree/v2.4.2>
- Base commit: <https://github.com/anomalyco/opencode/commit/fc31a485317970bcf6be7b431a9830aaef875731>
- Releases: <https://github.com/SHIRYLI/opencode-projects/releases>

---

Made by **CODELITH TECHNOLOGIES**.
