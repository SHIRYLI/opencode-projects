# Archived v0.1.x tooling

This folder keeps the v0.1.x patched-`app.asar` artifacts for history:

- `patch/` — the upstream `git am` patch for OpenCode Desktop 2.4.2;
- `src/` — the four modified renderer source files;
- `scripts/` — `apply.ps1`, `build.ps1`, `install-after-exit.ps1`, `restore.ps1`,
  `package-release.ps1`, `verify.mjs`;
- `docs/screenshots/` — screenshots of the old renderer modification.

**They are not used by OpenCode Projects v0.2.0 and must not be applied to OpenCode
Desktop 2.6.x.** The old scripts replace `resources\app.asar` of OpenCode Desktop 2.4.2;
v0.2.0 is a plugin loaded from `<data>\plugins\opencode-projects\` and needs an official
OpenCode Desktop 2.6.x installation.

v0.2.0 can import folders from a v0.1.x profile without these files; see
[`../../docs/MIGRATION-v0.1.md`](../../docs/MIGRATION-v0.1.md). Do not restore a 2.4.2
`app.asar` backup over a newer OpenCode version. The historical provenance of the old
releases is recorded in [`../../docs/REPRODUCIBILITY.md`](../../docs/REPRODUCIBILITY.md).
