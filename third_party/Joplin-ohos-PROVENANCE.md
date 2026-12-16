# Joplin Desktop Electron payload provenance

The `desktop_entry` and `web_engine` modules assemble a HarmonyOS Electron host
from a locked runtime template and copy the Joplin Desktop application payload
from the community HarmonyOS PC port. The desktop application is **not rebuilt
from the upstream Joplin source tree in this workspace**; it is a prebuilt
AGPL application payload. This file records the exact inputs so the staged
files can be traced and refreshed.

## Inputs

| Input | Source | Identity |
| --- | --- | --- |
| HarmonyOS Electron HAP template | [electerm-harmony v0.0.1](https://github.com/electerm/electerm-harmony/releases/tag/v0.0.1), archive `electron40_hap_electron_v40.0.0_20260629.tar.gz` | SHA-256 `2aa90f983ac699be4389b66e10775094b9a5c4da99dc193a3ad213abe7c8c8a5`; measured runtime Electron 40.1.0 / Chromium 144 / Node 24.11.1 / ABI 143 |
| Electron adapter source | [CPF-Electron/Electron](https://atomgit.com/CPF-Electron/Electron) | HarmonyOS Electron adaptation and host `web_engine`; Electron license is preserved in [`Electron-LICENSE.txt`](Electron-LICENSE.txt) |
| Joplin Desktop application payload | [ohos-electron/Joplin-ohos](https://atomgit.com/ohos-electron/Joplin-ohos), release v3.7.24-ohos-dev.8, HAP `Joplin-ohos-3.7.24-dev.8-arm64-signed.hap` | HAP SHA-256 `0df36a99c5fcf6599cb9383e1ac3bef5a4392b6cc18547ef1157db2d4c677bf6`; app payload `resources/resfile/resources/app` and 98 AArch64 native libraries copied from that HAP |
| Joplin upstream | [laurent22/joplin](https://github.com/laurent22/joplin) v3.7.24 | commit `20301fdae662c52eae22ba6b2f008e83a00fd5bf`; AGPL-3.0-or-later |

The Joplin-ohos release also publishes the matching
[`Joplin-ohos-source-v3.7.24-dev.8.zip`](https://atomgit.com/ohos-electron/Joplin-ohos/releases/download/v3.7.24-ohos-dev.8/Joplin-ohos-source-v3.7.24-dev.8.zip)
source snapshot and a `SHA256SUMS.txt`; the Joplin payload, including its own
`LICENSE`, is retained under
`web-engine/src/main/resources/resfile/resources/app/`.

## Host adaptations taken from Joplin-ohos

The Joplin-specific host code was applied to the unmodified runtime template
using the reference port's own transforms:

- `scripts/patch-runtime-activation.cjs` — foreground a minimized Electron
  ability by reactivating it instead of only calling `showWindow`.
- `scripts/patch-runtime-integration.cjs` — dialog URI staging, Markdown file
  open handling, `joplin://` delivery and shortcut handling, and the
  `JoplinFileAccess.ets` helper.
- `scripts/prepare-app-hap.cjs` — the reference logic for the `joplin://` and
  Markdown URI entries; this project also follows its minimal permission set.

## Changes made for this project

- The entry module id was changed from `electron` to `desktop_entry`; its
  device type list is `2in1`. `web_engine` remains a HAR module.
- The bundle identity and launcher label remain the app's own; the active
  launcher and splash assets use the official Joplin brandmark/lockup recorded
  in [`JoplinBrand/README.md`](JoplinBrand/README.md).
- Permissions are limited to `INTERNET`, `GET_NETWORK_INFO` and
  `PREPARE_APP_TERMINATE`, matching the reference release.
- The font/configuration and sample-app resources of the generic runtime
  template are not used; the desktop application resources and native
  libraries are the Joplin-ohos release payload.
- The reference port's floating PasteButton overlay
  (`JoplinPasteButton.ets`, `JoplinPasteController.ets`) and its Ctrl+V
  interception were removed. `WebWindow` and `WebNodeHandleWindow` match the
  base runtime layout and render only the Electron surface. Clipboard paste
  now follows Electron's normal path.
- The desktop host writes the active HarmonyOS color mode to
  `joplin-system-theme.json` at startup and on configuration changes, and also
  pushes it into Electron's native theme. A local main-process adapter,
  `resources/app/ohos-system-theme.cjs`, is loaded before `main.bundle.js` and
  supplies the host mode to Joplin's automatic-theme bridge and theme events.
  It also sets Electron's `nativeTheme.themeSource` for Chromium-native menu
  bar and popup menus, and updates BrowserWindow backgrounds so the native menu
  strip follows the mode, because the nativeTheme-based path did not switch
  Joplin on the signed device build. The same adapter polls
  `joplin-quit-request.json` markers published by the desktop entry and calls
  Joplin's own wrapper `quit()` so a dock/system-tray Quit follows Electron's
  normal shutdown instead of forcing HarmonyOS termination.
- The packaged Joplin Desktop renderer bundle
  (`resources/app/main-html.bundle.js`) carries a local patch applied by
  `tools/patch_joplin_desktop_theme.py`: with Joplin's automatic theme
  switching enabled, `handleThemeAutoDetect()` sets `Preferred light theme` to
  theme id `2` (`Dark`) in system dark mode and id `1` (`Light`) in system
  light mode. This intentionally makes that saved preference track HarmonyOS
  dark mode; it is a project-specific deviation from upstream Joplin. The same
  patch adds a lifecycle refresh to the Appearance screen so its visible theme
  controls update while open. Re-apply the script after replacing the Joplin
  Desktop payload, and retain `ohos-system-theme.cjs` plus its `main-ohos.cjs`
  require line.
- The packaged renderer also hides Joplin's own system-tray `Quit` entry,
  because HarmonyOS appends its own system-managed `Quit` to the menu. This
  patch is applied by
  `tools/patch_joplin_desktop_tray.py` after replacing the payload. The
  HarmonyOS host's `web-engine/src/main/ets/adapter/StatusBarManager.ets` was
  also changed to omit hidden and title-less menu items before sending the tray
  menu to the status bar service; Joplin's separator is therefore not shown as
  a blank menu item. The platform's own separator and bottom `Quit` remain, and
  that Quit cannot be removed from app code.
- The desktop entry's
  `src/main/ets/Application/AbilityStage.ets` overrides
  `onPrepareTerminationAsync` to publish a local
  `joplin-quit-request.json` marker through
  `src/main/ets/utils/JoplinQuitSignal.ets`, then returns `CANCEL`. The Electron
  main-process adapter consumes the marker and calls Joplin's own wrapper
  `quit()`, letting Electron close itself rather than having HarmonyOS
  force-terminate it. An earlier version requested Electron exit and returned
  `TERMINATE_IMMEDIATELY`; it was reported to crash Joplin and was removed.
  Window-close and minimize-to-tray behavior are unchanged.

The Joplin application payload and native binary payload remain subject to
their original licenses and to Joplin's AGPL source-offer requirements. This
workspace is not a substitute for the upstream source offer.
