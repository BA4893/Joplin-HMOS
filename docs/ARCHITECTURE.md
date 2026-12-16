# Architecture

This document describes the active two-entry project. The desktop entry now
contains a HarmonyOS-adapted Electron host running the Joplin Desktop payload;
the mobile entry contains the RNOH host with Joplin's app-mobile bundle
selected. The requirement and phased delivery plan are in
[JOPLIN_PORT_PLAN.md](JOPLIN_PORT_PLAN.md). The earlier fully native ArkUI
prototype is archived at
[`prototype/native-arkui/`](../prototype/native-arkui/).

## Topology

```text
AppScope (one bundle identity: com.appfactory.joplin)
├── desktop-entry/    entry HAP   deviceTypes: ["2in1"]
│   └── EntryAbility              Electron host; Joplin Desktop payload
├── web-engine/       HAR         deviceTypes: ["2in1"]
│   └── WebWindow/XComponent      Electron adapters + runtime resfile
├── mobile-entry/     entry HAP   deviceTypes: ["phone", "tablet"]
│   └── RnohEntryAbility          RNAbility + RNApp/RNOH host
└── common/           HAR         shared first-party host helpers
    └── JoplinPortInfo
```

The two entry module device sets are disjoint:

- `desktop_entry` owns `2in1`;
- `mobile_entry` owns `phone` and `tablet`.

DevEco/Hvigor rejects two entry modules whose device-type sets overlap.
`desktop_entry` depends on the `web_engine` HAR; `mobile_entry` depends on its
pinned RNOH/native HARs and declares the shared `common` HAR. There is no path
by which a phone/tablet launch reaches `EntryAbility` or a 2in1 launch reaches
`RnohEntryAbility`.

Directories use hyphens as in the agreed layout; HarmonyOS module names may
contain only letters, digits and underscores, so the module ids are
`desktop_entry`, `web_engine` and `mobile_entry`.

## Abilities

| Ability | Entry | Implementation |
| --- | --- | --- |
| `EntryAbility` | `desktop_entry` | Main launcher ability; extends the runtime `WebAbility`, loads `pages/Index`, and hosts the Electron/XComponent window chain |
| `RnohEntryAbility` | `mobile_entry` | Extends RNOH `RNAbility` and loads `RNApp` from `pages/Index` |
| `BrowserAbility`, `StatelessAbility`, `TaskManagerAbility` | `desktop_entry` | Auxiliary Electron-runtime abilities carried by the template |
| `StatusBarEntryAbility`, `BrowserEmbeddedAbility` | `desktop_entry` | Runtime status-bar and embedded-UI extension abilities |

The desktop entry previously used the Phase 1 stub ability name
`ElectronEntryAbility`; the Electron runtime template names its main ability
`EntryAbility`. The Phase 1 stub source has been removed. The Electron entry's
launcher label is `Joplin`; its launcher icon uses the official Joplin
brandmark, and its main splash uses the official Joplin lockup. Its dedicated
home skill advertises both
`action.system.home` and the modern `ohos.want.action.home`; file and URI
handlers are separate skills.

The mobile ability extends RNOH `RNAbility` and loads an `RNApp` page from
`pages/Index`. Its root view is rendered by RNOH through `RNSurface` /
`ContentSlot`. The old RNOH XComponent NODE surface is retired upstream; see
[RNOH_SPIKE.md](RNOH_SPIKE.md). The current JavaScript bundle is Joplin's
prebuilt app-mobile bundle selected through `MobileAppConfig`; its first
signed run reached the Joplin UI and exposed the prebuilt bundle's
fixed-sidebar desktop layout. The sync step now gates that layout by window
width: phones keep the standard gesture drawer, medium windows use two panes,
and expanded windows get the three-pane tablet layout. The rebuilt HAP awaits
a re-run.

The mobile ability leaves application color mode on the system setting and
publishes the current mode through `JoplinSystemColorMode` and
`JoplinHarmony.getSystemColorMode()`. The host provides `base` and `dark`
color resources for its launch window, RN root surface and native text prompt,
and the prompt host uses those resource colors instead of hard-coded values,
following Huawei's
[dark/light color adaptation guidance](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/ui-dark-light-color-adaptation).
RNOH's `Appearance` module alone did not switch Joplin's active theme and
`Preferred light theme` on the device, so the staged Joplin mobile bundle also
polls the host mode and synchronizes those settings while automatic theme
switching is enabled. Since Joplin's top bar is dark in both themes and its
root requests light status-bar content, `RnohEntryAbility` sets the immersive
status bar's content color to white on window setup and re-applies it on
configuration updates.

## Desktop Electron host

The desktop host is assembled from the HarmonyOS Electron runtime template
and the Joplin-ohos host adaptations:

```text
EntryAbility
  -> WebAbility (web_engine)
  -> pages/Index.ets
  -> WebWindow.ets
       XComponent({ type: SURFACE, libraryname: "adapter" })
  -> libadapter.so / libelectron.so (Electron 40.1.0)
  -> react/electron main process from
     web-engine/src/main/resources/resfile/resources/app/main-ohos.cjs
  -> Joplin Desktop 3.7.24
```

`WebWindow` uses an ArkUI `XComponent` with `XComponentType.SURFACE` for the
main Electron window. The runtime also provides `ContentSlot` and embedded
window paths for auxiliary Browser windows; those are not the main desktop
surface. The XComponent's native `libadapter.so` bridges the HarmonyOS surface
and input events into `libelectron.so`, which embeds Chromium and Node.js.

The desktop module includes:

- the Electron main process and Joplin Desktop payload (`3.7.24`) under
  `web-engine/src/main/resources/resfile/resources/app/`;
- Chromium/Electron resources, locales, ICU data and the `electron` runtime
  helper under `web-engine/src/main/resources/resfile/`;
- 98 AArch64 native libraries and Node-API addons under
  `desktop-entry/libs/arm64-v8a/`;
- the runtime's ArkTS adapters under `web-engine/src/main/ets/`;
- Joplin-specific adaptations for Markdown/open-file URI staging, `joplin://`
  deep links, foregrounding a minimized ability and
  opening Markdown through the file picker.

The reference port's `PasteButton` host overlay was removed at the
requester's direction. `WebWindow` and `WebNodeHandleWindow` now use the base
runtime layout (XComponent and ContentSlot respectively), so no host button
floats over the Electron content. Clipboard paste therefore uses Electron's
normal clipboard path rather than the host paste-authorization workaround.

The desktop host also follows HarmonyOS color mode. It writes
`joplin-system-theme.json` at startup and on configuration changes, and still
feeds Electron's `nativeTheme`. The state file is needed because the signed
`nativeTheme`-only build did not switch Joplin on the device. The Joplin
payload's `ohos-system-theme.cjs` supplies that state to Joplin's main bridge
and triggers its theme events. It also sets Electron's `nativeTheme.themeSource`
and updates BrowserWindow backgrounds so Chromium-native menus, the menu strip
and dialogs follow the same mode. While Joplin's
automatic theme switching is
enabled, the packaged renderer mirrors the system mode into Joplin's
`Preferred light theme` setting (`Dark` when dark mode is on, `Light` when it
is off); the open Appearance screen accepts these updates too. These are local
packaged-app deviations documented in
[`third_party/Joplin-ohos-PROVENANCE.md`](../third_party/Joplin-ohos-PROVENANCE.md);
the preference is system-managed while automatic switching is on.

The system-tray context menu also needs a local adaptation: HarmonyOS appends
its own `Quit` entry to Joplin's tray menu. The packaged renderer hides
Joplin's duplicate upper `Quit`, and the host's status-bar adapter omits hidden
and title-less items before forwarding the menu to the system. Joplin's
separator is therefore not shown as an empty row; `Open Joplin` and the
platform-managed separator and bottom `Quit` remain, and that Quit cannot be
removed from app code. The Joplin entry's
[`AbilityStage`](../desktop-entry/src/main/ets/Application/AbilityStage.ets)
overrides the application-level pre-close callback to publish a local
quit-request marker and return `CANCEL`. The Electron main-process adapter then
calls Joplin's own main-process `quit()`, so it runs Joplin's cleanup and an
ordinary Electron `app.quit()` with the renderer save/reply handshake; HarmonyOS
does not force-terminate the Electron process while that runs. An earlier
version let HarmonyOS force-terminate the app after requesting Electron exit;
the requester reported that Joplin crashed after closing from the taskbar, so
that path was removed. A window close still uses the UIAbility close callback
and keeps Joplin's minimize-to-tray behavior. Joplin's application-menu
`File > Quit` still uses its sync check.

The launcher ability declares only `INTERNET`, `GET_NETWORK_INFO` and
`PREPARE_APP_TERMINATE`, matching the reference Joplin-ohos release. The
entry also declares URI skills for Chromium-style document types, `http`/
`https`, `joplin://`, and Markdown files.

`desktop-entry/build-profile.json5` sets `nativeLib.collectAllLibs` at the
**module** level. The Electron libraries include `.node` addons and other
non-`.so` files, so collecting only `.so` files would produce an incomplete
HAP. Keeping the flag module-scoped is important: at product level the mobile
HAP also gathers the Electron libraries and grows from about 93 MB to about
588 MB.

The payload provenance, versions, hashes and reference transforms are recorded
in
[`third_party/Joplin-ohos-PROVENANCE.md`](../third_party/Joplin-ohos-PROVENANCE.md).
The requester's signed desktop HAP opened the Joplin Desktop UI on This PC;
the current build removes the reference port's floating Paste overlay and
awaits a signed re-run.

## Mobile host

Joplin app-mobile's `index.harmony.js` and prebuilt bundle are staged under
`mobile-rn/joplin/`, then copied into the mobile module's rawfile by
`npm run sync:joplin`. The 15 essential native packages, the `JoplinHarmony`
bridge, the prompt host, icon fonts/assets and the Joplin manifest permissions
are compiled in. The host also has a C++ CMake build for RNOH, the native
packages and the Joplin bridge.

The mobile HAP keeps the 360 × 480 minimum and advertises fullscreen, split and
floating support for tablets. Its current bundle uses Joplin's prebuilt
app-mobile code built for RN 0.81.6 on an RNOH 0.82.30/React 0.82.1 host.

## Shared HAR boundary

`web_engine` is a vendor-derived HAR that owns the Electron runtime, XComponent
window and native adapter bridge. It is consumed by `desktop_entry` and is not
part of the mobile dependency graph. `common` remains the first-party shared
HAR for host-side helpers; `mobile_entry` still declares it. The Electron entry
does not depend on `common`, because its host code is supplied by the Electron
runtime; the two runtimes are intentionally isolated.

What belongs in `common`:

- small first-party host-side ArkTS helpers and constants;
- shared HarmonyOS resources if both entries genuinely need them.

What does **not** belong in `common`:

- Electron main/renderer JavaScript;
- Joplin's React Native application code;
- Joplin's SQLite/sync/E2EE implementation;
- UI that tries to paper over the runtime difference.

Electron and RNOH need their own runtime packaging and native modules. The app
identity, label, version and shared `AppScope` launcher icon remain at the app
level.

## Artifact flow

```text
desktop runtime template + Joplin-ohos host patches
web-engine HAR ───────────────────────────┐
Joplin Desktop app payload + 98 native libs├──> desktop_entry HAP (2in1)
desktop-entry source ──────────────────────┘

RNOH 0.82.30 + native packages ───────────┐
mobile-rn Joplin bundle, fonts, assets ────┼──> mobile_entry HAP (phone, tablet)
mobile-entry source + Joplin bridge ───────┘

both entry HAPs ──────────────────────────> .app (AppScope + pack.info; signing required)
```

The currently expected outputs under each module's
`build/default/outputs/default/` are:

```text
desktop_entry-default-unsigned.hap   Electron host + Joplin Desktop payload
mobile_entry-default-unsigned.hap    RNOH/Hermes + Joplin app-mobile bundle
common.har                           first-party shared host library
```

The Phase 1 `.app` produced in the signing-free verification copy contained
`desktop_entry-default.hap`, `mobile_entry-default.hap`, `pack.info` and
`pac.json`; its `pack.info` mapped `desktop_entry-default` to `["2in1"]` and
`mobile_entry-default` to `["phone","tablet"]`. It has not been rebuilt since
the RNOH and Electron integrations. Signing material is intentionally excluded
from the public tree; configure a profile in DevEco Studio to produce signed
HAPs.

## Build systems

`hvigor assembleHap` builds the entry modules; the desktop and mobile entries
can also be built independently with
`--mode module -p module=desktop_entry@default` and
`--mode module -p module=mobile_entry -p product=default`. The desktop module
depends on the local `web_engine` HAR; the mobile module depends on RNOH/FFrt
and the native-package HARs. `common` and `web_engine` use `harTasks`; the two
entries use `hapTasks`.

The mobile module's `buildOption.externalNativeOptions` points at
`src/main/cpp/CMakeLists.txt`. Hvigor runs CMake and ninja there for RNOH, the
15 native-package libraries and the Joplin bridge. The desktop module does not
run a CMake build in this project; its Electron libraries are prebuilt and
collected from `libs/arm64-v8a`.

The React Native side lives in `mobile-rn/`. The Joplin bundle, assets and
fonts are staged into rawfile with `npm run sync:joplin`; that script patches
the prebuilt bundle's Harmony desktop-layout predicates, keeps the medium-tier
menu usable, fixes the title-row text measurement, and makes number-prefixed
preset titles visible on the expanded tier. The desktop payload and its native
libraries are vendored from the released Joplin-ohos artifacts, not regenerated
by the mobile sync script.

## Verification

`tools/check_app.py` reads `build-profile.json5` and validates the active
modules, disjoint device types, manifests, local HAR dependencies, entry page
references, app-level resources and first-party ArkTS. The Electron host and
its Joplin adaptations are vendored ArkTS, so the checker deliberately skips
their source-rule scan (147 files at the last run) and relies on Hvigor for
compilation; the final compile/package authority is Hvigor. The exact results
are in [BUILD_VERIFICATION.md](BUILD_VERIFICATION.md),
[RNOH_SPIKE.md](RNOH_SPIKE.md) and [desktop-entry/README.md](../desktop-entry/README.md).

## Archived prototype

The previous native ArkUI app (three device types in one entry) is no longer
part of the build. Its architecture, UI code, Material icons and verification
records are in [`prototype/native-arkui/`](../prototype/native-arkui/).
Its docs describe that prototype and must not be read as the current
production architecture.
