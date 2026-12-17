# Support

OpenCode Projects is an independent, community-developed plugin maintained by CODELITH
TECHNOLOGIES. It is not affiliated with, endorsed by, or officially supported by the
OpenCode development team. Support is best effort and happens in this repository's
issue tracker.

## Where to ask

| Need | Where |
| --- | --- |
| Bug in a supported setup | [Bug report](https://github.com/SHIRYLI/opencode-projects/issues/new?template=bug_report.yml) |
| Installer, plugin approval or rollback problem | [Installation problem](https://github.com/SHIRYLI/opencode-projects/issues/new?template=installation_problem.yml) |
| Another OpenCode version | [Compatibility request](https://github.com/SHIRYLI/opencode-projects/issues/new?template=compatibility_request.yml) |
| Feature idea | [Feature request](https://github.com/SHIRYLI/opencode-projects/issues/new?template=feature_request.yml) |
| Vulnerability | [SECURITY.md](SECURITY.md) — private report only |

There is no official chat, Discord or Telegram support channel for OpenCode Projects.
The OpenCode community channels belong to the upstream project; do not ask its
maintainers to support this plugin there.

## Before posting

1. Read [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md). Only OpenCode Desktop 2.6.1 with
   Plugin API contract `1.21` is runtime-tested and claimed supported: Windows 11 x64
   tested, installer scripts target Windows 10/11 x64. Other versions, including 2.6.3,
   are not claimed supported until runtime-tested.
2. Search open and closed issues.
3. Reproduce once from a clean launch.
4. Collect the details below.
5. Remove personal data.

## What to include

- OpenCode Projects release and how it was installed (`install.ps1`, manual copy,
  `--plugin-dir`);
- exact OpenCode Desktop version and the plugin `contract` value;
- Windows version and architecture;
- PowerShell and Node.js versions, if the installer was used;
- the exact console output, not a paraphrase;
- steps to reproduce and what you expected;
- whether the plugin is listed and enabled in Settings → Extensions → Plugins (or the
  output of `opencode-desktop.exe --plugin-index`, with personal paths cropped);
- for v0.1.x upgrades: whether the **Projects imported** toast appeared and its counts
  (folders / moved sessions / missing kept), never the generated `legacy-data.js`;
- cropped screenshots if the problem is visual.

## What not to include

- API keys, tokens, cookies, `.env` files or `opencode.json`;
- session databases, `drafts.sqlite`, `opencode.db`, `opencode.sqlite`;
- the generated `legacy-data.js` (it contains local folder names and session IDs);
- prompts, chat transcripts or project source;
- full user directory listings with personal names;
- other people's data or screenshots of their machines.

If a log contains a personal path, replace the user name with `<user>`.

## Rollback

If OpenCode still launches, the fastest recovery is:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1
```

Close OpenCode completely first. The installer keeps the previous plugin copy under
`%APPDATA%\rune-opencode.stable\plugin-backups\`, and `uninstall.ps1 -RestoreBackup
<path>` restores one. OpenCode itself is not modified, so removing the plugin folder
always returns the stock interface and stock sidebar. If an old v0.1.x patched
`app.asar` is still present in OpenCode, reinstall OpenCode Desktop 2.6.1 from the
official source; do not apply a 2.4.2 `app.asar` backup to 2.6.1.

## Response expectations

- Reports are usually reviewed within a few days, but no deadline is promised.
- Issues labeled `needs information` are closed after 30 days without a reply.
- Unsupported-version reports are labeled `compatibility` and kept for the next
  upstream update.
- There is no paid support, remote session or priority queue.
