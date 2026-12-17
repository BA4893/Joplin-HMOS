# Build verification

## Current result — two-entry Electron + RNOH host

| Field | Value |
| --- | --- |
| Date | 2026-12-17 |
| Project | Joplin HarmonyOS workspace |
| Toolchain | HarmonyOS CLI toolchain, Hvigor **7.26.15**, Node **v24.18.1** |
| SDK | HarmonyOS 26.0.1 (`sdk-pkg.json` version 26.0.1.130), target API 26 |
| Active modules | `desktop_entry` (entry, 2in1), `web_engine` (HAR, Electron runtime), `mobile_entry` (entry, phone/tablet), `common` (HAR) |
| JS project | `mobile-rn` — React Native **0.82.1**, React **19.1.1**, RNOH packages **0.82.30**, plus 15 `@react-native-ohos` native packages |
| Native RNOH | `@rnoh/react-native-openharmony` 0.82.30 debug/source HAR, FFrt 1.1.5 |
| Native packages | clipboard, netinfo, device-info, document-picker, file-viewer, image-picker, in-app browser, localize, permissions, safe-area-context, share, SQLite storage, SVG, webview, zip-archive |
| JS build | Hello: `bundle.harmony.js` (5,081,838 bytes); imported Joplin bundle: 26,746,460 bytes; staged patched Joplin bundle: 26,748,198 bytes |
| Native build | Mobile CMake/RNOH, all native-package libraries and ninja succeeded; Electron native libraries are prebuilt and packaged by Hvigor; **unsigned CLI builds succeed with signing configs excluded from the public tree** |
| Mobile HAP output | `mobile_entry-default-unsigned.hap` — 92,626,827 bytes; contains both JS bundles, RNOH/Hermes, all native-package libraries, Joplin fonts/assets, the Joplin bridge, the responsive, host-theme and launcher-shortcut patched Joplin bundle, light/dark host color resources, the host color-mode bridge, the New note/New to-do static launcher shortcuts and action queue, the official Joplin brandmark app icon and light/dark splash lockups |
| Desktop HAP output | `desktop_entry-default-unsigned.hap` — 661,922,142 bytes; contains the HarmonyOS Electron 40.1.0 host, XComponent WebWindow, 98 native libraries/addons, the Joplin Desktop 3.7.24 payload, the official Joplin brandmark app icon and light/dark splash lockups |
| Static checker | 13 first-party `.ets` files in 2 entry modules + 2 HAR modules; 148 Electron-runtime/host `.ets` files skipped; **0 errors, 0 warnings** |
| Signed device launches | Hello HAP passed on This PC; the first signed mobile Joplin HAP **reached the Joplin UI** but exposed the fixed-sidebar layout defect; a signed desktop HAP **reached the Joplin Desktop UI** ([capture](validation/2026-12-16-joplin-desktop-entry-launch.jpg), before the host Paste overlay was removed). A later signed desktop build with the Electron `nativeTheme` theme sync still did not follow HarmonyOS dark mode, but the requester confirmed that the subsequent host-file bridge build makes Joplin's automatic theme and `Preferred light theme` track the system. A following signed test switched the native menu labels and dropdown menus with the theme, but the menu strip still used the window's creation-time background. The current HAP also synchronizes each BrowserWindow background; the menu-strip fix, tray-menu/Quit lifecycle and current mobile build await signed runs |
| Desktop tray menu | The requester's capture showed two `Quit` entries. HarmonyOS appends the bottom `Quit` itself and exposes no public API to remove it. The current HAP hides Joplin's own upper `Quit` and omits title-less entries, so Joplin's forwarded separator no longer appears as the blank middle item; `Open Joplin` and the platform separator/`Quit` remain. A follow-up capture showed that pressing the platform `Quit` dismissed the menu but left Joplin open. The first fix requested Electron exit and then let HarmonyOS force-terminate the app, but the requester reported that Joplin crashed after closing it from the taskbar. The current HAP writes a local quit-request marker that Joplin's Electron main process consumes through Joplin's own quit path, and returns `CANCEL` from the application-level pre-close so HarmonyOS does not force-terminate Electron. Signed rerun pending |

The app's ArkTS and the RNOH/native-package C++ build produced **no
compile/packaging errors**. Warnings (deprecated `vp2px`/capability notices,
`BuilderParam` diagnostics in upstream packages, Resource `page_show`
conflict, CMake deprecation/gflags notices) come from the RNOH/native
packages and CMake components.

## Build sequence

The new RN side is built first:

```bash
cd mobile-rn
npm install
npm run dev
```

Then the HarmonyOS side:

```bash
ohpm install --all
hvigor assembleHap
```

Recorded timings:

```text
ohpm install --all (local RNOH 0.82.30 debug HAR + FFrt):
  install completed in 718 s 427 ms

hvigor assembleHap (first RNOH build):
  BuildNativeWithCmake   43.722 s
  CompileArkTS           61.754 s
  BuildNativeWithNinja   10 min 55.530 s
  PackageHap             succeeded
  SignHap                failed: EPERM reading developer signing material
  total                   11 min 50.880 s

hvigor assembleHap (incremental, only JS bundle text changed):
  BuildNativeWithNinja   2.150 s
  CompileArkTS           9.397 s
  PackageHap             230 ms
  SignHap                failed for the same sandbox permission reason
  total                   15.966 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after adding the Joplin JS assets and MobileAppConfig):
  CompileArkTS           14.806 s
  PackageHap             427 ms
  SignHap                failed for the same sandbox permission reason
  total                   23.602 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after adding the JoplinHarmony bridge):
  BuildNativeWithCmake   20.128 s
  CompileArkTS           44.266 s
  BuildNativeWithNinja   12 min 2.488 s
  PackageHap             215 ms
  SignHap                failed for the same sandbox permission reason
  total                   12 min 37.104 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after adding the 15 essential native packages and activating Joplin):
  BuildNativeWithCmake   20.509 s
  CompileArkTS           1 min 0.417 s
  BuildNativeWithNinja   6 min 6.055 s
  PackageHap             363 ms
  SignHap                failed for the same sandbox permission reason
  total                   6 min 44.982 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after adding the debug error dialog and back-button dispatch):
  CompileArkTS           12.268 s
  BuildNativeWithNinja   2.444 s
  PackageHap             711 ms
  SignHap                failed for the same sandbox permission reason
  total                   19.822 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after applying the Joplin mobile-layout bundle patch):
  BuildNativeWithNinja   2.786 s
  CompileArkTS           14.729 s
  PackageHap             503 ms
  SignHap                failed for the same sandbox permission reason
  total                   25.894 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after applying the note-title-row padding workaround):
  BuildNativeWithNinja   2.760 s
  CompileArkTS           12.388 s
  PackageHap             781 ms
  SignHap                failed for the same sandbox permission reason
  total                   21.796 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after reworking the title wrapper as a row so flex:1 does not collapse it):
  BuildNativeWithNinja   2.190 s
  CompileArkTS           12.888 s
  PackageHap             699 ms
  SignHap                failed for the same sandbox permission reason
  total                   21.169 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after adding width-gated tablet/foldable layout tiers):
  BuildNativeWithNinja   1.206 s
  CompileArkTS           7.066 s
  PackageHap             436 ms
  SignHap                failed for the same sandbox permission reason
  total                   12.823 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after restoring preset-note titles in the expanded tier):
  BuildNativeWithNinja   1.669 s
  CompileArkTS           10.164 s
  PackageHap             521 ms
  SignHap                failed for the same sandbox permission reason
  total                   17.337 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after integrating the Joplin-ohos payload and scoping native-lib collection
to desktop_entry):
  CompileArkTS           6.793 s
  PackageHap             3.812 s
  SignHap                failed for the same sandbox permission reason
  total                   22.472 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after separating the launcher intent filter and adding the modern
ohos.want.action.home action):
  CompileArkTS           8.517 s
  PackageHap             17.595 s
  SignHap                failed for the same sandbox permission reason
  total                   40.002 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after removing the reference host PasteButton overlay and restoring the base
XComponent/ContentSlot layout):
  CompileArkTS           9.558 s
  PackageHap             6.155 s
  SignHap                failed for the same sandbox permission reason
  total                   24.795 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after syncing the startup HarmonyOS color mode into Electron's native theme
and patching the Joplin Desktop appearance preference to follow it):
  CompileArkTS           9.607 s
  PackageHap             5.539 s
  SignHap                failed for the same sandbox permission reason
  total                   30.713 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after adding the host-to-Joplin color-mode state file, Joplin main-bridge
adapter, live Appearance update, Electron nativeTheme override and BrowserWindow
background sync for native menus, because the signed nativeTheme-based build
did not switch Joplin):
  CompileArkTS            8.474 s
  PackageHap              5.119 s
  SignHap                failed for the same sandbox permission reason
  total                   27.922 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after scoping native-lib collection to desktop_entry and moving the entry
icon into the desktop module):
  CompileArkTS           8.317 s
  PackageHap             463 ms
  SignHap                failed for the same sandbox permission reason
  total                   14.356 s

hvigor --mode module -p module=mobile_entry -p product=default assembleHap
(after stopping the forced light color mode and setting the immersive status
bar content color to light):
  CompileArkTS           6.548 s
  PackageHap             446 ms
  SignHap                failed for the same sandbox permission reason
  total                   11.170 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after hiding Joplin's duplicate tray Quit while keeping its separator, and
teaching the HarmonyOS status-bar adapter to omit hidden menu items):
  CompileArkTS           10.501 s
  PackageHap              5.330 s
  SignHap                failed for the same sandbox permission reason
  total                   31.732 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after allowing the Joplin ability stage to complete dock/system-tray Quit
termination after first requesting Electron exit):
  CompileArkTS            2.037 s
  PackageHap              5.224 s
  SignHap                failed for the same sandbox permission reason
  total                    9.010 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after the requester reported a crash from the previous HAP's forced
dock/system-tray termination; the ability stage now signals Joplin's own
Electron quit path):
  CompileArkTS            1.883 s
  PackageHap              4.652 s
  SignHap                failed for the same sandbox permission reason
  total                   15.168 s

hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
(after removing the title-less separator row from the forwarded tray menu while
keeping Open Joplin and the platform Quit):
  CompileArkTS            1.560 s
  PackageHap              4.113 s
  SignHap                failed for the same sandbox permission reason
  total                    6.886 s

hvigor --mode module -p module=mobile_entry@default -p product=default assembleHap
(after adding light/dark mobile host color resources, resource-driven native
prompt colors and the RNOH root background, keeping application color mode
system-following):
  BuildNativeWithCmake    51.522 s
  BuildNativeWithNinja  11 min 35.794 s
  CompileArkTS            46.414 s
  PackageHap              287 ms
  SignHap                failed for the same sandbox permission reason
  total                 12 min 37.046 s

hvigor --mode module -p module=mobile_entry@default -p product=default assembleHap
(after adding the host color-mode bridge and patching the packaged Joplin
mobile theme auto-detect to synchronize the active theme and Preferred light
theme):
  BuildNativeWithCmake      58 ms
  BuildNativeWithNinja  21.768 s
  CompileArkTS           2.457 s
  PackageHap             286 ms
  SignHap                failed for the same sandbox permission reason
  total                  29.366 s

hvigor --mode module -p module=mobile_entry@default -p product=default assembleHap
(after removing local signing configs for the public repository):
  BuildNativeWithCmake      76 ms
  BuildNativeWithNinja     726 ms
  CompileArkTS           2.647 s
  PackageHap              275 ms
  SignHap                warning: No signingConfig found for product default
  total                   8.480 s
```

Signing credentials are not stored in the public repository. After they were
removed from the build profiles, a CLI rebuild of `mobile_entry` succeeded and
produced an unsigned HAP (Hvigor printed `No signingConfig found for product
default`). The `SignHap` failures in the historical build records in this
document came from the earlier local verification setup; configure a signing
profile in DevEco Studio to produce installable HAPs.

After the official Joplin brand assets replaced the neutral icon art, both
entries rebuilt successfully and unsigned: `mobile_entry` in 12.913 s and
`desktop_entry` in 25.837 s. Both HAPs contain `resources/base/media/app_icon.png`
and base/dark `startIcon.png` resources.

The historical signing error was:

```text
> hvigor ERROR: Failed :desktop_entry:default@SignHap...
> hvigor ERROR: Error Code: 00308018 Unknown Error
EPERM: operation not permitted, scandir '$HOME/.ohos/config/material'
```

The RNOH HAP was still written by `PackageHap`; the workspace copy is
unsigned. The requester later signed the hello HAP locally in DevEco Studio
and launched it successfully on This PC. The current Joplin-active HAP has
not been through a signed run.

Module-selected builds are used here because each entry has a different
device type and native-library graph, and because this sandbox's global build
stops at the desktop entry's signing step before later modules are packaged.

## Artifact inspection

| Artifact | Size | Contents / metadata |
| --- | ---: | --- |
| `mobile_entry-default-unsigned.hap` | 92,626,827 bytes; SHA-256 `0c422e77389b4b6272e4a92baa6c918180b8bc75e600d8ff66077b0409d9894e` | module `mobile_entry`; `deviceTypes: ["phone","tablet"]`; ability `RnohEntryAbility`; RNOH/Hermes, 15 native-package libraries and the `JoplinHarmony` C++ package; both `bundle.harmony.js` (hello) and the responsive, host-theme and launcher-shortcut patched `joplin.bundle.harmony.js` (Joplin); Joplin assets and fonts; light/dark host color resources; host color-mode bridge; New note/New to-do static launcher shortcuts and action queue; official Joplin brandmark app icon and light/dark splash lockups |
| `desktop_entry-default-unsigned.hap` | 661,922,142 bytes; SHA-256 `58a50dfb59c425d80197b75d3a63563fc7ced70efd80fce95cda8d9e4b807201` | module `desktop_entry`; `deviceTypes: ["2in1"]`; main ability `EntryAbility`; Electron 40.1.0 XComponent host, 98 AArch64 libraries/addons, 3,375 application files (3,374 from Joplin Desktop 3.7.24 plus the local Electron main-process bridge); official Joplin brandmark app icon and light/dark splash lockups; permissions `INTERNET`, `GET_NETWORK_INFO`, `PREPARE_APP_TERMINATE` |
| `common.har` | 3,552 bytes | HAR containing `ets/modules.abc`, declarations and `JoplinPortInfo`; package name `common`, version 1.0.0 |

The hello bundle inside the HAP contains the RNOH 0.82.30 surface text:

```text
Joplin for HarmonyOS
React Native + RNOH mobile spike
RN 0.82.1 · RNOH 0.82.30 · ContentSlot surface
```

The active Joplin bundle is selected by `MobileAppConfig.useJoplinApp = true`.
The mobile module manifest contains:

```text
ohos.permission.INTERNET
ohos.permission.GET_NETWORK_INFO
ohos.permission.ACCELEROMETER
ohos.permission.CAMERA
ohos.permission.MICROPHONE
ohos.permission.VIBRATE
ohos.permission.GET_WIFI_INFO
```

The pre-RNOH combined `.app` was removed from the active output directory
because it packaged the earlier mobile stub. The two-entry app packaging path
was validated in Phase 1 (below); it must be rebuilt after the RNOH and
Electron integrations and should be signed through a signing-capable DevEco
setup.

## Desktop Electron host integration

The desktop entry was rebuilt from the locked HarmonyOS Electron runtime
template and the community Joplin-ohos release:

- Runtime template: electerm-harmony v0.0.1
  `electron40_hap_electron_v40.0.0_20260629.tar.gz`,
  SHA-256 `2aa90f983ac699be4389b66e10775094b9a5c4da99dc193a3ad213abe7c8c8a5`;
  measured Electron 40.1.0 / Chromium 144 / Node 24.11.1 / ABI 143.
- Joplin payload: `ohos-electron/Joplin-ohos` release
  v3.7.24-ohos-dev.8 HAP, SHA-256
  `0df36a99c5fcf6599cb9383e1ac3bef5a4392b6cc18547ef1157db2d4c677bf6`;
  the reference application directory (`3,374` files) and all `98` AArch64
  native libraries were copied from that release; this project adds one local
  Electron main-process bridge script.
- Upstream Joplin: v3.7.24 at commit
  `20301fdae662c52eae22ba6b2f008e83a00fd5bf`, AGPL-3.0-or-later.
- Host adaptations: the reference port's runtime activation and integration
  transforms plus `JoplinFileAccess.ets` for Markdown URI staging. The
  reference port's `JoplinPasteButton.ets`/`JoplinPasteController.ets` overlay
  and Ctrl+V interception were deliberately removed so no host Paste control
  floats over Joplin.
- Desktop color-mode integration: `WebAbilityStage` and `WebAbility` publish the
  active HarmonyOS color mode to a state file at startup and after
  configuration updates, and still push it into Electron's native theme as a
  fallback. A local Joplin main-process adapter
  (`resources/app/ohos-system-theme.cjs`, loaded before `main.bundle.js` from
  `main-ohos.cjs`) reads that state, supplies it to Joplin's automatic-theme
  bridge, and sets Electron's `nativeTheme.themeSource` for Chromium-native
  menus. The OS-to-nativeTheme path did not switch Joplin on the signed device
  build; the requester confirmed the host-file bridge fixes Joplin's own theme.
  `tools/patch_joplin_desktop_theme.py` patches the packaged Joplin renderer so
  its `Preferred light theme` follows the system while auto-switching is
  enabled.

The runtime entry module was renamed from `electron` to `desktop_entry`; its
device type list is `2in1`. `web_engine` is a HAR module. The launcher
ability is `EntryAbility` (the runtime template's name), the bundle remains
`com.appfactory.joplin`, and the active launcher icons use the official Joplin
brandmark. Its launcher intent filter is separated from the file/URI filters and
advertises both the legacy `action.system.home` and the modern
`ohos.want.action.home`. The entry declares only `INTERNET`,
`GET_NETWORK_INFO` and `PREPARE_APP_TERMINATE`.

The main window chain is
`EntryAbility` → `WebAbility` → `pages/Index` → `WebWindow` → `XComponent`
(`SURFACE`, `libraryname: adapter`) → `libadapter.so`/`libelectron.so` →
`main-ohos.cjs` → Joplin Desktop. The Joplin host adaptations for Markdown
URI staging, `joplin://` links and reactivating a minimized window were
compiled into the final HAP. The compiled module contains no
`JoplinPasteButton`/`JoplinPasteController` symbols; the only window content is
the XComponent surface.

The final desktop HAP is **661,922,142 bytes**, contains **98** native
libraries and **3,375** application files, and was produced through
`PackageHap` (only `SignHap` failed). The native-lib collection option is set
in `desktop-entry/build-profile.json5`. It must stay module-scoped: when it
was set at product level, the sibling mobile build collected Electron/static
libraries and grew from about 93 MB to 588 MB. The current mobile HAP is back
to 92,626,827 bytes.

The HarmonyOS Electron host source and the Joplin desktop payload are
vendored/prebuilt; see
[../third_party/Joplin-ohos-PROVENANCE.md](../third_party/Joplin-ohos-PROVENANCE.md)
for exact sources and licenses.

### Desktop launch evidence

A signed desktop HAP was installed on This PC and opened the Joplin Desktop
window through the Electron/XComponent host. The capture is from that run:

![Joplin Desktop running in the Electron host](validation/2026-12-16-joplin-desktop-entry-launch.jpg)

That capture predates the removal of the reference port's floating Paste
overlay and the system-theme work. The first signed theme build relied on the
Electron native-theme startup/config sync and still did not follow HarmonyOS
dark mode. A following signed build carried the host state file and Joplin
main-bridge adapter; the requester confirmed that Joplin's automatic theme and
`Preferred light theme` now follow the system. The next signed test made the
native menu labels and popup menus switch with the theme, but the menu strip
kept the window background from Joplin launch. The current HAP updates each
BrowserWindow's background from the host mode as well and awaits a signed
rerun. Editing/saving, file dialogs, native addons, tray/minimize, resizing
and restart persistence remain to be checked on the new build.

The requester's later tray capture showed Joplin's own upper `Quit` alongside
the platform-managed `Quit`. The platform entry cannot be removed by app code;
the current HAP hides Joplin's own entry and omits title-less separator rows,
leaving `Open Joplin` plus the platform separator and Quit. A follow-up capture
showed that clicking the platform Quit dismissed the menu but left the
Electron window open. A first fix let
HarmonyOS force-terminate the app after requesting Electron exit; the requester
reported that Joplin crashed after closing from the taskbar. The current HAP
writes a local quit-request marker and has Joplin's Electron main process run
Joplin's own quit flow, while the application-level pre-close returns `CANCEL`
so HarmonyOS does not force-terminate Electron. The tray menu and Quit
lifecycle await a signed rerun, including confirming that Quit closes Joplin
without a crash.

### Desktop system color mode and appearance preference

The pre-fix captures show Joplin's `Tools > Options > General > Appearance`
with `Preferred light theme` set to `Dark` while HarmonyOS dark mode was
enabled ([Joplin options](validation/2026-12-16-joplin-desktop-theme-before.jpg)),
along with the system [dark-mode on](validation/2026-12-16-hos-dark-mode-on.jpg)
and [off](validation/2026-12-16-hos-dark-mode-off.jpg) states.

The first signed theme build attempted to push the HarmonyOS mode into
Electron's native theme at startup and on configuration updates. The signed
test still did not follow system dark mode, so the native-theme path did not
deliver the HarmonyOS mode to Joplin on this runtime.

A following signed build carried the host file bridge and the Appearance
refresh. The requester confirmed on 2026-12-16 that Joplin's automatic theme
and `Preferred light theme` now follow HarmonyOS dark/light mode. The same
screenshots showed a remaining issue: Electron's native menu bar (for example
`File`, `Edit`, `View`) and its dropdown menus stayed white in dark mode.

The current host therefore also writes the active light/dark mode to
`joplin-system-theme.json` under its files directories at startup
(`JoplinSystemTheme.ets`) and on each configuration update from both
`WebAbilityStage` and `WebAbility`. This follows the same
configuration-update callback pattern as Huawei's
[dark-mode adaptation guidance](https://developer.huawei.com/consumer/en/doc/best-practices/bpta-dark-mode-adaptation#section1618831013284).
The host still feeds Electron's native theme as a fallback, but the Joplin main
adapter now explicitly sets Electron's `nativeTheme.themeSource` to the same
mode. That is the API controlling Chromium/Electron native UI (the menu bar,
popup menus and dialogs), as opposed to Joplin's in-page CSS theme.

The requester then tested a build carrying that nativeTheme override. The menu
labels and popup menus followed the theme, but the strip behind the menu tabs
retained Joplin's creation-time browser-window background: a window launched in
dark mode kept a dark strip after switching to light, leaving dark labels on
dark. Joplin sets its main `BrowserWindow` `backgroundColor` only in
`createWindow()` (`#333` in dark mode, `#fff` in light mode), and on this
runtime that window background is visible behind the native menu strip.

In the Joplin payload,
[`ohos-system-theme.cjs`](../web-engine/src/main/resources/resfile/resources/app/ohos-system-theme.cjs)
is loaded by `main-ohos.cjs` before `main.bundle.js` so the mode is in place
before Joplin builds its menus and window. It:

- sets Electron's `nativeTheme.themeSource` to the host mode and keeps it in
  sync when the mode changes, so Chromium-native menus follow dark/light mode;
- updates each BrowserWindow background to `#fff` (light) or `#333` (dark) when
  the host mode changes and for newly created windows, because the native menu
  strip shows Joplin's window background;
- replaces the main Joplin bridge's `shouldUseDarkColors()` with the value from
  the host state file while retaining the original nativeTheme method as a
  fallback;
- keeps the original nativeTheme event registration while storing the
  renderer's `nativeThemeUpdated` callback, and triggers that callback once
  after renderer startup and whenever the host mode changes (the state file is
  polled every 250 ms); and
- scans the runtime userData directory, its ancestors and the known
  application and `desktop_entry` module files directories, with and without
  the `chromium` subdirectory, because the host cannot tell which path the
  runtime uses as `app.getPath('userData')`.

The Joplin bridge is patched as the main window is created, before its renderer
page loads, so both the automatic-theme startup path and later theme events
receive the HarmonyOS mode. To make the visible `Preferred light theme` value
follow the system as
requested, the packaged `resources/app/main-html.bundle.js` is still patched
by [`../tools/patch_joplin_desktop_theme.py`](../tools/patch_joplin_desktop_theme.py):
when `themeAutoDetect` is enabled, `handleThemeAutoDetect()` sets
`preferredLightTheme` to theme id `2` (`Dark`) in system dark mode and theme id
`1` (`Light`) in system light mode before selecting the active theme.

The packaged Appearance screen is also patched: Joplin's `ConfigScreen`
component copies the settings into local state only at mount, so it would not
refresh a visible `Preferred light theme` field when the setting changes
programmatically. A `componentDidUpdate` hook now merges changes to `theme`
and `preferredLightTheme` from Redux settings while the screen is open, except
for keys with unsaved user edits. This makes the displayed controls follow
system changes even when Options is already open.

This intentionally makes that stored preference system-managed while automatic
switching is enabled; selecting a custom light theme requires turning automatic
switching off. It is a local deviation from upstream Joplin and must be
reapplied if the payload is refreshed. `node --check` passed on the patched
bundle and on the new host bridge. The rebuilt HAP contains the bridge, and
`tools/check_app.py` verifies both theme renderer markers, the bridge script, its
pre-bundle load order, nativeTheme override and BrowserWindow background sync,
and the host-side color-mode publishers. A local Node test confirmed that the
bridge initially reads dark mode, sets the Electron nativeTheme source and
window backgrounds, notices a file mode change and invokes the registered
listener while preserving the original nativeTheme listener. A local
JavaScript check confirmed that the Appearance lifecycle hook refreshes theme
keys without overwriting an unsaved key. The requester confirmed that Joplin's
automatic theme and `Preferred light theme` follow the system; a signed re-run
to confirm the native menu-strip background synchronization remains to be
done.

### Desktop system tray menu

The requester's tray capture showed `Open Joplin`, a large blank menu item,
Joplin's `Quit`, a separator, and a second `Quit`. Joplin's renderer builds its
system-tray menu from `Open %s`, a separator, and `Quit`. HarmonyOS appends its
own separator and system-managed `Quit` to that menu. Huawei developer support
states that the appended Quit is system-managed and cannot be removed, renamed,
reordered, or separately localized with public APIs; the
[Electron for HarmonyOS Tray API list](https://gitcode.com/CPF-Electron/Electron/blob/main/docs/api/Tray/README.md)
likewise offers no menu-suppression API for it. See the
[Huawei developer Q&A](https://developer.huawei.com/consumer/cn/forum/topic/0202219342123398104?fid=0109140870620153026)
on the HarmonyOS PC system-tray exit item.

The requester first chose to remove Joplin's own duplicate (the upper) `Quit`
while keeping the other menu items, including the blank item. A later request
asked to remove that blank menu item as well while keeping `Open Joplin` and
the mandatory platform `Quit`. The packaged
[`main-html.bundle.js`](../web-engine/src/main/resources/resfile/resources/app/main-html.bundle.js)
keeps Joplin's tray template but marks its `Quit` item `visible:false` via
[`../tools/patch_joplin_desktop_tray.py`](../tools/patch_joplin_desktop_tray.py).
The host
[`StatusBarManager.ets`](../web-engine/src/main/ets/adapter/StatusBarManager.ets)
now omits both invisible and title-less top-level and submenu items before
sending the transformed menu to the HarmonyOS status bar service. Joplin's
separator has no label, so it is no longer forwarded; the rendered tray menu
shows `Open Joplin` followed by the platform's own separator and
system-managed `Quit`. The bottom system Quit therefore remains and is not
removable from app code.

The requester's follow-up capture showed that clicking the remaining platform
Quit dismissed the menu but left the Electron window open. HarmonyOS routes
dock and system-tray Quit through the application-level pre-close callback
`AbilityStage.onPrepareTerminationAsync`; the window-close UIAbility callback
is not used for that path. See
[Application Exit (PC/2-in-1 Device)](https://developer.huawei.com/consumer/en/doc/doccenter-capabilities/app-stop-for-2in1).

A first fix requested Electron exit through the inherited host implementation
and then returned `TERMINATE_IMMEDIATELY`. The requester reported that Joplin
crashed after closing it from the taskbar menu. That version had two shutdown
paths active at once: HarmonyOS was told to force-terminate the app while
Joplin/Electron had already started their own window-close and renderer-save
shutdown. The force-termination implementation has been withdrawn.

The current HAP instead hands the Quit to Joplin's Electron-main-process quit
path. On the application-level pre-close the
[`AbilityStage.ets`](../desktop-entry/src/main/ets/Application/AbilityStage.ets)
calls `JoplinQuitSignal.request()` and returns `CANCEL`. The signal is a local
`joplin-quit-request.json` marker written by
[`JoplinQuitSignal.ets`](../desktop-entry/src/main/ets/utils/JoplinQuitSignal.ets)
to the same application and module files directories used by the theme state.
The Electron main-process adapter
[`ohos-system-theme.cjs`](../web-engine/src/main/resources/resfile/resources/app/ohos-system-theme.cjs),
loaded from `main-ohos.cjs`, records existing marker IDs at startup so stale
requests cannot quit a later session, polls for a new ID, and calls
`globalThis.joplinBridge.electronApp().quit()`. That is Joplin's own
main-process wrapper quit method: it runs Joplin's `onExit()` cleanup and then
Electron's normal `app.quit()`, including Joplin's renderer `appClose`
save/reply handshake. Joplin therefore closes itself; HarmonyOS does not
force-terminate it. No permission is added for the local marker. Window close
still uses the separate UIAbility pre-close callback, so Joplin's
close-to-tray behavior is unchanged.

The platform Quit still does not recreate Joplin's `quitWithSyncCheck` flow;
Joplin's application-menu `File > Quit` item keeps that path. This packaged
runtime has no `tray-request-quit` event that the app could use to intercept the
platform item. The platform item itself remains system-managed and cannot be
removed, but pressing it should now close Joplin through its own quit path
subject to the signed rerun.

`node --check` passed on the patched renderer bundle and the Electron
main-process bridge. A mocked Electron main-process run exercised the marker
polling: an existing marker from a prior run was ignored, a new marker called
this project's Joplin wrapper quit exactly once, and a later marker did not
call it again; the existing theme-bridge regression test still passed.
`tools/check_app.py` verifies the tray patch, hidden/title-less item filters,
the quit-request publisher, the ability stage's `CANCEL` return, and the
bridge's call into Joplin's wrapper quit. The rebuilt HAP passed
`CompileArkTS` and `PackageHap`. The rendered menu and Quit behavior are still
unverified on device; if the reported crash persists, capture the crash dialog
or the Joplin/HarmonyOS logs before changing the lifecycle again.

## Joplin app-mobile JS import

The Joplin JavaScript entry and prebuilt bundle have been imported into
`mobile-rn/joplin/`:

| Source file | SHA-256 |
| --- | --- |
| `index.harmony.js` | `6f2780b5cf74313fba8cf0478e99775cf8f8e3e406851a38e4b147c2386918e3` |
| `bundle.harmony.js` | `a141fb807a6b3c3fee7cee1cfe6decce9c48181459e00bb546c1cb8f3f8064ac` |
| Generated `rawfile/joplin.bundle.harmony.js` (responsive layout, menu, title visibility, title row, host theme sync and launcher shortcuts patched) | `ae5aa15fb2c136e581dc8dee199b0249cf705999ed45207a0de25aec366bac4a` |

The bundle was fetched through Git LFS from `OpenHarmonyPCDeveloper/ohos_joplin`
on 2026-12-15. It is the Joplin app-mobile 3.7.0 / React Native 0.81.6
production bundle and registers the app as `Joplin`.

It is staged into the host as
`mobile-entry/src/main/resources/rawfile/joplin.bundle.harmony.js` with
`npm run sync:joplin`. The host's `MobileAppConfig.useJoplinApp` is now
`true`, so the Joplin bundle is the active RN app. The hello bundle remains in
the project as a compile-time fallback.

The sync script deliberately patches the prebuilt bundle's
`isHarmonyDesktopMode` and `isHarmonyDesktopLayout` functions from true to
false. The community port treated every Harmony target as a desktop; this
phone/tablet HAP uses standard Joplin mobile screens and the gesture-driven
side menu. It also moves the note title's vertical padding from the RNOH
`Text` node to its pressable wrapper, because this RNOH version measures text
height without that padding. The desktop experience belongs to the Electron
entry.

The full Joplin workspace source tree that can regenerate `index.harmony.js`
is not yet in `mobile-rn`; this stage carries the entry and prebuilt bundle
only.

## Mobile launcher shortcuts

The phone/tablet module declares two static shortcuts in
`mobile-entry/src/main/resources/base/profile/shortcuts_config.json` and links
that profile from `RnohEntryAbility` through `ohos.ability.shortcuts` metadata.
This is the Ability Kit's [static shortcut profile](https://developer.huawei.com/consumer/en/doc/doccenter-getting-started/typical-scenario-configuration).
The labels are **New note** and **New to-do**, with Joplin's brandmark app icon
as the shortcut icon. Both wants target `mobile_entry`/`RnohEntryAbility` and
pass a `quickAction` parameter. The ability queues the action in
`JoplinShortcutActions` on creation and in `onNewWant`;
`JoplinHarmony.consumeShortcutAction()` drains that queue. The generated Joplin
bundle polls the bridge and calls Joplin's existing `newNote` command through
`CommandService`, matching Joplin's own mobile quick actions.

`tools/check_app.py` covers the shortcut profile, labels, ability metadata,
native queue and generated-bundle hook. A signed device check of the
long-press menu and both actions remains pending.

The 2026-12-17 CLI build passed `CompileArkTS` and `PackageHap` and packaged the
shortcut profile and action hook. `SignHap` could not read the local signing
material from this sandbox, so an installable signed HAP still needs to be
produced in DevEco Studio.

## Joplin startup validation

The first signed Joplin run reached the Joplin app UI on device. The screenshots
show the problem reported from that run:

![Joplin first run with fixed side menu](validation/2026-12-15-joplin-menu-issue.png)

![Joplin first run, annotated](validation/2026-12-15-joplin-menu-issue-marked.jpg)

The prebuilt community bundle's `isHarmonyDesktopMode()` returned true for
every Harmony target, regardless of device or window width. The root then
chose its desktop layout, which always renders the left `SideMenuContent`
panel instead of the normal mobile `SideMenu` drawer. That fixed panel
consumed roughly 260 vp and left the note editor clipped into the remaining
width; it could not be swiped away.

`npm run sync:joplin` now selects the layout tier from the current window
size (see **Responsive tablet/foldable layout** below). Compact windows use
the normal mobile root and `SideMenu`, where the menu is closed by default and
exposed through the standard button and edge gesture; larger windows enable
the medium and expanded tablet layouts. The desktop 2-in-1 product uses the
Electron entry. The rebuilt mobile HAP has not yet had its signed re-run.

### Follow-up: clipped note title

A later note-screen capture showed the title row below the header with only the
upper half of its characters visible above the divider, while the body began
under it:

![Joplin note title clipped by the row below it](validation/2026-12-15-joplin-note-title-clip.png)

The row is `harmonyTitleText`, which inherited `paddingTop: 10` and
`paddingBottom: 10` from the shared title style and added an explicit
`lineHeight`. RNOH measures the text node without that vertical padding but
paints with it, so the glyphs overflow the measured box. The community port's
[MR #2](https://gitcode.com/OpenHarmonyPCDeveloper/ohos_joplin/merge_requests/2)
documents the same cause and works around it by hiding the row. Instead,
`syncJoplinBundle.js` moves the vertical padding to the pressable wrapper and
sets the value on the text to zero. A first padding-only attempt left the title
row blank because `harmonyTitleText` inherits `flex:1`, and the wrapper's
default column direction collapsed the now-unpadded `Text`. The wrapper is now
an explicit row with centered cross-axis alignment, so `flex:1` grows the
title horizontally and the `Text` measures its `lineHeight` vertically. This
fix is retained in the current responsive HAP; the requester confirmed the
mobile-column padding fix.

## Responsive tablet/foldable layout

The Joplin JS bundle now selects its layout from the current RN window size:

| Tier | Window condition | `isHarmonyDesktopMode` | `isHarmonyDesktopLayout` | UI |
| --- | --- | --- | --- | --- |
| Compact | width < 769 or shortest side < 600 vp | false | false | Single-pane mobile UI + gesture drawer |
| Medium | width ≥ 769, width < 1025, shortest side ≥ 600 vp | false | true | Note list + note detail; mobile drawer remains |
| Expanded | width ≥ 1025, shortest side ≥ 600 vp | true | true | Permanent folder sidebar + note list + note detail |

The thresholds follow Joplin's `lg`/`xl` breakpoints and the shortest-side guard
keeps wide-but-short phone landscape in the compact tier. The requested target
for the expanded tier is this reference capture (taken before the responsive
split):

![Requester tablet three-pane reference](validation/2026-12-15-joplin-tablet-layout-reference.jpg)

Additional responsive patches:

- In the medium tier the split Notes pane now shows its hamburger button when
  `desktopMode` is false; expanded still uses the permanent sidebar.
- The desktop-only auto-close of the side menu is now guarded by
  `isHarmonyDesktopMode()`, so the medium-tier hamburger drawer does not close
  immediately after opening.
- The mobile title-row padding/row-wrapper fix is independent of these flags
  and remains applied at every tier.

RNOH 0.82.30 emits `didUpdateDimensions` from
`DeviceInfoTurboModule` after `windowSizeChange` and debounces window-size
events by 500 ms; Joplin already subscribes to `Dimensions` changes. Live
fold/unfold and rotation verification on device is still required, including
selected-note persistence and editing across a tier boundary.

### Preset note titles in the expanded tier

The requester's tablet recording showed the detail pane starting at the body
heading (`# Welcome to Joplin!`) while the phone kept the bold
`1. Welcome to Joplin!` title row:

![Tablet preset note missing its title](validation/2026-12-15-joplin-tablet-preset-title-missing.png)

The cause was the existing Joplin screen helper `shouldHideHarmonyTitle()`:

```js
return title === bodyTitle
  || (desktopMode && titleWithoutNumber === bodyTitle);
```

The expanded tier sets `desktopMode` true, and the five English preset notes
all have numbered titles whose body starts with the same heading without the
number. The second clause therefore hid their title rows only in the expanded
tablet/foldable tier; compact/medium windows and phones kept them.

`syncJoplinBundle.js` now replaces that return with `title === bodyTitle`.
Thus the layout tier no longer changes title visibility: numbered preset notes
show their title row on phones, medium, and expanded tablet views. Notes whose
title exactly equals the first body heading keep the previous suppression on
every tier. The phone behavior is unchanged, and the existing title-row
padding/row-wrapper fix applies to the restored tablet titles.

This final HAP awaits a signed tablet/foldable run.

## Essential native packages

Fifteen `@react-native-ohos` packages at the versions used by the reference
Joplin port are installed in `mobile-rn` and their HARs are pinned under
`mobile-entry/local-har/`:

- clipboard, netinfo, react-native-device-info, react-native-document-picker
- react-native-file-viewer, react-native-image-picker,
  react-native-inappbrowser-reborn, react-native-localize
- react-native-permissions, react-native-safe-area-context,
  react-native-share, react-native-sqlite-storage
- react-native-svg, react-native-webview, react-native-zip-archive

Their ArkTS `RNPackage` classes are passed through `RNPackagesFactory` to
`RNApp`; their C++ targets are added to the module CMake build and returned by
`PackageProvider.cpp`. All of them compiled and were packaged into the current
HAP. The root `oh-package.json5` override pins their RNOH dependency to the
local RNOH 0.82.30 HAR.

## JoplinHarmony bridge

The first Joplin native bridge slice is now compiled into the HAP:

- ArkTS `JoplinHarmonyPackage` registers `JoplinHarmony` and
  `RNGetRandomValues` via `RNPackagesFactory` and the page's `RNApp`
  configuration.
- The full `JoplinHarmonyModule` (1439 lines with provenance header) implements
  constants, filesystem, SQLite, crypto, HTTP, pickers, sharing and related
  calls. It compiles with capability/deprecation warnings from the upstream
  code.
- The C++ `JoplinHarmonyPackage`/`JoplinHarmonyTurboModule` method map and
  package provider are compiled into `librnoh_app.so`; native symbols for both
  classes are present in the HAP.
- The hello JS bundle now calls `NativeModules.JoplinHarmony.getConstants()`
  and displays the smoke result on the RN screen.

The dedicated hello bridge smoke test has not been run on device. The first
Joplin startup did reach the Joplin UI, but that only exercises startup path;
bridge methods still need targeted validation. The earlier hello runtime
capture predates the bridge port.

The `JoplinHarmonyTextPromptHost` is now part of the page overlay, and the
reference camera/microphone/network permissions were added to the module
manifest.

Remaining bridge work:

- `JoplinHarmonyWebView` is not registered; the reference host did not register
  it either.
- Method-level bridge testing (filesystem, SQLite, HTTP, pickers, share, etc.)
  and resolving broader RN/RNOH/Joplin feature compatibility.
- Bringing the full Joplin source tree into `mobile-rn` if the JS bundle must
  be modified.

See [JOPLIN_NATIVE_BRIDGE.md](JOPLIN_NATIVE_BRIDGE.md).

## What is in the mobile host

- `RnohEntryAbility` extends RNOH `RNAbility` and does not force an
  application color mode. It sets the immersive status-bar content color to
  white on window setup and re-applies it after configuration updates, since
  Joplin's dark top bar needs light glyphs in both themes.
- `pages/Index.ets` renders `RNApp` with `createRNPackages` and
  `ResourceJSBundleProvider`, registers custom icon fonts, and overlays the
  text-prompt host. It also dispatches back presses to the RN root and shows
  the RNOH debug error dialog. `MobileAppConfig.ets` selects Joplin or hello.
- `RNPackagesFactory.ets` returns the 15 native packages plus
  `JoplinHarmonyPackage`.
- `src/main/cpp/CMakeLists.txt` and `PackageProvider.cpp` provide the
  native `rnoh`/`rnoh_app` libraries, all native-package targets and the
  Joplin C++ bridge.
- `local-har/` pins RNOH, FFrt and the 15 native-package HARs.

The RNOH 0.82 surface path is `RNApp` → `RNSurface` → `ContentSlot`
(`NodeContent`), not the legacy XComponent NODE surface. See
[RNOH_SPIKE.md](RNOH_SPIKE.md) for the upstream reference and the
RN/RNOH/Joplin version caveat.

## Mobile color mode and status bar

The pre-fix capture shows Joplin's dark mobile top bar with black status-bar
glyphs ([screenshot](validation/2026-12-16-joplin-mobile-statusbar-before.jpg)).
The host had forced `COLOR_MODE_LIGHT` at application level, so the app could
not follow a system dark-mode setting and the immersive status bar kept
light-mode glyph styling.

Joplin's top bar is dark in both its light and dark themes, and its root view
requests `light-content` status-bar content. This follows the status-bar
guidance in Huawei's [dark mode adaptation best practices](https://developer.huawei.com/consumer/en/doc/best-practices/bpta-dark-mode-adaptation#section1618831013284).
The mobile host now:

- leaves the application color mode on the system setting and publishes the
  current `Configuration.colorMode` to Joplin through
  `JoplinHarmony.getSystemColorMode()`; the shared `JoplinSystemColorMode`
  state is refreshed on ability creation, window setup, configuration updates
  and foreground;
- provides light and dark color resources for the launch-window background,
  RNOH root surface and native text-prompt overlay, and uses resources for the
  prompt's surface, text, input background, placeholder and scrim;
- calls `Window.setWindowSystemBarProperties({ statusBarContentColor: '#FFFFFF' })`
  from `RnohEntryAbility.onWindowSetup()` and re-applies it after
  `onConfigurationUpdate()`;
- does not set `statusBarColor`, so the Joplin top bar remains the immersive
  background behind the glyphs.

The content color is intentionally white in both system modes rather than
being inverted by color mode: Joplin's surface behind the status bar is dark
even in light mode. The build only changes the glyph color; it does not add a
separate status-bar background.

The `dark` resource qualifier follows Huawei's
[dark/light color adaptation guidance](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/ui-dark-light-color-adaptation):
the system resource matching uses the dark values for the host UI while
Joplin's own automatic theme receives the same system mode through the host
bridge. The host root no longer leaves the ArkUI surface unstyled, and the
native text prompt no longer hard-codes light backgrounds, text or input
colours.

The requester's system-dark capture showed the Joplin interface and
`Preferred light theme` still light after the earlier dark-resource and RNOH
`Appearance` build. The current staged Joplin mobile bundle therefore polls
`JoplinHarmony.getSystemColorMode()` every 250 ms. While Joplin's automatic
theme setting is enabled, it sets `preferredLightTheme` to Dark (`2`) in dark
mode and Light (`1`) in light mode, sets `theme` to the preferred dark theme
or Light accordingly, and refreshes the open settings screen's local state.
The host refreshes the mode on configuration changes and on foreground, so a
live system toggle reaches the renderer. This mirrors the desktop host-file
theme bridge. Joplin's saved `Automatically switch theme to match system
theme` setting must remain enabled; the current bundle defaults it to enabled.

Verification: `CompileArkTS` and `PackageHap` succeeded for
`mobile_entry-default-unsigned.hap` (92,600,640 bytes); only `SignHap` failed
for the sandbox permission limitation. The rebuilt HAP resource index contains
the light and dark host color names and the dark values, and the archive
contains the updated native prompt host and RNOH root page. Its
`joplin.bundle.harmony.js` contains one
`ohos-mobile-theme-sync:` and one `ohos-mobile-theme-screen-sync:` marker,
`modules.abc` contains `JoplinSystemColorMode` and `getSystemColorMode`, and
`libs/arm64-v8a/librnoh_app.so` contains the new native method name. A signed
device run has not been performed for this change. The requester must confirm
that toggling system dark mode while Joplin is running and after a restart
switches the active theme and `Preferred light theme` to Dark and back to
Light, and that the launch window, RNOH root surface and native text prompt
follow. The previously light-only native text-prompt overlay and launch-window
background have dark variants; the text-prompt host and root page no longer
hard-code light colors.

## Earlier RNOH hello runtime evidence (This PC)

The requester signed and launched the new `mobile_entry` module from DevEco
Studio on This PC:

![RNOH spike running on This PC](validation/2026-12-15-devEco-rnoh-spike-launch.jpg)

The window shows:

```text
Joplin for HarmonyOS
React Native + RNOH mobile spike
RN 0.82.1 · RNOH 0.82.30 · ContentSlot surface
```

The DevEco output includes `aa start -a RnohEntryAbility -b com.appfactory.joplin`
with a successful launch. This verifies the RNOH/Hermes runtime, the bundled
React Native JS and the ContentSlot surface together. It does not verify
Joplin `app-mobile`, phone/tablet device routing, or the desktop Electron
runtime.

The hello launch evidence predates staging the Joplin JS assets, the bundle
selector and the JoplinHarmony bridge. The Joplin-active HAP was subsequently
signed and launched; its first UI run is recorded under **Joplin startup
validation**.

## Earlier Phase 1 verification (historical)

Before the RNOH integration, the two Phase 1 stub abilities were signed,
installed and launched from DevEco Studio on **This PC**:

![DevEco run of desktop_entry](validation/2026-12-15-devEco-desktop_entry-launch.jpg)

![DevEco run of mobile_entry](validation/2026-12-15-devEco-mobile_entry-launch.jpg)

The DevEco output shows `desktop_entry-default-signed.hap` being installed and
`aa start -a ElectronEntryAbility -b com.appfactory.joplin`, plus
`aa start -a RnohEntryAbility -b com.appfactory.joplin` for the mobile module.
Those launches displayed the Phase 1 *Desktop entry skeleton* and *Mobile
entry skeleton* pages. The mobile page has since been replaced by the RNOH
host, so this evidence no longer validates the current mobile UI.

The Phase 1 combined `.app` was inspected then: it contained both HAPs, with
`pack.info` mapping `desktop_entry-default` to `["2in1"]` and
`mobile_entry-default` to `["phone","tablet"]`.

## Static checks

```bash
python3 tools/check_app.py
# Checked 13 .ets files in 2 entry modules and 2 HAR modules
# Skipped 148 vendored Electron-runtime ArkTS files in desktop_entry, web_engine (Hvigor is authoritative)
# 0 errors, 0 warnings
```

The checker validates active modules and disjoint entry device types,
manifests, ability/page files, local source-module and HAR dependencies,
app-level resources and first-party ArkTS imports/structure/forbidden
constructs. The Electron runtime and its Joplin host adaptations are vendored
ArkTS; their source-rule scan is skipped and Hvigor is the compile authority.
The checker also verifies that the packaged Joplin Desktop renderer contains
the HarmonyOS system-theme preference patch and hides Joplin's duplicate tray
Quit. It also checks that the status-bar adapter omits hidden and title-less
menu items (including separators), that the Joplin ability stage publishes a
quit request and returns `CANCEL` to avoid force-terminating Electron, and that
the Electron main-process bridge consumes the marker through Joplin's wrapper
quit method. For mobile, it verifies the host color-mode bridge and forwarding,
the complete light/dark color resource set, the resource-driven native root
and text-prompt surfaces, and the Joplin bundle's host-theme-sync and
settings-refresh patch markers.
Native build and native library packaging are validated by Hvigor/CMake, not
by this Python checker.

## Not verified

1. **Responsive tablet/foldable layout** — the rebuilt mobile HAP with the
   769/1025 width tiers, medium-tier menu patches and system-following
   color-mode/status-bar fix, host color-mode bridge, new dark host resources
   and Joplin theme-sync patch has not yet been signed/run. Earlier signed
   runs reached Joplin but exposed the fixed
   desktop sidebar and a vertically clipped note title; the title fix was
   confirmed by the requester for the mobile layout. Medium/expanded
   rendering, the medium hamburger, the restored preset-note title rows, and
   fold/resize transitions remain unverified.
2. **Phone/tablet device routing** — the mobile HAP has not been exercised on a
   phone or tablet.
3. **Joplin bridge method smoke test** — the `JoplinHarmony` bridge is
   compiled and registered, but the hello-bundle smoke result has not been
   run. It can be reached by temporarily setting `useJoplinApp = false`.
4. **RN/RNOH/Joplin/Expo compatibility** — the active Joplin bundle is built
   for RN 0.81.6 and the host uses RNOH 0.82.30; startup works, but
   feature-level native/JS compatibility and any missing Expo native modules
   remain unverified.
5. **Desktop Electron host** — a signed desktop HAP opened the Joplin Desktop
   UI, and the overlay-free build has been produced. The requester confirmed
   that the host state-file theme bridge makes Joplin's automatic theme and
   `Preferred light theme` follow HarmonyOS dark/light mode. A following signed
   test made the native menu labels and popup menus switch with the theme, but
   the menu strip kept the window background from launch. The current HAP adds
   BrowserWindow background synchronization alongside the nativeTheme override
   and has not yet been signed/run. The requester also reported duplicate
   system-tray `Quit` entries; the HarmonyOS-managed bottom Quit cannot be
   removed, so the current HAP hides Joplin's own upper Quit and omits the
   title-less Joplin separator row. A follow-up capture showed the platform
   Quit leaving Joplin open.
   A first fix forced HarmonyOS termination after requesting Electron exit, but
   the requester reported that Joplin crashed after closing from the taskbar.
   The current HAP instead signals Joplin's Electron main process to run
   Joplin's own quit path and returns `CANCEL` from the OS pre-close, avoiding a
   forced termination overlapping Electron's shutdown; a signed rerun must
   confirm that the platform Quit closes Joplin without a crash and that the
   tray no longer shows the blank separator row. Editing and saving, file
   dialogs, native Node addons,
   tray/minimize behavior, window resizing and restart persistence remain
   unverified; clipboard paste now follows Electron's normal path.
6. **Combined signed `.app`** — not rebuilt after the RNOH and Electron
   integrations and not signed.

Checklist for the next device session:

```text
[x] (pre-bridge HAP) Sign and run mobile_entry from DevEco Studio
[x] (pre-bridge HAP) Confirm the screen shows:
      Joplin for HarmonyOS
      React Native + RNOH mobile spike
      RN 0.82.1 · RNOH 0.82.30 · ContentSlot surface
[x] (pre-bridge HAP) No white screen/native crash observed in the RNOH spike
[x] Signed run reached the Joplin app UI (pre-layout-patch HAP)
[x] Identified permanent side menu as the community bundle's Harmony desktop-mode layout
[x] Patched the staged Joplin bundle to the standard mobile layout and rebuilt the HAP
[x] Identified clipped title row as an RNOH text-padding measurement issue
[x] Reworked the title row to move padding to a row-layout wrapper after the padding-only attempt left it blank
[x] Requester confirmed the mobile-column padding fix
[x] Identified tablet expanded-mode title suppression as the layout-dependent duplicate-title rule
[x] Removed the layout-dependent title-hide comparison and rebuilt the HAP
[x] Integrated the HarmonyOS Electron runtime and Joplin Desktop payload into desktop_entry
[x] Kept native-lib collection scoped to desktop_entry so the mobile HAP stays ~93 MB
[x] Signed desktop HAP reached the Joplin Desktop UI through the XComponent host
[x] Added startup/configuration nativeTheme sync (the signed build using only that path still did not switch Joplin on device)
[x] Added the host color-mode state file and Joplin main-bridge adapter that supplies the mode independently of nativeTheme
[x] Patched the packaged Joplin renderer so Preferred light theme follows the system while auto-switching is enabled
[x] Requester confirmed Joplin's automatic theme and Preferred light theme follow HarmonyOS dark/light after the host-file bridge
[x] Added Electron nativeTheme.themeSource override for Chromium-native menu bar and popup menus, loaded before main.bundle.js
[x] Added BrowserWindow background sync (#fff light / #333 dark) so the native menu strip follows the mode
[x] Hid Joplin's own duplicate tray Quit; the host skips hidden and title-less menu items so only Open Joplin and the platform separator/Quit remain
[x] Replaced forced dock/system-tray termination with a host-to-Electron quit-request marker that invokes Joplin's own quit flow
[ ] Re-sign/run the responsive HAP and confirm compact layout is unchanged:
      menu closed at rest; hamburger/gesture drawer; no permanent sidebar
      note title remains fully visible above its divider
[ ] Confirm medium layout (e.g. 800x800): note list + note, working hamburger
      drawer that stays open, no permanent sidebar
[ ] Confirm expanded layout (e.g. 1280x800): sidebar + note list + note, as in
      docs/validation/2026-12-15-joplin-tablet-layout-reference.jpg
[ ] Confirm preset notes 1–5 show their bold title rows in the tablet detail pane
[ ] Fold/unfold and rotate; confirm selected note/folder persists
[ ] Edit across a fold/unfold; confirm no unsaved text is lost
[ ] Confirm the layout switches back cleanly from expanded to compact
[ ] Toggle system dark mode while Joplin is running and after a restart; confirm the active theme and the Appearance screen's Preferred light theme switch to Dark and back to Light, and that the launch window, RNOH root surface and native text prompt follow
[ ] If gesture handling still fails, capture the RNOH touch/gesture diagnostics
[ ] If startup fails, retry with useJoplinApp = false to isolate the RNOH/bridge path
[x] Essential native packages, fonts/assets, permissions and prompt host installed
[x] MobileAppConfig.useJoplinApp = true
[x] Added base/dark mobile color resources for the launch window, RNOH root surface and native text prompt
[x] Added the host color-mode bridge and patched Joplin's mobile auto-theme to synchronize the active theme and Preferred light theme with the system
[ ] Install the signed HAP/app on a phone and a tablet and verify device routing
[ ] Re-sign/run the current desktop build on a HarmonyOS PC / 2-in-1:
      Joplin Desktop UI renders through the XComponent; no host Paste overlay
      menu strip is white in light mode and dark in dark mode; tabs stay readable and dropdown menus follow the same mode
      system-tray menu shows Open Joplin and only the platform-managed Quit, with the platform separator; no blank menu item
      pressing the platform-managed Quit closes the Electron Joplin app through its own quit path without a crash
      Joplin's File > Quit still shows its sync check and window close still minimizes to the tray
      notes open/save; titlebar, menus and input work
      Markdown/open-file URI handling forms a note
      standard clipboard paste, tray/close-to-tray, minimize/restore and resize work
      data survives an app restart
[ ] Resolve the RN/RNOH/Joplin version alignment
[ ] Bring the full Joplin source tree into mobile-rn for future JS builds
```

The previous native prototype's build and device-runtime limitations are
preserved in
[`prototype/native-arkui/docs/BUILD_VERIFICATION.md`](../prototype/native-arkui/docs/BUILD_VERIFICATION.md).
