# Joplin native bridge and RNOH packages

## Status

The `JoplinHarmonyPackage` / `JoplinHarmonyModule` bridge, its prompt host and
the 15 essential `@react-native-ohos` native packages are compiled and
registered in the mobile host. Joplin's prebuilt bundle is now the active RN
app (`MobileAppConfig.useJoplinApp = true`). The first signed Joplin run
reached the app UI. It exposed the community bundle's fixed desktop-style
sidebar; `npm run sync:joplin` now gates the desktop layout by window width
(compact phone, medium two-pane, expanded three-pane) and makes the medium
hamburger drawer usable. A later capture showed the note title row clipped by
RNOH's vertical-padding measurement; the sync step also moves that spacing to
a row-layout title wrapper. The expanded tier no longer applies the
desktop-only duplicate-title suppression, so numbered preset notes keep their
title rows on tablets/foldables too. The responsive HAP awaits a signed re-run.

## Source and provenance

The bridge implementation comes from the community
[`OpenHarmonyPCDeveloper/ohos_joplin`](https://atomgit.com/OpenHarmonyPCDeveloper/ohos_joplin)
port and is adapted to this project's RNOH 0.82 / API 26 host. Joplin's
bridge code is AGPL-3.0-or-later; the referenced native libraries retain
their own licenses (see [CREDITS.md](CREDITS.md)).

Files under `mobile-entry`:

| File | Role |
| --- | --- |
| `src/main/ets/rn/JoplinHarmonyPackage.ets` | ArkTS `RNPackage` registering the `JoplinHarmony` and `RNGetRandomValues` UI turbo modules |
| `src/main/ets/rn/JoplinHarmonyModule.ets` | ArkTS `UITurboModule` implementation (constants, theme mode, filesystem, SQLite, crypto fallbacks, HTTP, pickers, sharing, speech/audio, etc.) |
| `src/main/ets/utils/JoplinSystemColorMode.ets` | Shared light/dark mode state updated by `RnohEntryAbility` and returned to Joplin through `getSystemColorMode()` |
| `src/main/ets/utils/JoplinShortcutActions.ets` | Pending `newNote`/`newTodo` launcher actions recorded from shortcut Wants and consumed through the bridge |
| `src/main/ets/rn/JoplinHarmonyTextPromptService.ets` | ArkTS service used by `promptForText` |
| `src/main/ets/rn/JoplinHarmonyTextPromptHost.ets` | ArkUI prompt overlay registered by the page |
| `src/main/cpp/JoplinHarmonyPackage.h` | C++ package and turbo-module factory delegate |
| `src/main/cpp/JoplinHarmonyTurboModule.h/.cpp` | C++ `ArkTSTurboModule` method metadata/forwarding for the bridge |
| `src/main/cpp/compat/assert.h` | Compatibility header from the reference host |

`RNPackagesFactory.ets` receives the `UIAbilityContext` from `pages/Index.ets`
and constructs `JoplinHarmonyPackage` after the 15 native packages.
`PackageProvider.cpp` returns the C++ packages, and the host CMake build
compiles the bridge and native-package targets.

The runtime chain is:

```text
JS NativeModules.JoplinHarmony
  → C++ JoplinHarmonyTurboModule (methodMap in JoplinHarmonyTurboModule.cpp)
  → ArkTSTurboModule forwarding
  → ArkTS JoplinHarmonyModule (UITurboModule)
  → HarmonyOS kits/filesystem
```

`JoplinHarmonyModule.getConstants()` supplies:

- `appVersion`, `bundleIdentifier`
- `appDirectoryPath`, `cacheDirectoryPath`, `externalDirectoryPath`
- `platformArch`, `osVersion`, `platformVersion`
- `webViewVersion`

`JoplinHarmonyModule.getSystemColorMode()` is a synchronous method that returns
`dark`, `light` or `unspecified`. `RnohEntryAbility` refreshes the shared
`JoplinSystemColorMode` state on creation, window setup, configuration changes
and foreground. The packaged Joplin mobile theme auto-detect polls this method
every 250 ms and, while Joplin's automatic theme setting is enabled, updates
the active theme and `Preferred light theme` (Dark in dark mode, Light in light
mode).

`JoplinHarmonyModule.consumeShortcutAction()` is a synchronous method that
returns the next queued `newNote`/`newTodo` launcher action or an empty string.
The static shortcuts in
`src/main/resources/base/profile/shortcuts_config.json` launch
`RnohEntryAbility` with a `quickAction` want parameter. The ability records it
in `onCreate` and `onNewWant`; the patched Joplin bundle polls
`JoplinHarmony.consumeShortcutAction()` every 250 ms and executes Joplin's own
`newNote` command through `CommandService`.

## Essential RNOH packages

These packages are pinned as local HARs in `mobile-entry/local-har/`, installed
from their matching npm packages, and registered on both sides of RNOH:

| Package | ArkTS package class | Native library |
| --- | --- | --- |
| `@react-native-ohos/clipboard` | `ClipboardPackage` | `librnoh_clipboard.so` |
| `@react-native-ohos/netinfo` | `NetInfoPackage` | `librnoh_netinfo.so` |
| `@react-native-ohos/react-native-device-info` | `RNDeviceInfoPackage` | `libdevice_info.so` |
| `@react-native-ohos/react-native-document-picker` | `DocumentPickerPackage` | `librnoh_document_picker.so` |
| `@react-native-ohos/react-native-file-viewer` | `RNFileViewerPackage` | `librnoh_file_viewer.so` |
| `@react-native-ohos/react-native-image-picker` | `ImagePickerViewPackage` | `librnoh_image_picker.so` |
| `@react-native-ohos/react-native-inappbrowser-reborn` | `RNInAppBrowserPackage` | `librnoh_inappbrowser_reborn.so` |
| `@react-native-ohos/react-native-localize` | `RNLocalizePackage` | `librnoh_localize.so` |
| `@react-native-ohos/react-native-permissions` | `PermissionsPackage` | `librnoh_permissions.so` |
| `@react-native-ohos/react-native-safe-area-context` | `SafeAreaViewPackage` | `librnoh_safe_area.so` |
| `@react-native-ohos/react-native-share` | `RNSharePackage` | `librnoh_share.so` |
| `@react-native-ohos/react-native-sqlite-storage` | `SQLitePluginPackage` | `librnoh_sqlite_storage.so` |
| `@react-native-ohos/react-native-svg` | `SvgPackage` | `librnoh_svg.so` |
| `@react-native-ohos/react-native-webview` | `WebViewPackage` | `librnoh_webview.so` |
| `@react-native-ohos/react-native-zip-archive` | `ZipArchivePackage` | prebuilt minizip libs from its HAR |

The host page also registers Joplin's icon fonts, loads its rawfile
assets/fonts, overlays the prompt host and declares the reference
camera/microphone/network permissions.

## Smoke test

The hello JS bundle contains a bridge smoke check that calls
`NativeModules.JoplinHarmony.getConstants()` and displays:

```text
JoplinHarmony bridge: linked
bundle: com.appfactory.joplin
```

The current bundle selection is Joplin, so this screen is only visible after
temporarily setting `MobileAppConfig.useJoplinApp = false`. The first Joplin
startup reached the app UI, but the dedicated hello smoke screen and
method-level bridge checks have not been run.

## Still missing or unverified

- `JoplinHarmonyWebView` is not registered. The reference host did not
  register it either, but its porting notes list WebView injection/messaging
  as unfinished.
- The full Joplin source tree is not in `mobile-rn`; the current bundle is the
  community prebuilt one plus the explicit responsive-layout, medium-menu,
  title-row and host theme-sync patches in `scripts/syncJoplinBundle.js`.
- RN 0.81.6 (Joplin bundle) startup works against RNOH 0.82.30, but
  feature-level compatibility is still being verified.
- Additional native/Expo JS dependencies may surface during feature testing.
- The reference port documents unimplemented/limited areas such as audio
  recording, speech-to-text, WebView injection, OAuth redirect capture and
  native crypto delegation.
- Medium/expanded layout rendering, the restored preset-note title rows,
  fold/unfold transitions, editing across a layout switch, phone/tablet routing
  remain unverified. The desktop Electron host is now built and packaged, but
  its signed device run also remains unverified.

See [BUILD_VERIFICATION.md](BUILD_VERIFICATION.md) for build results and
[RNOH_SPIKE.md](RNOH_SPIKE.md) for the compatibility/diagnostic plan.
