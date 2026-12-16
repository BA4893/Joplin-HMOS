# Credits and third-party assets

## Joplin

Joplin is created by Laurent Cozic and its contributors and is distributed
under **AGPL-3.0-or-later**. Upstream:
<https://github.com/laurent22/joplin>.

This HarmonyOS port is an independent project, not an official Joplin release
and not endorsed by the upstream project. No Joplin JavaScript/TypeScript
workspace source tree is currently included; the mobile host carries Joplin's
ported Harmony native bridge, its prebuilt app-mobile JS bundle, and a subset
of its JS assets/fonts. The desktop entry packages a prebuilt Joplin Desktop
3.7.24 application payload and the Joplin-ohos Electron host adaptations. The
Joplin name is used to identify the port and its compatibility target.

The active entries use the official Joplin brandmark for their app icons and
the official Joplin lockup for their main splash screens (blue text on bright
backgrounds, white text on dark backgrounds), following the
[Joplin brand guidelines](https://joplinapp.org/brand/). The brand source SVGs
and rendered resource hashes are recorded in
[third_party/JoplinBrand/README.md](../third_party/JoplinBrand/README.md). The
archived native prototype retains its neutral placeholder art. The prebuilt
Joplin Desktop application payload retains Joplin's own in-app icons and
branding.

## Reference captures and archived prototype

- The Joplin desktop target images
  (`docs/reference-joplin-desktop.png` and
  `docs/reference-joplin-desktop-windows.jpg`) were supplied by the requester
  as visual references. They are not runtime captures of this build. The
  Windows capture includes the upstream titlebar icon for comparison only.
- The earlier fully native ArkUI prototype is preserved under
  `prototype/native-arkui/`. Its Material Symbols outline icons, demo poster
  crops, asset sources and third-party notices are documented in
  [`prototype/native-arkui/docs/CREDITS.md`](../prototype/native-arkui/docs/CREDITS.md).
- The Material Symbols license text remains at
  [`third_party/MaterialIcons-LICENSE.txt`](../third_party/MaterialIcons-LICENSE.txt)
  for the archived prototype assets.

The reference captures and archived prototype are reference/history material;
they are not part of the signed production package unless explicitly added in a
later phase.

## License of this port

The first-party source in this repository is licensed under
**AGPL-3.0-or-later**; see [`LICENSE`](../LICENSE). Components derived from
upstream projects, including the `web_engine` Electron adapter HAR, retain
their upstream licenses and notices as listed in this document. Redistributed
builds must include the corresponding source and notices, preserve the
upstream Joplin attribution, and meet the license requirements of the packaged
Electron runtime and Joplin Desktop payload as well as the RNOH components.

## RNOH and React Native runtime (Phase 2 spike)

The current mobile spike adds the React Native for OpenHarmony runtime:

- `@rnoh/react-native-openharmony` / `@react-native-oh/react-native-harmony`
  **0.82.30** — MIT, Copyright (c) 2024 Huawei Technologies Co., Ltd.
- The RNOH package and its built artifacts include React Native, Hermes,
  Yoga, Folly, Boost, glog, double-conversion and other third-party
  components. Their notices are preserved in:
  - [RNOH-LICENSE.txt](../third_party/RNOH-LICENSE.txt)
  - [RNOH-LICENSE-Meta.txt](../third_party/RNOH-LICENSE-Meta.txt)
  - [RNOH-NOTICE.md](../third_party/RNOH-NOTICE.md)
- `@ppd/ffrt` **1.1.5** — Apache-2.0, license preserved in
  [FFRT-LICENSE.txt](../third_party/FFRT-LICENSE.txt).

The matching React Native 0.82.1 JavaScript dependencies are installed under
`mobile-rn/node_modules/` and keep their own license files there. Any signed
release HAP built from this tree must carry the notices for the native
libraries it packages.

The RN bundle currently selected by the host is Joplin's imported app-mobile
bundle; the minimal React Native hello bundle remains a compile-time fallback.

## Native RNOH packages

The mobile host ports 15 `@react-native-ohos` native packages at the versions
used by the reference Joplin port. Their HARs, package licenses and SHA-256
hashes are listed in
[`mobile-entry/local-har/README.md`](../mobile-entry/local-har/README.md).
The packages use MIT, ISC and Apache-2.0 licenses; each HAR/npm package
retains its own license files. Their C++ and ArkTS code is compiled into the
mobile HAP, so those notices must be included in a distributed build.

## Imported Joplin app-mobile JavaScript

The prebuilt Joplin app-mobile Harmony bundle and `index.harmony.js` in
`mobile-rn/joplin/` come from the community
[`OpenHarmonyPCDeveloper/ohos_joplin`](https://atomgit.com/OpenHarmonyPCDeveloper/ohos_joplin)
port (Joplin app-mobile 3.7.0 / React Native 0.81.6), fetched 2026-12-15.
Joplin is AGPL-3.0-or-later. The full matching Joplin workspace source tree is
not yet included in this repository; any distributed build that uses this
bundle must satisfy the AGPL source-offer requirement for Joplin and its
third-party components, in addition to the RNOH/FFrt notices above.

The staged copy is modified by `mobile-rn/scripts/syncJoplinBundle.js` to
apply responsive phone/tablet layout tiers, restore preset-note titles in the
expanded tier, work around an RNOH note-title measurement defect, and
synchronize Joplin's active theme and `Preferred light theme` with the mobile
host's system color mode; the title-clipping diagnosis is also documented in
the community port's merge request #2 (see
[mobile-rn/joplin/README.md](../mobile-rn/joplin/README.md)). The imported
original remains in `mobile-rn/joplin/bundle.harmony.js` with its original
SHA-256.

## Ported Joplin native bridge

The `JoplinHarmonyPackage`, `JoplinHarmonyModule`,
`JoplinHarmonyTextPromptService`, `JoplinHarmonyTextPromptHost`,
`JoplinHarmonyTurboModule` and supporting C++ package/provider files under
`mobile-entry` were ported from the same community `ohos_joplin` repository
(AGPL-3.0-or-later), with attribution headers added to the ArkTS files and
adaptations for this host.

The Joplin icon fonts and rawfile assets under `mobile-rn/joplin/fonts/` and
`mobile-rn/joplin/assets/`, also fetched from the community repository, retain
their upstream licenses.

## Desktop Electron runtime and Joplin Desktop payload

The desktop entry and `web_engine` HAR package:

- the HarmonyOS-adapted Electron runtime template from
  [electerm-harmony v0.0.1](https://github.com/electerm/electerm-harmony/releases/tag/v0.0.1)
  (`electron40_hap_electron_v40.0.0_20260629.tar.gz`, SHA-256
  `2aa90f983ac699be4389b66e10775094b9a5c4da99dc193a3ad213abe7c8c8a5`,
  measured Electron 40.1.0 / Chromium 144 / Node 24.11.1 / ABI 143), with the
  host/adapter source associated with
  [CPF-Electron/Electron](https://atomgit.com/CPF-Electron/Electron). The Electron
  license text is preserved as
  [`third_party/Electron-LICENSE.txt`](../third_party/Electron-LICENSE.txt);
- the Joplin Desktop 3.7.24 executable application payload and 98 AArch64
  native libraries/addons from the
  [ohos-electron/Joplin-ohos](https://atomgit.com/ohos-electron/Joplin-ohos)
  v3.7.24-ohos-dev.8 release (HAP SHA-256
  `0df36a99c5fcf6599cb9383e1ac3bef5a4392b6cc18547ef1157db2d4c677bf6`), based on
  Joplin v3.7.24 commit `20301fdae662c52eae22ba6b2f008e83a00fd5bf`.
- Joplin-ohos host integration for Markdown/open-file URI staging,
  `joplin://` links and minimized-window activation. The reference port's
  floating PasteButton overlay was removed in this project.
- A HarmonyOS host-to-Joplin color-mode bridge: `JoplinSystemTheme.ets`
  publishes the system mode to a state file and
  `resources/app/ohos-system-theme.cjs` supplies it to Joplin's main bridge
  and to Electron's `nativeTheme.themeSource` for native menus, and updates
  BrowserWindow backgrounds for the native menu strip, because Electron's
  OS-theme propagation did not switch the signed device build.
- A HarmonyOS-specific patch to the packaged Joplin Desktop renderer
  (`resources/app/main-html.bundle.js`) makes `Preferred light theme` follow
  the system while automatic theme switching is enabled and refreshes the open
  Appearance screen. The corresponding
  modification is recorded in
  [`third_party/Joplin-ohos-PROVENANCE.md`](../third_party/Joplin-ohos-PROVENANCE.md)
  and applied by [`tools/patch_joplin_desktop_theme.py`](../tools/patch_joplin_desktop_theme.py).
- A local system-tray adaptation hides Joplin's own duplicate `Quit`, and the
  host's status-bar adapter omits hidden and title-less menu items, including
  Joplin's separator. HarmonyOS's system separator and system-managed `Quit`
  remain, and that Quit cannot be removed from app code. The payload patch is
  applied by
  [`tools/patch_joplin_desktop_tray.py`](../tools/patch_joplin_desktop_tray.py)
  and recorded in
  [`third_party/Joplin-ohos-PROVENANCE.md`](../third_party/Joplin-ohos-PROVENANCE.md).
- The desktop entry's `AbilityStage` overrides the application-level pre-close
  callback to publish a local quit-request marker and return `CANCEL`; the
  Electron main-process adapter then calls Joplin's own wrapper `quit()`, so
  Joplin exits itself instead of being force-terminated. An earlier
  forced-termination version was reported to crash Joplin and was removed. The
  marker publisher is
  [`JoplinQuitSignal.ets`](../desktop-entry/src/main/ets/utils/JoplinQuitSignal.ets).

The payload retains its own `LICENSE` and third-party package licenses under
`web-engine/src/main/resources/resfile/resources/app/`. The full matching
Joplin workspace source tree and the exact host build recipes are available
from the upstream projects referenced in
[`third_party/Joplin-ohos-PROVENANCE.md`](../third_party/Joplin-ohos-PROVENANCE.md);
any distributed desktop build must satisfy those AGPL and third-party source
and notice requirements. This workspace's source tree is not a substitute for
the upstream source offer.
