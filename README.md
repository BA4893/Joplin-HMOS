# Joplin for HarmonyOS — two-entry Electron + RNOH port

[![License: AGPL-3.0-or-later](https://img.shields.io/badge/license-AGPL--3.0--or--later-blue.svg)](LICENSE)

Repository: <https://github.com/BA4893/Joplin-HMOS>

The HarmonyOS project has **one AppScope identity** and **two device-specific
entry modules**, plus an Electron runtime HAR and a shared host HAR:

| Directory | Module id | Type | `deviceTypes` | Main UIAbility |
| --- | --- | --- | --- | --- |
| `desktop-entry/` | `desktop_entry` | entry HAP | `2in1` | `EntryAbility` |
| `web-engine/` | `web_engine` | HAR | `2in1` | none |
| `mobile-entry/` | `mobile_entry` | entry HAP | `phone`, `tablet` | `RnohEntryAbility` |
| `common/` | `common` | HAR | `phone`, `tablet`, `2in1` | none |

The desktop entry now hosts the **Joplin Desktop 3.7.24** application in the
HarmonyOS-adapted Electron 40.1.0 runtime. Its main window chain is
`EntryAbility` → `WebAbility` → `pages/Index` → `WebWindow` → `XComponent`
(`SURFACE`, `libraryname: adapter`) → `libadapter.so`/`libelectron.so` →
Electron's `main-ohos.cjs` → Joplin Desktop. The reusable Electron host,
native adapters and runtime resources live in the `web_engine` HAR.

The mobile entry is now a full RNOH host for **Joplin's prebuilt app-mobile
Harmony bundle** (React Native 0.81.6 bundle on RNOH 0.82.30). It has the
essential RNOH native packages, the `JoplinHarmony` native bridge, prompt UI,
icon fonts/assets and the Joplin manifest permissions wired in.
`MobileAppConfig.useJoplinApp` is **true**, so the Joplin bundle is the active
RN app. The first signed Joplin run reached the Joplin UI on device. It
exposed a layout defect from the community prebuilt bundle (every Harmony
target treated as a desktop, leaving a fixed sidebar over the notes), so
`npm run sync:joplin` now applies a deterministic responsive-layout patch:
phones use the standard gesture drawer, while larger windows enable the
existing two- and three-pane tablet layouts. The mobile title/padding fix is
retained across all tiers. The expanded tablet/foldable tier no longer hides
the titles of numbered preset notes; that rule now matches the phone. This
responsive HAP awaits its signed device run.

> **RNOH surface note:** the earlier plan said “XComponent + RNOH”. Current
> RNOH uses `RNSurface`/`ContentSlot`; the legacy `XComponent` NODE surface
> was retired upstream. See [docs/RNOH_SPIKE.md](docs/RNOH_SPIKE.md). The
> Electron desktop entry still uses an `XComponent` surface.

The fully native ArkUI prototype from the earlier design work is archived
under [`prototype/native-arkui/`](prototype/native-arkui/) and is not part of
the active build.

## Screenshots

### React Native mobile entry (phone)

<img src="docs/screenshots/joplin-mobile-react-native.jpg" width="320" alt="Joplin running the React Native mobile entry on a HarmonyOS phone">

### Electron desktop entry (2-in-1)

<img src="docs/screenshots/joplin-desktop-electron.jpg" width="800" alt="Joplin running the Electron desktop entry on a HarmonyOS 2-in-1">

## Current state

- Two `entry` modules with disjoint device types and their runtime HARs
  coexist under `com.appfactory.joplin`.
- `desktop_entry`:
  - hosts the HarmonyOS Electron 40.1.0 runtime from the locked runtime
    template, renamed from the runtime's generic `electron` module;
  - renders the main window through the `web_engine` XComponent surface;
  - packages the Joplin Desktop 3.7.24 application payload (`main-ohos.cjs`),
    Electron resources and 98 AArch64 native libraries/addons from the
    community Joplin-ohos release;
  - carries the Joplin-specific host adaptations for Markdown/open-file URI
    staging, `joplin://` deep links and minimized window reactivation. The
    reference port's floating PasteButton overlay is not included; only the
    Electron content is drawn in the window;
  - follows HarmonyOS light/dark mode. Electron's OS-theme propagation did not
    reach Joplin in the signed device build, so the host publishes the active
    color mode to a state file read by a small Joplin main-process adapter.
    The adapter feeds Joplin's automatic theme, sets Electron's native theme
    for the native menu bar and popup menus, and updates the Joplin window
    background so the menu strip follows the same mode. While automatic theme
    switching is on, the packaged Joplin renderer keeps `Preferred light theme`
    aligned with the system (`Dark` when dark mode is on, `Light` when it is
    off) and refreshes the open Appearance screen when the mode changes;
  - hides Joplin's own duplicate tray `Quit` because HarmonyOS adds a
    system-managed `Quit` to the tray menu; the host also omits title-less
    entries, so Joplin's separator is no longer forwarded as an empty middle
    item—`Open Joplin` and the platform's separator and `Quit` remain;
  - routes the platform-managed tray `Quit` into Joplin's own quit flow: on the
    HarmonyOS pre-close the Joplin ability stage writes a local quit-request
    marker and returns `CANCEL`; the Electron main-process bridge consumes the
    marker and calls Joplin's main-process `quit()`, so Joplin closes itself
    and is not force-terminated mid-shutdown;
  - exposes only the minimal permission set (`INTERNET`,
    `GET_NETWORK_INFO`, `PREPARE_APP_TERMINATE`).
- `mobile_entry`:
  - hosts RNOH 0.82.30/Hermes with `RNAbility` and `RNApp`;
  - registers the essential native packages: clipboard, netinfo,
    device-info, document-picker, file-viewer, image-picker, in-app browser,
    localize, permissions, safe-area, share, SQLite storage, SVG, webview and
    zip-archive;
  - compiles the `JoplinHarmonyPackage`/`JoplinHarmonyModule` bridge and the
    C++ `JoplinHarmony` turbo-module bridge;
  - includes the text-prompt host, icon fonts/assets, and camera/microphone
    manifest permissions from the reference port;
  - follows the HarmonyOS light/dark setting through a host bridge: the host
    publishes the current system color mode through
    `JoplinHarmony.getSystemColorMode`, and the packaged Joplin mobile JS
    updates its active theme and `Preferred light theme` when the automatic
    theme setting is enabled; light and dark color resources style the launch
    window, RN root surface and native text prompt;
  - carries both the Joplin and hello JS bundles; Joplin is selected.
  - applies width-based responsive tiers to the packaged Joplin JS:
    compact phones use the standard gesture drawer, medium windows use note
    list + note, and expanded windows use the three-column tablet layout.
    The shortest-side guard keeps phone landscape in the compact layout.
  - applies a note-title-row padding and row-layout workaround for the RNOH
    text measurement.
  - removes the layout-dependent duplicate-title suppression for numbered
    preset notes, so their title row is retained on tablet/foldable expanded
    widths as well as on phones.
- The current unsigned mobile HAP is **92,626,827 bytes** and packages all
  RNOH/Hermes and native-package libraries plus the Joplin bundle, assets,
  fonts, light/dark host color resources, the host color-mode bridge, the
  static **New note**/**New to-do** launcher shortcuts and their action queue,
  and the official Joplin brandmark app icon and light/dark splash lockups.
- The current unsigned desktop HAP is **661,922,142 bytes** and packages the
  Electron runtime, 98 native libraries, Electron resources and the Joplin
  Desktop application payload, plus the official Joplin brandmark app icon and
  light/dark splash lockups.
- The static checker reports **0 errors and 0 warnings** for the first-party
  ArkTS; the 148 desktop/web-engine `.ets` files are skipped because Hvigor is
  their compile authority.
- The checker also verifies that the packaged Joplin Desktop renderer carries
  the HarmonyOS theme-preference and tray-Quit patch markers, and that the
  HarmonyOS status-bar adapter skips hidden and title-less menu items,
  including separators. The local payload patches are applied by
  `tools/patch_joplin_desktop_theme.py` and
  `tools/patch_joplin_desktop_tray.py`. It also verifies that the Joplin ability
  stage publishes a quit request and returns `CANCEL` rather than
  force-terminating Electron during a dock/system-tray Quit, and that the
  Electron bridge consumes that request through Joplin's own quit method.
  It also verifies the mobile host's system color-mode bridge, light/dark color
  resources, resource-driven native prompt and root surface, and the patched
  Joplin auto-theme and settings-screen refresh hooks. It also verifies the
  mobile static shortcut profile, labels, launch metadata, native shortcut
  queue and generated-bundle quick-action hook.

Responsive layout tiers use the RN window size:

| Tier | Condition | Layout |
| --- | --- | --- |
| Compact | width < 769 vp or shortest side < 600 vp | Mobile single pane + gesture drawer |
| Medium | width 769–1024 vp, shortest side ≥ 600 vp | Note list + note detail; mobile drawer/hamburger |
| Expanded | width ≥ 1025 vp, shortest side ≥ 600 vp | Sidebar + note list + note detail |

The Phase 1 skeleton and its combined `.app` packaging were verified earlier.
The earlier signed runs and captures are retained under [docs/validation](docs/validation/).

## Source layout

```text
mobile-rn/                         React Native 0.82.1 spike project
  App.tsx, app.json, index.js      hello bundle + JoplinHarmony smoke check
  package.json                     also carries the @react-native-ohos native packages
  joplin/                          Joplin index.harmony.js + prebuilt bundle
                                   + Joplin fonts/assets + provenance README
  scripts/syncLocalHar.js          restores the oversized RNOH debug HAR after npm install
  scripts/syncJoplinBundle.js      copies Joplin artifacts into rawfile
mobile-entry/
  src/main/ets/entryability/       RnohEntryAbility extends RNAbility
  src/main/ets/pages/Index.ets     RNApp + fonts + prompt host
  src/main/ets/RNPackagesFactory.ets
  src/main/ets/MobileAppConfig.ets useJoplinApp = true
  src/main/ets/rn/                 JoplinHarmony bridge, prompt service/host
  src/main/cpp/                    RNOH CMake, all native packages, Joplin C++
  src/main/resources/rawfile/      both bundles, Joplin assets/fonts
  local-har/                       pinned RNOH, FFrt and 15 native-package HARs
desktop-entry/                     Electron entry HAP for 2in1
  src/main/ets/                    EntryAbility + runtime auxiliary abilities
  src/main/ets/pages/              XComponent/host pages
  libs/arm64-v8a/                  98 Electron/Joplin AArch64 libraries/addons
  src/main/resources/              Joplin labels, Joplin brand icon, manifests
  README.md                        host layout, XComponent chain and build
web-engine/                        Electron/OpenHarmony runtime HAR
  src/main/ets/                    WebWindow (XComponent), adapters, Joplin glue
  src/main/resources/resfile/      Electron resources + Joplin Desktop payload
  oh-package.json5                 inversify/reflect-metadata + libadapter types
  README.md                        runtime HAR layout and host adaptations
tools/patch_joplin_desktop_theme.py
                                   re-applies the desktop theme preference patch
tools/patch_joplin_desktop_tray.py
                                   hides Joplin's own duplicate tray Quit
tools/prepare_prebuilts.py         restores prebuilt inputs larger than GitHub's file limit
third_party/Joplin-ohos-PROVENANCE.md
                                   desktop runtime and payload source records
third_party/JoplinBrand/README.md  official Joplin brandmark/lockup sources and hashes
```

The RN project's package scripts still build the hello bundle into
`mobile-entry`. To refresh the Joplin artifacts:

```bash
cd mobile-rn
npm run sync:joplin
```

The Joplin `index.harmony.js` source is present, but the accompanying Joplin
workspace source needed to regenerate its bundle is not yet in `mobile-rn`.

## Build

The project uses the HarmonyOS Stage model and API 26.0.1.

```bash
export DEVECO_SDK_HOME=<toolchain>/sdk
export NODE_PATH=<directory containing @ohos/hvigor and @ohos/hvigor-ohos-plugin>

(cd mobile-rn && npm install)  # restores the RNOH debug HAR via postinstall
python3 tools/prepare_prebuilts.py
ohpm install --all          # resolves common, web_engine, RNOH, FFrt and native package HARs
hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
hvigor --mode module -p module=mobile_entry -p product=default assembleHap
```

`npm install` in `mobile-rn` installs the pinned React Native and
`@react-native-ohos` sources used by the RNOH native build. Two required
prebuilt inputs exceed GitHub's 100 MB per-file limit and are therefore not
committed:

- `mobile-entry/local-har/react-native-openharmony-0.82.30.har` is restored
  from the pinned RNOH npm package by `npm install` through
  `mobile-rn/scripts/syncLocalHar.js`.
- `desktop-entry/libs/arm64-v8a/libelectron.so` is extracted from the pinned
  HarmonyOS Electron runtime template by `tools/prepare_prebuilts.py`, which
  verifies the archive and file SHA-256 digests.

Signing material is intentionally not stored in the repository. The checked-in
`build-profile.json5` has an empty `signingConfigs` list; configure a signing
profile in DevEco Studio. Local signing-config backups are ignored via
`build-profile*.local.json5` and must not be committed. Unless a local signing
profile is configured, CLI builds produce unsigned HAPs; signed HAPs must be
produced from DevEco Studio with a device profile.

The active module must match the device selected in DevEco Studio.
`desktop_entry` is intentionally limited to `2in1`; `mobile_entry` holds the
phone/tablet runtime. Selecting a phone while `desktop_entry` is the run target
stops at `PreBuild` with error `00303214` (`Required device type: phone`).
For the desktop app, select the 2-in-1 target (for example **This PC**) with the
`desktop_entry` configuration; for a phone or tablet, select `mobile_entry`.
For artifact-only builds without a matching device, use **Build > Build Hap(s)**
or the module CLI commands above. Do not add `phone` to `desktop_entry`: that
would overlap the entry HAP owned by `mobile_entry` and attempt to deploy the
Electron runtime to a phone.

In this sandbox, the initial RNOH dependency install took about 12 minutes,
the first RNOH native compile about 11 minutes, adding the Joplin bridge
triggered another 12-minute native rebuild, and adding the essential native
packages triggered a further ~7-minute native build. Incremental JS-only
rebuilds were much faster. The unsigned artifacts in the workspace were
produced without a local signing profile.

The earlier combined `.app` was verified at Phase 1 but has not been rebuilt
since the RNOH and Electron integrations. The desktop HAP's native-library
collection option is scoped to `desktop_entry`; putting it at product level
would make the mobile HAP gather the Electron libraries as well. See
[desktop-entry/README.md](desktop-entry/README.md).

See [docs/BUILD_VERIFICATION.md](docs/BUILD_VERIFICATION.md) for exact build
results.

## Validation status

| Check | Result |
| --- | --- |
| Both entries compile under one app identity | Verified; current mobile and desktop HAPs compiled through PackageHap |
| Common HAR builds | Verified; `common` remains a project HAR and is declared by `mobile_entry`; the Electron entry now uses the `web_engine` HAR |
| Phase 1 combined `.app` mapping | Verified structurally before RNOH integration |
| RNOH hello runtime | **Passed on This PC** in the earlier signed run; see [capture](docs/validation/2026-12-15-devEco-rnoh-spike-launch.jpg) |
| JoplinHarmony bridge | Compiled with C++/ArkTS package registration; Joplin UI started on device, method-level smoke test pending |
| Essential RNOH packages | Compiled and registered; active HAP includes all native libraries |
| Joplin app-mobile bundle | First signed run **reached the Joplin UI**; responsive HAP awaiting signed re-run |
| Joplin menu layout | Compact layout uses the standard swipe drawer; desktop sidebar is now gated to expanded windows |
| Joplin responsive tiers | Compact/medium/expanded patches applied; signed medium/expanded and fold-transition runs pending |
| Joplin note title row | Pre-patch title was half-hidden under its divider ([capture](docs/validation/2026-12-15-joplin-note-title-clip.png)); mobile fix confirmed by requester and retained across tiers |
| Preset-note titles on tablets | Numbered preset titles were suppressed in expanded mode ([capture](docs/validation/2026-12-15-joplin-tablet-preset-title-missing.png)); layout-dependent condition removed, signed rerun pending |
| Mobile dark mode and status bar | The requester's system-dark test showed the Joplin UI and `Preferred light theme` still light. The current HAP publishes the system color mode from `mobile-entry` through `JoplinHarmony.getSystemColorMode` and patches Joplin's mobile auto-theme so the active theme and `Preferred light theme` switch to Dark in dark mode and Light in light mode; light/dark color resources also style the launch window, RN root surface and native text prompt. Status-bar glyphs are pinned light because Joplin's top bar is dark in both themes; pre-fix black-on-dark capture ([before](docs/validation/2026-12-16-joplin-mobile-statusbar-before.jpg)), signed rerun pending |
| Mobile launcher shortcuts | Static HarmonyOS shortcuts add **New note** and **New to-do** to Joplin's long-press menu. Their `quickAction` Want values are queued by `RnohEntryAbility` and consumed by Joplin's own `newNote` command through the Harmony bundle patch; signed on-device rerun pending |
| Desktop Electron host + Joplin Desktop | Signed desktop HAP **reached the Joplin Desktop UI** on This PC ([capture](docs/validation/2026-12-16-joplin-desktop-entry-launch.jpg), before the host Paste overlay was removed); the requester also confirmed the following host-file theme-bridge build makes Joplin's theme follow HarmonyOS dark mode |
| Desktop dark mode and appearance | The `nativeTheme`-only build did not follow on device, but the requester confirmed that the host-file bridge build makes Joplin's automatic theme and `Preferred light theme` track the system; pre-fix captures: [Joplin options](docs/validation/2026-12-16-joplin-desktop-theme-before.jpg), [system dark mode on](docs/validation/2026-12-16-hos-dark-mode-on.jpg), [off](docs/validation/2026-12-16-hos-dark-mode-off.jpg) |
| Desktop native menu theme | The `nativeTheme.themeSource` build switched menu labels and dropdowns, but the menu strip kept Joplin's creation-time window background, leaving dark tabs on a dark strip in light mode. The current Joplin main adapter also updates every window background (`#fff` light / `#333` dark) on mode changes; signed rerun pending |
| Desktop tray menu | The requester's screenshot showed two `Quit` entries. HarmonyOS appends the bottom `Quit` itself, and its public tray API offers no way to remove it. The current HAP hides Joplin's own upper `Quit` and omits title-less entries, so Joplin's forwarded separator is no longer shown as the blank middle item; `Open Joplin` and the platform separator/`Quit` remain. A follow-up capture showed the platform `Quit` leaving the Electron window open. A first subsequent build let HarmonyOS terminate the app after requesting Electron exit, but the requester reported that Joplin crashed after closing from the taskbar. The current HAP writes a quit-request marker for the Electron main process, which runs Joplin's own quit flow, and cancels the HarmonyOS pre-close so the two shutdown paths do not overlap. Signed rerun pending; confirm the platform `Quit` closes Joplin without a crash |
| Phone/tablet device-type routing | Not validated |

The next step is to sign and run the rebuilt HAP from DevEco Studio and test:
phone layout, medium two-pane layout, expanded three-pane layout (like the
[tablet reference](docs/validation/2026-12-15-joplin-tablet-layout-reference.jpg)),
and fold/unfold transitions. Confirm the menu works in compact/medium, the
title padding still holds, the five numbered preset notes show their bold
title rows on the tablet, and editing across a layout transition does not lose
text. Details and fallback diagnostics are in
[docs/JOPLIN_NATIVE_BRIDGE.md](docs/JOPLIN_NATIVE_BRIDGE.md) and
[docs/RNOH_SPIKE.md](docs/RNOH_SPIKE.md).

Toggle the system light/dark setting while Joplin is running and again after a
restart. Confirm that Joplin's active theme and the open Appearance screen's
`Preferred light theme` switch to Dark with dark mode on and to Light with
dark mode off, that the launch window, RNOH root surface and native text
prompt use the dark palette, and that the status-bar glyphs stay legible
against the dark top bar in both modes. Joplin's "Automatically switch theme
to match system theme" setting must stay on.

Long-press the Joplin icon on phone/tablet and confirm the menu shows
**New note** and **New to-do** above the system **Uninstall**/**Add lock**
actions. Tap each shortcut with Joplin cold, backgrounded and foregrounded,
and confirm that it creates and opens the matching note type.

For the desktop entry, the requester confirmed that the host-file theme bridge
makes Joplin's automatic theme and `Preferred light theme` follow HarmonyOS
dark/light mode. A following signed test showed Electron's menu labels and
dropdown menus switching with the theme, but the menu strip background still
used the window's creation-time color. The current HAP updates every window
background when the host color mode changes, alongside
`nativeTheme.themeSource`. Rebuild, re-sign and run the current source, then
confirm that the menu strip is white in light mode and dark in dark mode with
readable tabs in both, and that dropdown menus follow the same mode.

The requester also reported two `Quit` entries in the system-tray context menu.
The bottom `Quit` is added by HarmonyOS and cannot be removed by the app; the
current HAP hides Joplin's own upper `Quit`. The requester then asked to remove
the blank menu item above the platform `Quit` while keeping `Open Joplin` and
the mandatory `Quit`. The host now omits hidden and title-less entries, so
Joplin's separator is no longer forwarded as an empty menu row. Confirm the
tray menu shows `Open Joplin` and the platform-managed `Quit` (with the
platform's separator line), with no blank middle item and no upper Joplin
`Quit`. Joplin's application-menu `File > Quit` remains available with its
sync check.

A follow-up capture showed that clicking the remaining platform `Quit` closed
the menu but left the Electron desktop open. A first fix let HarmonyOS finish
the app-level termination after requesting Electron exit, but the requester
reported that Joplin crashed after closing from the taskbar menu. The current
HAP instead sends a local quit-request marker to the Electron main process,
which calls Joplin's own quit flow; the ability stage returns `CANCEL` so
HarmonyOS does not force-terminate Electron while it is shutting down. Verify
that the single platform `Quit` closes Joplin without a crash, the tray menu no
longer shows a blank entry, window close still minimizes to the tray, and
Joplin's application-menu `File > Quit` still works.

Also verify the overlay-free UI and
editing/saving, file dialogs, tray/minimize, resize and restart persistence; see
[desktop-entry/README.md](desktop-entry/README.md) and
[docs/BUILD_VERIFICATION.md](docs/BUILD_VERIFICATION.md).

Setting `MobileAppConfig.useJoplinApp` back to `false` restores the validated
hello screen with its `JoplinHarmony` bridge smoke result for diagnosis.

## Direction and version gate

- `desktop_entry` hosts Joplin Desktop 3.7.24 in a HarmonyOS-adapted Electron
  40.1.0 runtime, using the `web_engine` HAR and prebuilt Joplin Desktop
  payload from the community Joplin-ohos release.
- `mobile_entry` hosts Joplin Mobile (`app-mobile`) through RNOH.
- `web_engine` is the Electron runtime host HAR; `common` holds first-party
  HarmonyOS host-side helpers and resources, not Joplin's JavaScript core.

The desktop payload is Joplin 3.7.24 on Electron 40.1.0 (prebuilt by the
community port; the host wrapper is rebuilt here). The mobile payload is
Joplin 3.7.0 built for React Native 0.81.6 and runs on the RNOH 0.82.30 /
React 0.82.1 host. The two application runtimes are intentionally separate;
desktop features and full mobile bundle compatibility still need signed
device verification.

## License and credits

The original source in this repository is licensed under the **GNU Affero
General Public License, version 3 or later** (`AGPL-3.0-or-later`); see
[LICENSE](LICENSE). Joplin itself is AGPL-3.0-or-later. RNOH (MIT), FFrt
(Apache-2.0), the Electron runtime and the vendored native packages retain
their own licenses; see [docs/CREDITS.md](docs/CREDITS.md) and
[third_party/Joplin-ohos-PROVENANCE.md](third_party/Joplin-ohos-PROVENANCE.md).
The prebuilt Joplin Desktop and app-mobile payloads are third-party
distributions; their upstream sources and this repository's local patching
scripts are identified in those documents. This is an independent port and is
not endorsed by the Joplin project. The active entries use the official Joplin
brandmark for app icons and the official lockup for their main splash screens
(blue text on bright backgrounds, white text on dark backgrounds), following
the [Joplin brand guidelines](https://joplinapp.org/brand/). The brand sources
and rendered hashes are recorded in
[third_party/JoplinBrand/README.md](third_party/JoplinBrand/README.md). The
archived native prototype retains its neutral placeholder art.
