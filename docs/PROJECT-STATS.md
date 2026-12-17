# Project statistics

OpenCode Projects has no telemetry, analytics, accounts or network calls. All public
numbers below come from GitHub's public interface and are a snapshot, not a dashboard.

## v0.2.0 status — 2026-12-18

v0.2.0 is prepared as a plugin for OpenCode Desktop 2.6.1 (Plugin API contract `1.21`,
runtime-tested on Windows 11 x64; user acceptance passed on 2026-12-18). Other versions,
including 2.6.3, are not claimed supported. No public release metrics exist for it yet;
refresh the baseline after publishing using the procedure below. Internal, non-telemetry
quality counts from the repository itself:

| Metric | Value | Source |
| --- | --- | --- |
| Unit tests | 13 passing | `node --test tests/` |
| Verification checks | 7 passing | `node scripts/verify.mjs` |
| Real-machine user acceptance | Passed on OpenCode Desktop 2.6.1 (Windows 11 x64) | User report, 2026-12-18 |
| Telemetry, network calls or accounts | 0 | Source review |
| Plugin capabilities requested | none | `plugin/opencode-projects/plugin.toml` |
| CI or automated workflows | None | No workflow files |

## Baseline — 2026-11-27 (v0.1.x)

Captured during the v0.1.0 post-release audit on 2026-11-27, after the repository
documentation update. This is historical; v0.1.x is archived under `legacy/v0.1/` and
superseded by v0.2.0.

| Metric | Value | Source |
| --- | --- | --- |
| Stars | 0 | Repository page |
| Forks | 0 | Repository page |
| Watchers / subscribers | 0 | Repository page |
| Open issues | 0 | Issue tracker |
| Contributors | 1 (`SHIRYLI`) | Contributors graph |
| Releases | 1 (`v0.1.0`) | Releases page |
| ZIP downloads | 4 | `download_count` of `opencode-projects-v0.1.0-windows-x64.zip` |
| Checksum downloads | 3 | `download_count` of `SHA256SUMS.txt` |
| CI or automated tests | None | No workflow files |

Release data:

- tag `v0.1.0` → commit `2275b260123f9b815b1c95776caa9beda6812c18`
- ZIP SHA-256 `C415E9C0A5C6E7B13F8AC3847B0A723F624015F6A3EE26B1476D96E3EFB83589`
- ZIP size 67,464,866 bytes
- packaged `dist/app.asar` SHA-256
  `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1`

## How to read these numbers

- A download is an HTTP download event counted by GitHub. It is not a unique user, an
  active installation or a successful setup. Mirrors, CI, virus scanners and repeated
  downloads inflate it.
- Stars, forks and watchers measure attention, not usage.
- Contributors counts accounts with commits on the default branch. Documentation and
  issue reports are contributions too, but do not appear there.
- Zero issues can mean stability, low adoption or people not reporting. It is not a
  quality score.
- No claim is made about installs, retention, session counts, folders created or
  crashes. Measuring those would require telemetry, which this project deliberately
  does not add.

## Update procedure

Refresh this file at each release, or at least quarterly:

1. Open the repository page and record stars, forks and watchers.
2. Record open issues and contributors from their tabs.
3. Open the latest release and read each asset's download count.
4. Update the release tag, commit, checksums and date.
5. Commit with `docs: refresh project statistics`.

Optionally, with an authenticated GitHub CLI:

```powershell
gh api repos/SHIRYLI/opencode-projects
gh api repos/SHIRYLI/opencode-projects/releases/latest --jq '.assets[] | {name, download_count}'
```

Do not present a later snapshot as growth without the date. Do not compare downloads
across releases as if they were users.

## Why no badges for stars or downloads

The README uses static release, license, platform, compatibility and total-download
badges. Live popularity badges are intentionally omitted: at this scale they add visual
noise and reward vanity metrics. Download counts remain available on the release page.
