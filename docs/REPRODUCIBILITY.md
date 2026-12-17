# Reproducibility

This page records what can and cannot be reproduced for each release.

## v0.2.0 plugin release

v0.2.0 is a source-only plugin: there is no compiled `app.asar`, no minified or
obfuscated code and no native payload. Every shipped file is readable text (JavaScript,
JSON, TOML, Markdown, PowerShell).

| Item | Value |
| --- | --- |
| Plugin id / version | `opencode-projects` `0.2.0` |
| Plugin API contract | `1.21` |
| Tested OpenCode Desktop | 2.6.1 on Windows 11 x64 (build 26100); the 2.6.3 plugin spec also declares contract `1.21`, but 2.6.3 was not runtime-tested and is not claimed supported |
| Runtime dependencies | None (CommonJS modules inside OpenCode's plugin runtime) |
| Dev/installer requirements | Node.js 22.5+ (migration + tests use built-in `node:sqlite`), PowerShell 5.1+ |
| Tag | `v0.2.0` (points at the release commit; recorded in the release notes) |

### Reproducing the release archive

The release archive is assembled from a clean checkout with:

```powershell
node scripts\verify.mjs
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\package-release.ps1
```

`scripts\package-release.ps1` runs verification, stages a top-level
`opencode-projects-v0.2.0/` folder, writes an inner `SHA256SUMS.txt` over every staged
file, creates `opencode-projects-v0.2.0.zip`, and writes an outer `SHA256SUMS.txt` with
the archive hash and the hash of every extracted file.

Bit-for-bit identical ZIP bytes are not promised: ZIP headers carry file timestamps and
the archive mtime depends on the checkout. Reproducibility here means:

- the source of every file is the tagged commit;
- every file's SHA-256 is listed in `SHA256SUMS.txt`;
- the archive hash is published separately in the release `SHA256SUMS.txt`;
- the staged `legacy-data.js` is the empty stub, never migration data.

### Verifying a downloaded archive

```powershell
Get-FileHash .\opencode-projects-v0.2.0.zip -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

After extracting, compare any file with the manifest or re-run the checks locally:

```powershell
node .\scripts\verify.mjs
```

`verify.mjs` checks the manifest, JS syntax, locale parity (29 keys, matching
placeholders), runs the migration script on synthetic databases, asserts that the
repository `legacy-data.js` is an empty stub, rejects databases/secrets/personal
session IDs in repository text files, and runs the 13 unit tests.

### Verification performed for v0.2.0

- `node --test tests/` - 13 tests pass.
- `node scripts/verify.mjs` - 7 checks pass.
- Headless `opencode-desktop.exe` 2.6.1 with synthetic fixture and legacy-shaped data:
  5 folders, 19 assignments (14 present, 5 dangling), counters, dangling badges,
  collapse state, migration toast, RU and EN locales, dark and light themes.
- P5.1 sidebar layout and active-reveal checks in the headless runner: fixed section
  header, bounded per-folder lists (4 rows / 112 pt with own scroll), scrolling section
  body, folder icons, active row revealed on expand, after remount, after scrolling and
  after switching sessions; interactive checks of session tab opening, folder/session
  menus, rename and delete dialogs, move to folder via the **Move to** menu, move to a
  new folder, and expand "No project".
- Live run against an isolated copy of a stable profile with `--live
  --harness-writes`: Store written to the isolated `opencode.sqlite`
  (`folders`, `assignments`, `collapsed`, `meta`), restart preserves collapse state,
  import is not repeated and no duplicate folders appear.
- Real-machine user acceptance on OpenCode Desktop 2.6.1, Windows 11 x64: the P5.1
  build was installed into the working profile and the user reported that the interface
  and basic functions work correctly (2026-12-18). A read-only post-acceptance snapshot
  confirmed the installed files match the release source and the plugin Store retained
  5 folders, 19 unique assignments, 14 present / 5 missing sessions and collapse flags.
- Installer, uninstaller and backup restore exercised on a temporary data folder with
  synthetic databases; the repository stub stayed empty and the working profile and
  running OpenCode process were not touched.
- The final v0.2.0 release archive was extracted into a temporary folder and its
  install/uninstall/restore flow was tested there without touching the working profile.

Not covered by automated or confirmed manual evidence: pointer drag-and-drop between
rows (experimental, not fully tested; the headless runner cannot reproduce it and it was
not separately confirmed during user acceptance; the **Move to** menu is tested instead),
OpenCode Desktop 2.6.3, Windows 10 x64 runtime, and macOS/Linux. See
[docs/COMPATIBILITY.md](COMPATIBILITY.md) for the full list.

## Legacy release v0.1.1 (archived)

v0.1.1 was an `app.asar` replacement for OpenCode Desktop 2.4.2 and is no longer built
or supported. Its patch, source snapshot, scripts and screenshots are archived under
`legacy/v0.1/` for history. The v0.1.1 packaged `app.asar` is the verified v0.1.0
production artifact:

| Item | Value |
| --- | --- |
| Packaged `app.asar` SHA-256 | `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1` |
| Packaged `app.asar` size | 254,989,993 bytes |
| Pristine OpenCode 2.4.2 `app.asar` | `A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B` |
| Upstream base | `fc31a485317970bcf6be7b431a9830aaef875731` |

Changes in v0.1.1 were limited to the corrected patch, the archive layout, installer
paths/version strings and documentation. Do not restore a 2.4.2 `app.asar` backup over
OpenCode 2.6.1 or any newer OpenCode version; uninstall the old modification via the
official OpenCode installer.

## Legacy release v0.1.0 (archived)

| Item | Value |
| --- | --- |
| Tag | `v0.1.0` |
| Tag commit | `2275b260123f9b815b1c95776caa9beda6812c18` |
| Upstream base | OpenCode Desktop `v2.4.2`, commit `fc31a485317970bcf6be7b431a9830aaef875731` |
| Archive | `opencode-projects-v0.1.0-windows-x64.zip` |
| Archive SHA-256 | `C415E9C0A5C6E7B13F8AC3847B0A723F624015F6A3EE26B1476D96E3EFB83589` |
| Archive size | 67,464,866 bytes |
| Packaged `app.asar` SHA-256 | `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1` |
| Packaged `app.asar` size | 254,989,993 bytes |
| Pristine `app.asar` SHA-256 | `A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B` |
| Pristine `app.asar` size | 254,937,425 bytes |

The v0.1.0 patch failed to apply because of mojibake in Cyrillic context lines; the
published binary itself was correct. v0.1.1 shipped the regenerated patch. Historical
rebuild notes: a patched upstream checkout at commit
`77b8147756da34546a396562b0b5c5772be04a70` produced an `app.asar` whose executable
renderer files were byte-identical to the release; 25 `.js.map` files differed only in
Vite asset placeholder identifiers, so bit-for-bit rebuilds of the old `app.asar` were
not promised. The v0.1.0/v0.1.1 tags and release assets remain untouched.
