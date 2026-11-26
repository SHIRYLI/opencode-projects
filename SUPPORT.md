# Support

OpenCode Projects is maintained by one person as an unofficial modification. Support is
best effort and happens in this repository's issue tracker.

## Where to ask

| Need | Where |
| --- | --- |
| Bug in a supported setup | [Bug report](https://github.com/SHIRYLI/opencode-projects/issues/new?template=bug_report.yml) |
| Installer or rollback failure | [Installation problem](https://github.com/SHIRYLI/opencode-projects/issues/new?template=installation_problem.yml) |
| Another OpenCode version | [Compatibility request](https://github.com/SHIRYLI/opencode-projects/issues/new?template=compatibility_request.yml) |
| Feature idea | [Feature request](https://github.com/SHIRYLI/opencode-projects/issues/new?template=feature_request.yml) |
| Vulnerability | [SECURITY.md](SECURITY.md) вЂ” private report only |

There is no official chat, Discord or Telegram support channel for OpenCode Projects.
The OpenCode community channels belong to the upstream project; do not ask its
maintainers to support this modification there.

## Before posting

1. Read [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md). Only OpenCode Desktop 2.4.2 on
   Windows 10/11 x64 is supported.
2. Search open and closed issues.
3. Reproduce once from a clean launch.
4. Collect the details below.
5. Remove personal data.

## What to include

- OpenCode Projects release and how it was installed;
- exact OpenCode Desktop version;
- Windows version and architecture;
- PowerShell version;
- the exact console output, not a paraphrase;
- steps to reproduce and what you expected;
- whether the modification worked before, and what changed;
- whether the backup file `resources\app.asar.backup-2.4.2-original` exists;
- cropped screenshots if the problem is visual.

## What not to include

- API keys, tokens, cookies, `.env` files;
- session databases, prompts, chat transcripts or project source;
- full user directory listings with personal names;
- other people's data or screenshots of their machines.

If a log contains a personal path, replace the user name with `<user>`.

## Rollback

If OpenCode still launches, the fastest recovery is documented in the README:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\restore.ps1
```

Close OpenCode completely first. If OpenCode does not launch, restore
`resources\app.asar.backup-2.4.2-original` to `resources\app.asar` manually, or reinstall
OpenCode Desktop 2.4.2 from the official source. Do not run the v0.1.1 rollback script
against a different OpenCode version.

## Response expectations

- Reports are usually reviewed within a few days, but no deadline is promised.
- Issues labeled `needs information` are closed after 30 days without a reply.
- Unsupported-version reports are labeled `compatibility` and kept for the next
  upstream update.
- There is no paid support, remote session or priority queue.
