# Migration from v0.1.x

OpenCode Projects v0.1.x stored its folders inside OpenCode Desktop 2.4.2's
`drafts.sqlite` (`desktop/drafts.sqlite`, key `virtual-projects`, plus collapse flags
under `sidebar.view`). v0.2.0 is a plugin and keeps its state in its own scoped Store,
so existing folders are imported once from the old databases.

## Sources (read-only)

| Source | Default path | What is read |
| --- | --- | --- |
| Desktop drafts database | `%APPDATA%\ai.opencode.desktop\drafts.sqlite` | `state` table rows `opencode.global.dat` / `virtual-projects` and `sidebar.view` |
| OpenCode server database | `~\.local\share\opencode\opencode.db` | session IDs from `session_v2` / `session` |

The migration script never opens the original files for writing. Each database (with
its `-wal` / `-shm` companions when present) is copied into a new temporary folder and
opened read-only with Node's `node:sqlite`; the temporary folder is removed afterwards.
The rest of the OpenCode profile is never read.

## What the migration produces

`scripts/migrate-v0.1.mjs` writes a CommonJS module with:

```js
module.exports = {
    schema: 1,
    source: "v0.1.x",
    exportedAt: "...",
    folders: [{ id, name }],
    assignments: { "local\u0000<sessionId>": "<folderId>" },
    collapsed: { "<folderId>": true, "__unassigned": false },
    report: {
        folders, assignments,
        present: ["local\u0000..."],
        missing: ["local\u0000..."],
        perFolder, orphanAssignments, unusedFolders
    }
};
```

Rules applied during migration:

- **Server key normalization**: v0.1.x used keys like `sidecar\0<sessionId>`; the Plugin
  API reports session servers as `local`. Every `sidecar` key is normalized to `local`,
  and a canonical `local` key wins over a duplicate legacy key.
- **Missing sessions are kept**: an assignment whose session is not present in the
  server database stays in `assignments` as a dangling link and is listed in
  `report.missing`. It is not dropped by the migration and is not rendered as a row; it
  stays until the folder it belongs to is deleted in the UI.
- **Unknown folders are dropped**: assignments pointing to a folder that is not in the
  folder list are dropped and counted in `report.orphanAssignments` (diagnostic only).
- **Collapse flags**: legacy `project:vp:<id>` keys become `<id>`; flags for folders that
  did not survive normalization are dropped.

The repository and release archive ship `plugin/opencode-projects/legacy-data.js` as an
empty stub. Real migration output is written only into the installed plugin copy on the
user's machine and must never be committed or attached to an issue.

## Running the migration

The installer runs it automatically when the old drafts database exists:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

Explicit paths or channel:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 `
  -Drafts "C:\Users\<user>\AppData\Roaming\ai.opencode.desktop\drafts.sqlite" `
  -ServerDb "C:\Users\<user>\.local\share\opencode\opencode.db"
```

Manual run (requires Node.js 22.5+; `--out` must point to the installed plugin folder so
the repository stub stays empty):

```powershell
node .\scripts\migrate-v0.1.mjs --dry-run
node .\scripts\migrate-v0.1.mjs --json --out "$env:APPDATA\rune-opencode.stable\plugins\opencode-projects"
```

Options: `--drafts <path>`, `--server-db <path>`, `--out <file-or-folder>`, `--dry-run`,
`--json` (stdout is the JSON document; progress goes to stderr).

## How the plugin imports it

When the sidebar section first renders, `init.js` checks the plugin Store's `meta`
value for `legacyImportedAt`:

1. If it is already set, the import is skipped — the import runs once per profile.
2. Otherwise `lib.mergeLegacy` merges the module's data into the Store:
   - folders are appended only when the same folder id is not already present;
   - assignments are canonicalized against the merged folder list and added only when
     the session has no existing assignment;
   - collapse flags are added only when a flag for that folder is not already set.
3. The result is saved to the `folders`, `assignments` and `collapsed` stores, and
   `meta.legacyImportedAt` / `meta.legacyReport` are written.
4. A toast (**Projects imported** / **Проекты импортированы**) reports the number of
   folders added, sessions moved and missing sessions kept. Counts are computed over the
   legacy assignments that actually survived normalization, so dropped orphan links are
   not reported as kept.
5. Later runs see `legacyImportedAt`, do not import again and do not show the toast.

Existing plugin data always wins; running the import a second time is a no-op
(idempotent).

## Why old files are not touched

- v0.1.x databases stay intact as a fallback. The plugin never writes to
  `drafts.sqlite`, `opencode.db` or OpenCode's session/project tables.
- No native OpenCode groups are created from the plugin.
- If migration fails during installation, `scripts\install.ps1` restores the previous
  plugin installation (or removes the new one) and exits with the error.
- Uninstalling the plugin does not delete imported Store data; reinstalling reuses it.

## Edge cases

- No old `drafts.sqlite`: the installer starts with an empty stub and no import; create
  folders in the UI or pass `-Drafts` explicitly.
- Old drafts database exists but the server database is missing: the installer stops
  before changing the installation and asks for `-ServerDb <path>` or `-NoMigration`.
- `-NoMigration`: installs the plugin without importing, even if old databases exist.
- Node.js older than 22.5: the installer refuses the import with a clear message (pass
  `-NoMigration` or install a newer Node.js).
- Imported dangling links are kept until the folder they belong to is deleted. Deleting
  a folder removes its assignment entries (including links to missing sessions); the
  sessions that still exist return to "No project", and no session is deleted.
