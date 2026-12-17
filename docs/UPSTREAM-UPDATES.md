# Upstream update policy

OpenCode Projects v0.2.0 is a plugin for the official OpenCode Desktop plugin API. It is
tied to a Plugin API **contract version**, not to a patched application binary. This
document defines how a new upstream OpenCode Desktop release is evaluated and how a
compatible project release is produced.

Supported base: **OpenCode Desktop 2.6.1**, Plugin API contract **`1.21`** (runtime-tested
on Windows 11 x64). The 2.6.3 plugin spec still declares contract `1.21`, but 2.6.3 is not
runtime-tested and is not claimed supported until it passes the checks below.

## Principles

1. Published tags and release assets are immutable. A new upstream version gets a new
   project version and a new release.
2. A version is supported only after the contract check, unit tests, headless UI
   checks, isolated-profile persistence and rollback checks pass. Detection of a new
   upstream tag is not support.
3. If the plugin API changes in a way that cannot be supported safely, the project
   says so. It does not ship a partially working build under an old version number.
4. OpenCode's installation, databases, session history and working directories are
   never modified by this project. Upstream releases do not need to be patched.
5. The plugin asks for no capabilities. Prefer keeping it that way; if a host change
   appears to require a privileged capability, treat it as a design change and review
   it before requesting anything.

## Detecting a Desktop release

The upstream repository is [anomalyco/opencode](https://github.com/anomalyco/opencode).
Its `/releases/latest` endpoint may point at the CLI release line (`v1.x`) rather than
at OpenCode Desktop. Check tags and release assets directly:

```powershell
git ls-remote --tags --refs https://github.com/anomalyco/opencode.git "v2.*"
```

Also review:

- <https://github.com/anomalyco/opencode/releases>
- <https://github.com/anomalyco/opencode/tags>
- changes in the plugin host, plugin spec and plugin services between the current and
  new tag.

## Checking the plugin contract

Inspect at minimum:

- `packages/desktop/crates/opencode-plugin-spec/docs/api.md` (versioning and contract
  notes);
- `packages/desktop/crates/opencode-plugin-spec/docs/writing-a-plugin.md` (manifest,
  install and trust rules);
- `packages/desktop/crates/opencode-plugin-spec/src/generated/*` (typed host spec);
- the plugin host implementation under `packages/desktop/apps/desktop/src/plugin_host/`
  for Store persistence, trust hashing and slot behaviour;
- the built-in plugins under `packages/desktop/apps/desktop/plugins/` for examples of
  current API usage.

Check specifically:

| Area used by the plugin | What must stay compatible |
| --- | --- |
| Manifest | `contract` value accepted, `entry`, `[[stores]]` declarations, empty capabilities |
| Slot | `sidebar.section` slot registration (`ctx.AddSlot`) and render props/view helpers |
| Store | `Store.Value(name, default)` read/write/version semantics, persistence location |
| Sessions / Tabs | `Sessions.List`, `Sessions.Routed`, `Sessions.RoutedChanged`, `Sessions.Changed`, `Tabs.Open`, `Tabs.Changed` |
| Host UI | `Menu.OpenAsync`, `Dialog.PromptAsync`, `Dialog.ConfirmAsync`, `Toast.Success`, `ui.*` primitives, `ui.dragItem`, `ui.dropZone` |
| Localization | `I18n.T`, `I18n.Locale`, `I18n.Changed`, `locales/<lang>.json` loading |
| Trust | Installed plugins under `<data>/plugins/<id>/` ask for approval; file SHA-256 invalidates approval |

Record in the tracking issue:

| Field | Value |
| --- | --- |
| Upstream tag and commit | |
| Release date | |
| Plugin API contract in the new build | |
| Manifest / trust / Store changes | |
| Slot, UI or service signature changes | |
| Decision | support / defer / decline |

## Handling a contract change

The plugin manifest declares `contract = "1.21"`. Any `1.x` host compatible with
contract 1.21 runs it; a newer contract may or may not keep the same behaviour.

If the new OpenCode Desktop still accepts contract `1.21` and all checks pass, bump the
verified OpenCode version in the docs and release notes without changing the plugin
code.

If the contract changed:

1. Decide whether the change is additive or breaking for the APIs listed above.
2. If compatible, update `contract` in `plugin/opencode-projects/plugin.toml` (and the
   manifest version) and re-run the full test matrix.
3. If breaking, adapt `init.js` / `lib.js` to the new public API, keeping the same
   Store keys (`folders`, `assignments`, `collapsed`, `meta`) so existing users keep
   their data.
4. Never work around a removed API by patching OpenCode files or reading/writing
   OpenCode's internal tables directly.

## Testing

Run on an isolated Windows profile or `RUNE_DIRS_ROOT`, never on the working profile:

1. `node --test tests/`
2. `node scripts/verify.mjs`
3. Headless fixture with `--plugin-dir plugin/opencode-projects --tab-layout vertical
   --fixture <synthetic fixture> --language ru` and `--language en`; check folders,
   counters, menus, dialogs, opening a session tab and the migration toast.
4. Interactive flows with `--script`: create/rename/delete folder, move a session to a
   folder and to a new folder, expand "No project".
5. Persistence: `--live --harness-writes` (or an installed plugin) against an isolated
   `RUNE_DIRS_ROOT`; restart and confirm folders, assignments and collapse state persist
   and the import toast does not repeat.
6. Installed-plugin trust flow: copy the plugin into `<data>/plugins/opencode-projects`,
   confirm the approval prompt lists no capabilities and the file hashes match
   `scripts\install.ps1` output; change a file and confirm approval is requested again.
7. Installer/uninstaller: backup, install, restore, uninstall on a temporary data
   folder; confirm no writes to OpenCode's databases or the source profile.
8. Upgrade from a v0.1.x-shaped database copy: missing sessions stay as dangling links
   and `sidecar` keys normalize to `local`.

## Release

1. Choose the version: minor for a new host contract or user-facing features, patch for
   fixes that keep the same contract.
2. Update `plugin/opencode-projects/plugin.toml`, `CHANGELOG.md`, both READMEs,
   `docs/COMPATIBILITY.md`, `docs/UPSTREAM-UPDATES.md` and `docs/PROJECT-STATS.md`.
3. Package with:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\package-release.ps1
   ```

   This runs verification, builds `release\opencode-projects-v<version>.zip` with a
   top-level folder, writes the inner `SHA256SUMS.txt` and the outer `SHA256SUMS.txt`
   containing the archive hash and every extracted file hash.
4. Create a new tag and GitHub release. Attach the ZIP and `SHA256SUMS.txt`. Never
   replace a previous release's assets.
5. Verify the rendered README, badge links, download links and checksums after
   publishing.
6. Record the new baseline in `docs/PROJECT-STATS.md`.

## Rollback and incidents

- A bad project release is superseded by a new patch release. The old release stays
  available but is marked as not recommended in the release notes.
- Users roll back with `scripts\uninstall.ps1` (which keeps a copy outside `plugins\`)
  or restore a backup with `-RestoreBackup <path>`. OpenCode itself is untouched.
- If an upstream contract change makes the plugin unsafe, publish a compatibility
  notice and do not attach a plugin release for that version.
- Existing folders and assignments stay in OpenCode's plugin-scoped Store; an
  incompatible plugin version does not delete them.

## Schedule

There is no automatic updater and no telemetry. Upstream tags and plugin contract notes
are checked manually, typically weekly and before any announcement. A compatibility
issue from a user is the signal to run this procedure sooner.
