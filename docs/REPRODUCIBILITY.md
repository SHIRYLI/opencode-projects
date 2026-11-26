# Reproducibility

This page records what can and cannot be reproduced for each release. v0.1.1 reuses the
verified v0.1.0 binary and fixes the patch and the archive layout; the v0.1.0 section
below keeps the original defect and rebuild history.

## v0.1.1 maintenance release

v0.1.1 changes no application code. The packaged `app.asar` is the verified v0.1.0
production artifact:

| Item | Value |
| --- | --- |
| Packaged `app.asar` SHA-256 | `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1` |
| Packaged `app.asar` size | 254,989,993 bytes |
| Pristine OpenCode 2.4.2 `app.asar` | `A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B` |
| Upstream base | `fc31a485317970bcf6be7b431a9830aaef875731` |

Changes are limited to:

- the corrected `patch/0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch`;
- the documented `dist/`, `scripts/`, `patch/`, `docs/` archive layout;
- installer path defaults, version strings and documentation.

Reproduction from the release tag:

```powershell
git clone --branch v0.1.1 https://github.com/SHIRYLI/opencode-projects.git project
git clone https://github.com/anomalyco/opencode.git upstream
git -C upstream checkout fc31a485317970bcf6be7b431a9830aaef875731
git -C upstream am .\project\patch\0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch
git -C upstream show --stat --oneline HEAD
```

A full rebuild from that checkout must produce an `app.asar` whose executable renderer
files match the published artifact. The published hash is not a bit-for-bit rebuild
target because of Vite source-map placeholder IDs, as described below.

## Published release v0.1.0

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

The archive contains 12 entries. `out/main`, `out/preload`, the 23 unpacked native files
and every other entry outside `out/renderer` are byte-identical to the pristine 2.4.2
payload. The renderer is the only replaced directory.

## Patch defect in v0.1.0

The patch published with v0.1.0,
`patch/0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch`, does **not**
apply to a clean upstream checkout. It fails at `packages/app/src/runtime/i18n/ru.ts`
around line 1381: the Cyrillic context and added lines contain box-drawing mojibake, so
`git apply --check` and `git am` reject the hunk. The `en.ts` and both `.tsx` hunks are
unaffected.

The released binary itself is not affected. The source snapshot in the tag and the
shipped renderer are correct; only the exported patch file is corrupted.

On `main` the patch is replaced with a regenerated, verified patch. The tag `v0.1.0`
and its release assets are intentionally left untouched, so the historical artifact
stays exactly as published.

### Verifying the corrected patch

```powershell
git clone https://github.com/anomalyco/opencode.git upstream
git -C upstream checkout fc31a485317970bcf6be7b431a9830aaef875731
git -C upstream am .\patch\0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch
git -C upstream show --stat --oneline HEAD
```

Expected result:

- `git am` succeeds with no 3-way merge and no manual edit;
- the commit adds or changes exactly:
  `packages/app/src/runtime/i18n/en.ts`,
  `packages/app/src/runtime/i18n/ru.ts`,
  `packages/app/src/shell/titlebar/sidebar-customized.tsx`,
  `packages/app/src/shell/titlebar/virtual-projects.tsx`;
- after newline normalization, those files match the copies in the v0.1.0 source
  snapshot.

## Rebuild check

A full rebuild was run on Windows on 2026-11-27 from the patched upstream checkout at
commit `77b8147756da34546a396562b0b5c5772be04a70`, using the pristine 2.4.2 payload and
the repository's `scripts/build.ps1` and `scripts/verify.mjs`.

| Check | Result |
| --- | --- |
| Source files match the v0.1.0 snapshot (after CRLF/LF normalization) | Pass, 4 of 4 |
| Payload outside `out/renderer` vs pristine 2.4.2 | 0 differences / 6,477 entries |
| Rebuilt `out/renderer` vs staged renderer | 0 differences / 5,379 files |
| `app.asar.unpacked` vs installation | 0 differences / 23 files |
| Rebuilt `app.asar` SHA-256 | `9CDAF947F3E3431C1618E5E5E99FD164C06F33C344F0CEE45C72723EE12E8E99` |
| Published `app.asar` SHA-256 | `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1` |
| Renderer files compared | 5,379 |
| Renderer files byte-identical | 5,354 |
| Renderer files different | 25, all `.js.map` |

The 25 differing files are source maps of the same size. Their only differences are
Vite asset placeholder identifiers such as `__VITE_ASSET__SH3JcDOvWNcn2WIvxBnLpg__`
versus `__VITE_ASSET__qZZZ7EOcQU0bnm2SE9d1Ig__`. These identifiers are generated during
the build and embedded in `sourcesContent`. Every executable renderer file — JavaScript,
CSS, HTML, fonts and images — is byte-identical to the published release.

Conclusion:

- **Runtime reproducibility: yes.** The rebuilt artifact has the same code and assets as
  the release.
- **Bit-for-bit reproducibility: no.** The `app.asar` hash differs because of source-map
  placeholders. Do not treat the published `app.asar` hash as a rebuild target.

A future release can remove `.js.map` files from the packaged renderer to obtain a
stable artifact hash, but that changes the shipped payload and is therefore out of scope
for the v0.1.0 maintenance line.

## Build environment

- Windows 10/11 x64.
- Bun used by the repository build script.
- `@electron/asar` CLI version resolved by the script.
- A pristine OpenCode Desktop 2.4.2 installation, verified by version and SHA-256.
- Network access for dependencies on the first build.

Dependency versions are not fully pinned by this project; the upstream lockfile and the
locally installed Bun/asar versions participate. This is another reason bit-identical
output is not promised.

## Reproducing the package

1. Restore a pristine OpenCode Desktop 2.4.2 installation.
2. Clone upstream at `fc31a485317970bcf6be7b431a9830aaef875731`.
3. Apply the corrected patch with `git am`.
4. Install the monorepo dependencies with the project's Bun version.
5. Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1 `
  -Repo <patched-upstream> `
  -InstallDir <pristine-2.4.2> `
  -OutDir .\dist
```

6. Compare `dist\app.asar` with the published archive as described above.
7. Test install, restart, persistence and rollback on an isolated profile.

Do not publish a rebuilt artifact under the v0.1.0 name. Use a new version and new
checksums.
