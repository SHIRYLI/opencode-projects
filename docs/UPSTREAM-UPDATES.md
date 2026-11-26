# Upstream update policy

OpenCode Projects is tied to one OpenCode Desktop build. This document defines how a new
upstream release is evaluated and how a compatible project release is produced.

Supported base: **OpenCode Desktop 2.4.2**, upstream commit
[`fc31a48`](https://github.com/anomalyco/opencode/commit/fc31a485317970bcf6be7b431a9830aaef875731).

## Principles

1. Published tags and release assets are immutable. A new upstream version gets a new
   project version and a new release.
2. A version is supported only after the patch, build, install, persistence and rollback
   checks pass. Detection of a new upstream tag is not support.
3. If the patch cannot be maintained safely, the project says so. It does not ship a
   downgraded or partially working build under an old version number.
4. Session data, working directories and the OpenCode database are never migrated or
   rewritten by this project.

## Detecting a Desktop release

The upstream repository is [anomalyco/opencode](https://github.com/anomalyco/opencode).
Its `/releases/latest` endpoint currently points at the CLI release line
(`v1.x`), **not** at OpenCode Desktop. Do not use it to detect Desktop updates.

Desktop releases use `v2.*` tags. Check tags and release assets directly:

```powershell
git ls-remote --tags --refs https://github.com/anomalyco/opencode.git "v2.*"
```

Also review:

- <https://github.com/anomalyco/opencode/releases>
- <https://github.com/anomalyco/opencode/tags>
- the Desktop package and renderer changes between the current and new tag.

## Triage

Record in the tracking issue:

| Field | Value |
| --- | --- |
| Upstream tag and commit | |
| Release date | |
| Installer format and default path | |
| Pristine `app.asar` SHA-256 and size | |
| `app.asar.unpacked` file count | |
| Renderer changes in touched areas | |
| Patch applies cleanly | yes / no |
| Decision | support / defer / decline |

Inspect at minimum:

- `packages/app/src/shell/titlebar/sidebar-customized.tsx`
- `packages/app/src/shell/titlebar/virtual-projects.tsx`
- `packages/app/src/runtime/i18n/en.ts`
- `packages/app/src/runtime/i18n/ru.ts`
- sidebar grouping, context menus and persistence APIs used by the patch.

## Reproducing and refreshing the patch

```powershell
git clone https://github.com/anomalyco/opencode.git upstream
git -C upstream checkout <new-desktop-tag>
git -C upstream am .\patch\0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch
```

If `git am` fails:

1. Abort with `git am --abort`.
2. Port the four files by hand against the new tag, preserving upstream formatting and
   both locales.
3. Commit with the existing subject
   `feat(app): add virtual project folders to the sidebar`.
4. Export with `git format-patch -1 --stdout`.
5. Verify from scratch: a clean checkout of the tag must apply the new patch with
   `git am` and produce the intended files.
6. Check for mojibake in Cyrillic context lines. The v0.1.0 patch shipped with corrupted
   `ru.ts` context and did not apply; see [REPRODUCIBILITY.md](REPRODUCIBILITY.md).

## Build

The build expects a **pristine** installation of the new version. Never build from the
user's modified installation.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1 `
  -Repo <patched-upstream-checkout> `
  -InstallDir <pristine-install-of-new-version> `
  -OutDir .\dist
```

Before running it, update the constants that pin the supported payload. They appear in
the scripts with these names:

| Constant | Files |
| --- | --- |
| `$supportedVersion` | `build.ps1`, `apply.ps1`, `restore.ps1`, `install-after-exit.ps1` |
| `$originalAsarSha256`, `$originalAsarSize` | `build.ps1`, `apply.ps1`, `restore.ps1` |
| `$originalSha256` | `install-after-exit.ps1` |
| `$expectedArtifactSha256` | `install-after-exit.ps1` |
| `$backupName` | `apply.ps1`, `restore.ps1`, `install-after-exit.ps1` |
| user-facing `2.4.2` strings | all four scripts, README, docs |

Then:

1. Run the build and record the artifact SHA-256, size and manifest.
2. Run `scripts/verify.mjs`; differences outside `out/renderer` must be zero.
3. Confirm `out/main`, `out/preload` and all unpacked native files are unchanged.
4. Compare the rebuilt renderer with the previous release. Executable files must match
   except for the intended patch; source maps may differ in asset placeholder IDs.

## Test matrix

Test on an isolated Windows profile or VM, not on a working installation:

- install with `install-after-exit.ps1` and with `apply.ps1`;
- launch, switch to Customize + Project grouping, create/rename/delete a folder;
- move the active session and a background session, restart, confirm persistence;
- switch English/Russian;
- roll back with `restore.ps1` and confirm the stock interface returns;
- confirm the installer refuses: wrong version, modified `app.asar`, missing backup,
  running OpenCode, wrong artifact checksum;
- confirm no writes outside `resources\app.asar`, the backup and the documented
  `virtual-projects` persistence key.

## Release

1. Choose the version: minor for new upstream support, patch for a fix that keeps the
   same base.
2. Update `CHANGELOG.md`, both READMEs, `docs/COMPATIBILITY.md` and
   `docs/PROJECT-STATS.md`.
3. Build the ZIP with a top-level folder containing `dist/`, `scripts/`, `patch/`,
   `docs/` and the license/notice files. Starting with v0.1.1 this is automated by
   `scripts/package-release.ps1`, which also writes the internal checksum manifest.
4. Generate the release `SHA256SUMS.txt` over the ZIP and the key artifacts.
5. Create a new tag and GitHub release. Attach the ZIP and checksum file. Never replace
   the previous release's assets.
6. Verify the rendered README, badge links, download links and checksums after publishing.
7. Record the new baseline statistics.

## Rollback and incidents

- A bad project release is superseded by a new patch release. The old release stays
  available but is marked as not recommended in the release notes.
- Users roll back with `restore.ps1` only while the matching backup and OpenCode version
  are present. After an OpenCode update, reinstall OpenCode Desktop or restore from the
  official installer instead.
- If an upstream update makes the patch unsafe, publish a compatibility notice and do
  not attach a build for that version.

## Schedule

There is no automatic updater and no telemetry. Upstream tags are checked manually,
typically weekly and before any announcement. A compatibility issue from a user is the
signal to run this procedure sooner.
