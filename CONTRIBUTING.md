# Contributing

OpenCode Projects is a focused OpenCode Desktop plugin. Small, verifiable changes are
preferred over broad rewrites.

## Before opening an issue

- Read [SUPPORT.md](SUPPORT.md) and [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).
- Confirm the setup is supported: OpenCode Desktop **2.6.1** (Plugin API contract
  `1.21`, runtime-tested), Windows 11 **x64** tested (Windows 10/11 **x64** supported by
  the installer scripts), OpenCode Projects **v0.2.0**.
- Search existing issues. Duplicates are closed with a link.
- Use the matching issue form. Blank issues are disabled so that reports include the
  details needed to reproduce them.

Issues may be written in English or Russian. Keep one problem per issue.

## What is in scope

- The plugin: sidebar section, folder actions, session assignment, persistence,
  localization.
- Installer, uninstaller, migration script and rollback behavior.
- Verification, packaging, reproducibility and documentation.
- Compatibility with a newer OpenCode Desktop release or plugin contract.

Out of scope:

- OpenCode itself, its plugin host, CLI, web app and upstream bugs. Report those to
  [anomalyco/opencode](https://github.com/anomalyco/opencode).
- Requests to change OpenCode's database tables, session history, working directories
  or native sidebar groups.
- Cracked builds, modified OpenCode installations, or help bypassing trust prompts and
  other security controls.
- Feature requests that only make sense as an upstream change.

## Pull requests

1. Open an issue first for anything larger than a typo or documentation fix.
2. Branch from `main`. Do not rewrite published tags or release assets.
3. Keep the change focused. Do not reformat unrelated files.
4. Update code, tests and the affected documentation together.
5. Run the checks below and paste the commands and results in the pull request.
6. Describe user-visible behavior, compatibility impact and rollback impact.

Pull requests that add telemetry, network calls, analytics, auto-update behavior,
privileged capabilities or obfuscated code are rejected.

### Plugin changes

- Use only the public Plugin API documented by upstream for contract `1.21` in
  `packages/desktop/crates/opencode-plugin-spec/docs/api.md`.
- Keep the requested capability list empty. If a change seems to need a capability,
  discuss it in an issue first.
- Keep all user-facing strings in both `plugin/opencode-projects/locales/en.json` and
  `ru.json`, with matching `{{placeholders}}`.
- Keep pure data logic in `plugin/opencode-projects/lib.js` so it can be unit-tested
  under Node.js.
- Do not write to OpenCode's `drafts.sqlite`, `opencode.db`, `opencode.sqlite` tables
  other than the plugin's own Store keys, or create native navigation groups.
- Never commit real folder names, session IDs, `legacy-data.js` output, databases or
  screenshots made with personal data. `plugin/opencode-projects/legacy-data.js` must
  stay an empty stub.

### Verification

Requirements: Node.js 22.5+ (for `node:sqlite`), PowerShell 5.1+ for the scripts.

```powershell
node --test tests/
node scripts\verify.mjs
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\package-release.ps1
```

A pull request that changes the plugin or installer should report:

- `node --test tests/` passes (add tests for logic changes);
- `node scripts\verify.mjs` passes all checks;
- the affected flows were exercised in OpenCode Desktop 2.6.1 (installed plugin with
  trust approval, or `--plugin-dir` against an isolated profile / `RUNE_DIRS_ROOT`);
- persistence across a restart, the v0.1.x import (if touched) and uninstall/rollback
  were checked on an isolated profile;
- no personal data, secrets or generated migration files are included.

For a newer OpenCode Desktop base, follow [docs/UPSTREAM-UPDATES.md](docs/UPSTREAM-UPDATES.md).

### Commits

Use a short imperative subject with a scope, for example:

```text
fix(plugin): keep folder assignment after restart
docs: correct rollback checksum note
```

Keep generated output out of commits. Do not commit `release/`, `install-state.json`,
`node_modules/`, databases, logs, `legacy-data.js` migration output or screenshots
containing personal data.

## Style

- Plain CommonJS for the plugin (`require`, `module.exports`), no build step.
- Follow the existing JavaScript and PowerShell style around the change.
- Preserve the stock OpenCode look: use `ui.*` primitives and host menus/dialogs; no
  custom colors, fonts or icon sets.
- Comments explain why, not what.
- Avoid new dependencies unless the benefit is concrete and the license is compatible.

## Review and response

This is a single-maintainer project. Reviews and releases are best effort; no response
time is guaranteed. Incomplete reports may be labeled `needs information` and closed
after 30 days without a reply.

## License

Contributions are accepted under the MIT license in [LICENSE](LICENSE). By opening a
pull request you confirm that you have the right to submit the code under that license.
