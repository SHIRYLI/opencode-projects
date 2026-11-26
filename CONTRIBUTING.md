# Contributing

OpenCode Projects is a narrow interface modification for one OpenCode Desktop build. Small,
verifiable changes are preferred over broad rewrites.

## Before opening an issue

- Read [SUPPORT.md](SUPPORT.md) and [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).
- Confirm the setup is supported: OpenCode Desktop **2.4.2**, Windows 10/11 **x64**,
  OpenCode Projects **v0.1.1**.
- Search existing issues. Duplicates are closed with a link.
- Use the matching issue form. Blank issues are disabled so that reports include the
  details needed to reproduce them.

Issues may be written in English or Russian. Keep one problem per issue.

## What is in scope

- The renderer modification: Projects section, folder actions, session assignment,
  persistence and localization.
- Installer, apply and rollback scripts, including version and checksum validation.
- Build and release tooling, reproducibility and documentation.
- Compatibility with a newer OpenCode Desktop release.

Out of scope:

- OpenCode itself, its CLI, its web app and upstream bugs. Report those to
  [anomalyco/opencode](https://github.com/anomalyco/opencode).
- Requests to change the OpenCode database, session history or working directories.
- Cracked builds, modified OpenCode installations, or help bypassing security controls.
- Feature requests that only make sense as an upstream change.

## Pull requests

1. Open an issue first for anything larger than a typo or documentation fix.
2. Branch from `main`. Do not rewrite published tags or release assets.
3. Keep the change focused. Do not reformat unrelated files.
4. Update the patch and the affected documentation together.
5. Run the checks below and paste the commands and results in the pull request.
6. Describe user-visible behavior, compatibility impact and rollback impact.

Pull requests that add telemetry, network calls, analytics, auto-update behavior or
obfuscated code are rejected.

### Patch changes

The published `patch/0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch`
must apply to a clean upstream checkout:

```powershell
git clone https://github.com/anomalyco/opencode.git upstream
git -C upstream checkout v2.4.2
git -C upstream am .\patch\0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch
```

For a newer upstream base, generate a new patch against the exact tag and keep the
commit message format. See [docs/UPSTREAM-UPDATES.md](docs/UPSTREAM-UPDATES.md).

### Build and verification

The build needs Bun, the `@electron/asar` CLI and a pristine OpenCode Desktop 2.4.2
installation. It never writes into that installation.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1 `
  -Repo <path-to-patched-upstream> `
  -InstallDir <path-to-pristine-opencode> `
  -OutDir .\dist
```

A pull request that changes the renderer must report:

- patch applies to a clean `v2.4.2` checkout;
- `scripts/verify.mjs` reports zero differences outside the replaced renderer;
- `out/main`, `out/preload` and `app.asar.unpacked` are unchanged;
- install, restart, folder persistence and rollback were exercised on an isolated
  OpenCode profile;
- the resulting `app.asar` SHA-256 and size.

Bit-identical rebuilds are not guaranteed: Vite can embed different asset placeholder
IDs in source maps. All executable renderer files must still match. This is documented
in [docs/REPRODUCIBILITY.md](docs/REPRODUCIBILITY.md).

### Commits

Use a short imperative subject with a scope, for example:

```text
fix(app): keep folder assignment after restart
docs: correct rollback checksum note
```

Keep generated build output out of commits. Do not commit `dist/`, `node_modules/`,
databases, logs or screenshots containing personal data.

## Style

- Follow the existing TypeScript, Solid and PowerShell style around the change.
- Keep user-facing strings in both `en.ts` and `ru.ts`.
- Preserve the stock OpenCode look: no new colors, fonts or icon sets.
- Comments explain why, not what.
- Avoid new dependencies unless the benefit is concrete and the license is compatible.

## Review and response

This is a single-maintainer project. Reviews and releases are best effort; no response
time is guaranteed. Incomplete reports may be labeled `needs information` and closed
after 30 days without a reply.

## License

Contributions are accepted under the MIT license in [LICENSE](LICENSE). By opening a
pull request you confirm that you have the right to submit the code under that license.
