# Compatibility

OpenCode Projects v0.2.0 is a plugin for the official OpenCode Desktop plugin API. It
does not patch `app.asar`, so it is bound to the plugin **contract version** rather
than to a single application build.

## Supported matrix

| OpenCode Projects | OpenCode Desktop | Plugin API contract | Platform | Status |
| --- | --- | --- | --- | --- |
| v0.2.0 | 2.6.1 | `1.21` | Windows 11 x64 tested (Windows 10/11 x64 installer scripts; plugin is portable CommonJS) | Supported; runtime-tested, user acceptance passed 2026-12-18 |
| — | 2.6.3 | `1.21` declared in the plugin spec | not runtime-tested | Not claimed supported until runtime-tested |
| v0.1.1 / v0.1.0 | 2.4.2 | — (patched `app.asar`) | Windows 10/11, x64 | Legacy; archived in `legacy/v0.1/`; superseded by v0.2.0 |
| — | any other version | — | any | Not supported |

The plugin manifest declares:

```toml
id = "opencode-projects"
name = "OpenCode Projects"
version = "0.2.0"
contract = "1.21"
description = "Virtual project folders for sidebar sessions"
entry = "init.js"

[[stores]]
name = "folders"

[[stores]]
name = "assignments"

[[stores]]
name = "collapsed"

[[stores]]
name = "meta"
```

No `capabilities` are declared, so the plugin is default-deny for every privileged
API. It only uses the public `sidebar.section` slot, its own Store values, and the
host's Sessions, Tabs, Menu, Dialog and Toast services.

The plugin was runtime-tested only against OpenCode Desktop 2.6.1 on Windows 11 x64
(build 26100): headless fixture runs, isolated-profile checks and a real installed-plugin
user acceptance pass. The OpenCode Desktop 2.6.3 plugin spec was inspected and still
declares contract `1.21`, but 2.6.3 was not runtime-tested and is not claimed supported.
Only the versions listed as tested in the matrix above are supported.

## What is not supported

- OpenCode Desktop 2.5.x and earlier, or any build whose plugin contract is not `1.21`.
- OpenCode CLI/TUI and the web app.
- Keeping the v0.1.x patched `app.asar` while updating OpenCode: restore an official
  OpenCode installation before using v0.2.0.
- A plugin folder with modified files under an old trust approval: OpenCode hashes the
  plugin files and asks for approval again.
- macOS or Linux installers: the plugin is plain CommonJS and can be copied manually
  there, but runtime testing was performed only on Windows 11 x64 and the PowerShell
  scripts target Windows 10/11 x64.

## Data locations

| What | Where |
| --- | --- |
| Installed plugin (stable channel) | `%APPDATA%\rune-opencode.stable\plugins\opencode-projects\` |
| Installed plugin (beta / dev) | `%APPDATA%\rune-opencode.beta\plugins\...` / `%APPDATA%\rune-opencode\plugins\...` |
| Plugin data (folders, assignments, collapse, meta) | OpenCode's plugin-scoped Store `plugin.opencode-projects` in its profile (`opencode.sqlite`, `state` table) |
| Installer backups | `<data>\plugin-backups\opencode-projects-<timestamp>\` |
| Generated migration data | Installed plugin copy's `legacy-data.js` (local only; reset to the empty stub when updating with `install.ps1 -NoMigration`, previous copy stays in plugin backups) |
| v0.1.x source databases (read-only copies only) | `%APPDATA%\ai.opencode.desktop\drafts.sqlite`, `~\.local\share\opencode\opencode.db` |

The plugin never writes to `drafts.sqlite`, `opencode.db` or OpenCode's session and
project tables, and it never creates native `navigation.groups`.

## Verification performed for v0.2.0

| Check | Result |
| --- | --- |
| Unit tests (`node --test tests/`) | Pass: 13 tests covering normalization, CRUD, legacy merge/idempotency, view model, dangling links |
| `node scripts/verify.mjs` | Pass: manifest/layout, syntax, 29-key locale parity, synthetic migration smoke test, empty repo stub, repository hygiene, unit tests |
| Headless fixture with synthetic legacy-shaped data (P5.1 build) | Pass: 5 folders, 19 assignments, 14 present links, 5 dangling links (`!1` + `!4` badges), collapse state, counters; all 5 folder rows and **No project** fit in the bounded section |
| Projects sidebar layout in headless (RU/EN, dark/light) | Pass: header fixed, each expanded list bounded to 4 rows (112 pt) with its own scroll, section body scrolls when several folders are expanded (up to 327 pt), folder icons rendered 14x14, no plugin or virtual-list warnings |
| Active-session reveal in headless | Pass: active/routed row auto-revealed on expand, after collapse/expand remount, after scrolling within a long folder, and after switching to a session from a native tab or from **No project** |
| Interactive flows in headless app | Pass: open session from a folder row, scrolled row and **No project**; folder menu; rename via prompt; delete via confirm (sessions move to No project); move session to folder via **Move to** menu (counters 10→9, 1→2); move to new folder; expand **No project** |
| Store persistence on an isolated profile copy | Pass (described in the v0.2.0 pre-P5.1 check): folders/assignments/collapsed/meta written to `opencode.sqlite`; collapse state and imported data survived restart; no duplicate folders; toast not repeated |
| Real-machine user acceptance (OpenCode Desktop 2.6.1, Windows 11 x64) | Passed — reported by the user on 2026-12-18 after installing the P5.1 build: interface and basic functions work correctly |
| Installed plugin and data check after user acceptance | Pass (read-only snapshot): installed plugin files match the v0.2.0 P5.1 source; plugin Store has 5 folders, 19 unique assignments (0 duplicates, 0 unknown folders), 14 assigned root sessions present, 5 missing, 4 collapsed flags true and 1 false, `meta.legacyImportedAt` present |
| Installer / uninstaller / rollback | Pass on a temporary data folder with synthetic databases: backup, install, read-only migration, restore, uninstall |
| Release packaging | Pass: ZIP with top-level folder, inner and outer `SHA256SUMS.txt`; install/uninstall checked from the final v0.2.0 archive |

### Not confirmed by automated checks

- **Pointer drag-and-drop (experimental, not fully tested)** between rows is implemented
  with the public `ui.dragItem` / `ui.dropZone` API and shares the same assignment code as
  the menu, but could not be exercised by the headless script runner. Moving via
  **Move to** is covered instead. No separate drag-and-drop evidence was recorded during
  user acceptance.
- **OpenCode Desktop 2.6.3**: its plugin spec declares contract `1.21`, but the plugin
  was not run on 2.6.3 and support is not claimed.
- **Windows 10 x64**: the installer scripts target Windows 10/11 x64, but runtime
  testing was performed on Windows 11 x64 (build 26100).
- **macOS and Linux**: not tested; only the portable CommonJS plugin may be copied
  manually, without the PowerShell installers.

## Reporting a compatibility problem

Open a **Compatibility request** issue with:

- the exact OpenCode Desktop version and build;
- the plugin contract version reported by the app (or the OpenCode release tag);
- the Windows version and architecture;
- the OpenCode Projects release;
- the plugin state from Settings → Extensions → Plugins (or `opencode-desktop.exe
  --plugin-index`);
- what happens when the plugin is enabled.

Do not attach tokens, API keys, session databases, `legacy-data.js` or personal data.
