# Compatibility

OpenCode Projects v0.2.0 is a plugin for the official OpenCode Desktop plugin API. It
does not patch `app.asar`, so it is bound to the plugin **contract version** rather
than to a single application build.

## Supported matrix

| OpenCode Projects | OpenCode Desktop | Plugin API contract | Platform | Status |
| --- | --- | --- | --- | --- |
| v0.2.0 | 2.6.x | `1.21` | Windows 10/11, x64 (installer scripts); plugin is portable CommonJS | Supported; tested on 2.6.1, contract `1.21` also confirmed in 2.6.3 |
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

The Plugin API contract `1.21` is the same in the OpenCode Desktop 2.6.1 and 2.6.3
plugin specs. The plugin was exercised against 2.6.1 (headless fixture and live
isolated-profile runs), and the 2.6.3 contract was checked to still be `1.21`.

## What is not supported

- OpenCode Desktop 2.5.x and earlier, or any build whose plugin contract is not `1.21`.
- OpenCode CLI/TUI and the web app.
- Keeping the v0.1.x patched `app.asar` while updating OpenCode: restore an official
  OpenCode installation before using v0.2.0.
- A plugin folder with modified files under an old trust approval: OpenCode hashes the
  plugin files and asks for approval again.
- macOS or Linux installers: the plugin is plain CommonJS and can be copied manually
  there, but only Windows 10/11 x64 is tested and the PowerShell scripts target Windows.

## Data locations

| What | Where |
| --- | --- |
| Installed plugin (stable channel) | `%APPDATA%\rune-opencode.stable\plugins\opencode-projects\` |
| Installed plugin (beta / dev) | `%APPDATA%\rune-opencode.beta\plugins\...` / `%APPDATA%\rune-opencode\plugins\...` |
| Plugin data (folders, assignments, collapse, meta) | OpenCode's plugin-scoped Store `plugin.opencode-projects` in its profile (`opencode.sqlite`, `state` table) |
| Installer backups | `<data>\plugin-backups\opencode-projects-<timestamp>\` |
| Generated migration data | Installed plugin copy's `legacy-data.js` (local only) |
| v0.1.x source databases (read-only copies only) | `%APPDATA%\ai.opencode.desktop\drafts.sqlite`, `~\.local\share\opencode\opencode.db` |

The plugin never writes to `drafts.sqlite`, `opencode.db` or OpenCode's session and
project tables, and it never creates native `navigation.groups`.

## Verification performed for v0.2.0

| Check | Result |
| --- | --- |
| Unit tests (`node --test tests/`) | Pass: 13 tests covering normalization, CRUD, legacy merge/idempotency, view model, dangling links |
| `node scripts/verify.mjs` | Pass: manifest/layout, syntax, 29-key locale parity, synthetic migration smoke test, empty repo stub, repository hygiene, unit tests |
| Headless fixture with legacy-shaped data | Pass: 5 folders, 14 present links, 5 dangling links, `!N` badges, collapse state, counters, one-time "Projects imported" toast |
| Locale switch (headless `--language ru` and `en`) | Pass: sidebar, menus, dialogs and toast translated |
| Interactive flows in headless app | Pass: open session in tab, folder menu, rename via prompt, delete via confirm (sessions move to No project), move session to folder, move to new folder, expand No project |
| Store persistence on an isolated profile copy | Pass: folders/assignments/collapsed/meta written to `opencode.sqlite`; collapse state and imported data survived restart; no duplicate folders; toast not repeated |
| Live isolated profile copy (read-only source profile) | Pass: real v0.1.x data rendered (folders, 14 assigned sessions, missing badges, No project) without touching the working profile |
| Installer / uninstaller / rollback | Pass on a temporary data folder with synthetic databases: backup, install, read-only migration, restore, uninstall |
| Release packaging | Pass: ZIP with top-level folder, inner and outer `SHA256SUMS.txt` |

Not covered by automated checks: pointer drag-and-drop between rows is implemented with
the public `ui.dragItem` / `ui.dropZone` API and shares the same assignment code as the
menu, but was not exercised by the headless script runner.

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
