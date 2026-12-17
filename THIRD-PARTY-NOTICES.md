# Third-Party Notices

## OpenCode Desktop

OpenCode Projects is an independent, community-developed plugin maintained by CODELITH
TECHNOLOGIES. It is not affiliated with, endorsed by, or officially supported by the
OpenCode development team.

- Project: OpenCode
- Source: <https://github.com/anomalyco/opencode>
- Host version used for testing: **OpenCode Desktop 2.6.1** on Windows 11 x64 (Plugin
  API contract `1.21`; the 2.6.3 plugin spec also declares contract `1.21`, but 2.6.3 was
  not runtime-tested and is not claimed supported)
- License: MIT, Copyright (c) 2025 opencode

The MIT license text is reproduced in [LICENSE](LICENSE).

OpenCode Projects v0.2.0 does not contain or redistribute any OpenCode Desktop files.
It is a plugin folder (`plugin.toml`, CommonJS modules and JSON locale files) loaded by
a legitimately obtained OpenCode Desktop installation through its public plugin API.
OpenCode Desktop itself and its bundled third-party dependencies (including Electron,
Chromium, Node.js modules and native libraries) are provided by the OpenCode Desktop
distribution and its dependencies, under their own licenses.

The historical v0.1.x releases were modified `app.asar` builds of OpenCode Desktop
2.4.2; their provenance and upstream base commit
`fc31a485317970bcf6be7b431a9830aaef875731` are recorded in
[docs/REPRODUCIBILITY.md](docs/REPRODUCIBILITY.md), and the old patch/source snapshot is
archived under `legacy/v0.1/` for history only. It is not part of v0.2.0.

## Modifications

The files under `plugin/`, `scripts/`, `tests/`, `docs/` and the root documentation are
the modifications made by CODELITH TECHNOLOGIES and are licensed under the MIT license
in [LICENSE](LICENSE).

## No additional components

This project adds no runtime dependencies, no telemetry, no network services and no
third-party JavaScript libraries. The scripts use Node.js built-in modules only.
PowerShell 5.1+ is used by the Windows installer scripts and is not distributed with
this project.

## Trademarks

OpenCode and the OpenCode logo are the property of their respective owners. OpenCode
Projects is an independent, community-developed plugin maintained by CODELITH
TECHNOLOGIES. It is not affiliated with, endorsed by, or officially supported by the
OpenCode development team.
