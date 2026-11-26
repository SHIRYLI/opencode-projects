# Third-Party Notices

## OpenCode Desktop

This project is an unofficial modification of the OpenCode Desktop user interface.

- Project: OpenCode
- Source: <https://github.com/anomalyco/opencode>
- Version used as the base: **2.4.2** (tag `v2.4.2`, commit `fc31a485317970bcf6be7b431a9830aaef875731`)
- License: MIT, Copyright (c) 2025 opencode

The MIT license text is reproduced in [LICENSE](LICENSE).

The release artifact `app.asar` is a modified build of the OpenCode Desktop 2.4.2
archive. Only the `out/renderer` directory differs; every other file, including
`out/main`, `out/preload` and the native payload in `app.asar.unpacked`, is
byte-identical to the upstream 2.4.2 distribution. The upstream copyright notice and
permission notice are preserved in this repository and in the release archive.

OpenCode Desktop itself and its bundled third-party dependencies (including Electron,
Chromium, Node.js modules and native libraries) are **not** redistributed by this
project as a standalone product. The `app.asar` is installed into an existing,
legitimately obtained OpenCode Desktop 2.4.2 installation. Licenses for those
components are provided by the OpenCode Desktop distribution and its dependencies.

## Modifications

The files under `src/` and the patch under `patch/` are the modifications made by
CODELITH TECHNOLOGIES and are licensed under the MIT license in [LICENSE](LICENSE).

## No additional components

This project adds no runtime dependencies, no telemetry, no network services and no
additional third-party libraries. The build scripts require Bun and the
`@electron/asar` CLI, which are used only at build time and are not distributed in the
release artifact.

## Trademarks

OpenCode and the OpenCode logo are the property of their respective owners. This
project is not affiliated with, endorsed by, or sponsored by the OpenCode team.
