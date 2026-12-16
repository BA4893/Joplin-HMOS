# desktop_entry — HarmonyOS Electron host for Joplin Desktop

`desktop_entry` is the 2-in-1 entry HAP (`deviceTypes: ["2in1"]`). It hosts
Joplin's **Electron Desktop** application using the HarmonyOS-adapted Electron
runtime. The mobile entry hosts Joplin's React Native application through
RNOH instead.

## Runtime chain

```text
EntryAbility (EntryAbility.ets)
  -> WebAbility + WebAbilityStage from web_engine
  -> pages/Index.ets
  -> WebWindow.ets
       XComponent({ type: SURFACE, libraryname: "adapter" })
  -> libadapter.so -> libelectron.so (Electron 40.1.0)
  -> Electron main process: resfile/resources/app/main-ohos.cjs
  -> Joplin Desktop 3.7.24 renderer
```

The XComponent uses the HarmonyOS native surface. Some other runtime windows use
the runtime's ContentSlot/embedded paths, but the main Electron window is
rendered through this XComponent chain. `web-engine/src/main/ets` contains the
runtime's ArkTS host, native bindings, adapters and the Joplin host adaptations
(Markdown file staging and `joplin://` delivery). The reference port's
floating PasteButton overlay is not included; the window renders only the
Electron content.

The host follows HarmonyOS light/dark mode by writing
`joplin-system-theme.json` at startup and on configuration changes. Electron's
`nativeTheme` path did not switch Joplin in the signed device build, so the
Joplin payload also carries `resources/app/ohos-system-theme.cjs`, loaded from
`main-ohos.cjs` before `main.bundle.js`, which feeds the saved mode into
Joplin's automatic-theme bridge and sets Electron's `nativeTheme.themeSource`
for the native menu bar, dropdown menus and dialogs. The adapter also updates
each Joplin window background so the native menu strip follows the same mode.
With
`Tools > Options > General > Appearance > Automatically switch
theme to match system theme` enabled, the packaged Joplin renderer also updates
`Preferred light theme` to `Dark` while HarmonyOS dark mode is on and to
`Light` while it is off. This preference is therefore system-managed while
automatic switching is on; a custom light theme requires turning automatic
switching off. The open Appearance screen is also refreshed when the mode
changes. The renderer change is applied by
[`../tools/patch_joplin_desktop_theme.py`](../tools/patch_joplin_desktop_theme.py)
and must be re-run after replacing the Joplin payload; keep
`ohos-system-theme.cjs` and its `main-ohos.cjs` require line as well.

HarmonyOS adds a system-managed `Quit` to the system-tray context menu.
Joplin's own tray `Quit` is therefore marked hidden by
[`../tools/patch_joplin_desktop_tray.py`](../tools/patch_joplin_desktop_tray.py),
and the status-bar adapter skips hidden and title-less menu items. Joplin's
separator therefore no longer appears as an empty item; `Open Joplin`, the
platform's own separator and its bottom `Quit` remain. That system Quit cannot
be removed from app code.

A dock/system-tray `Quit` reaches the app through the application-level
pre-close callback. The module's
[`src/main/ets/Application/AbilityStage.ets`](src/main/ets/Application/AbilityStage.ets)
overrides `onPrepareTerminationAsync` to write a local
`joplin-quit-request.json` marker through
[`JoplinQuitSignal.ets`](src/main/ets/utils/JoplinQuitSignal.ets), then returns
`CANCEL`. The Electron main-process bridge
[`ohos-system-theme.cjs`](../web-engine/src/main/resources/resfile/resources/app/ohos-system-theme.cjs)
consumes the new marker and calls Joplin's own main-process `quit()` method,
which runs Joplin's exit cleanup and an ordinary Electron `app.quit()` with the
usual renderer save/reply handshake. Joplin therefore exits itself; HarmonyOS
is not allowed to force-terminate it mid-shutdown.

An earlier version requested Electron exit and then returned
`TERMINATE_IMMEDIATELY`. The requester reported that Joplin crashed after
closing from the taskbar in that build, so the forced termination path was
removed. Window close still uses the UIAbility pre-close path and keeps
Joplin's minimize-to-tray behavior. Joplin's application-menu `File > Quit`
still uses its sync check; the platform item does not.

## Contents

- `src/main/ets/entryability/EntryAbility.ets` — main launcher UIAbility. The
  entry module also carries the Electron runtime's auxiliary
  `BrowserAbility`, `StatelessAbility` and `TaskManagerAbility`, plus the
  runtime's status-bar/embedded extension abilities. Its launcher skill is a
  dedicated `entity.system.home` filter advertising both legacy
  `action.system.home` and modern `ohos.want.action.home`; the file/URI
  filters are separate skills.
- `src/main/ets/Application/AbilityStage.ets` and
  `src/main/ets/utils/JoplinQuitSignal.ets` — the application-level pre-close
  handling and the local quit-request publisher that hands a dock/system-tray
  Quit to Joplin's Electron quit flow.
- `libs/arm64-v8a/` — 98 AArch64 native libraries and Electron N-API addons
  required by Electron and Joplin. The 182 MB `libelectron.so` is larger than
  GitHub's 100 MB per-file limit and is not committed; the root
  `tools/prepare_prebuilts.py` restores it from the pinned Electron runtime
  archive.
- `../web-engine/` — the `web_engine` HAR module containing the Electron host
  source and `src/main/resources/resfile/` (Electron runtime resources plus
  the Joplin Desktop application under `resources/app`).
- `build-profile.json5` — sets `nativeLib.collectAllLibs` at the **module**
  level. This is required to package the `.node` addons and the other non-`.so`
  files in `libs/arm64-v8a/`. Setting it at product level makes the sibling
  mobile HAP collect all Electron and RNOH libraries and grow to roughly
  588 MB; keep it scoped to this module.

## Build

```bash
export DEVECO_SDK_HOME=<toolchain>/sdk
export NODE_PATH=<directory containing @ohos/hvigor and @ohos/hvigor-ohos-plugin>
ohpm install --all
hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
```

Before a fresh desktop build, follow the two large-prebuilt setup steps in the
root [README](../README.md#build) (`npm install` in `mobile-rn` and
`python3 tools/prepare_prebuilts.py`). They restore the oversized RNOH HAR and
`libelectron.so`.

`desktop_entry` supports only `2in1` (PC) targets. If a phone is the selected
device while this module is active, Hvigor rejects the build in `PreBuild` with
`00303214 Configuration Error: Required device type: phone, current module
device type: 2in1`. Select a 2-in-1 device such as **This PC** before running,
or use **Build > Build Hap(s)**/the CLI for an artifact-only build. For
phone/tablet execution, switch the DevEco run configuration to `mobile_entry`.
Do not widen `desktop_entry` to `phone`; it is the Electron desktop HAP, and
`mobile_entry` already owns the phone entry.

The unsigned artifact is
`desktop-entry/build/default/outputs/default/desktop_entry-default-unsigned.hap`.
Signing credentials are intentionally not stored in this repository; configure
a signing profile in DevEco Studio and sign the HAP there with a profile that
includes the target device.

If the Joplin Desktop payload is refreshed, run
`python3 tools/patch_joplin_desktop_theme.py` and
`python3 tools/patch_joplin_desktop_tray.py` from the project root before
building. Retain `resources/app/ohos-system-theme.cjs`, its `main-ohos.cjs`
require line and the hidden/title-less item filtering in the status-bar adapter.
`python3 tools/check_app.py` reports an error if the local theme/tray patches,
the host-file theme bridge, the hidden/title-less tray-item filter, the
quit-request publisher or the ability stage/Electron bridge quit handoff is
missing.

The project target SDK is 26.0.1. The Joplin application payload was built by
the upstream port with API 24 and exercised there on HarmonyOS 7.0 / API 26 /
ARM64. A signed run opened the Joplin Desktop UI through this host. A later
signed build with the Electron native-theme theme sync still did not follow
HarmonyOS dark mode. The requester then confirmed that the host-file bridge
build makes Joplin's automatic theme and `Preferred light theme` follow the
system. The same screenshots showed Electron's native menu bar and popup menus
still light in dark mode. A following signed test made the menu labels and
popup menus switch with the theme, but the menu strip kept the window
background from launch. The current host build also synchronizes BrowserWindow
backgrounds and awaits a signed device rerun. The requester's tray capture then
showed two `Quit` entries; the bottom one is system-managed and cannot be
removed by the app. The current host hides Joplin's own upper `Quit` and omits
Joplin's title-less separator, so `Open Joplin` and the platform separator and
`Quit` are the only tray entries; it awaits a signed device rerun for this and
the menu-strip fix. Joplin's application-menu
`File > Quit` still runs its sync check. A follow-up capture showed that
pressing the remaining platform `Quit` dismissed the menu while Joplin stayed
open. A first fix let HarmonyOS force-terminate the app after requesting
Electron exit; the requester reported that Joplin crashed after closing from
the taskbar. The current host instead writes a quit-request marker, returns
`CANCEL` from the application-level pre-close and lets the Electron bridge run
Joplin's own quit flow, so the platform `Quit` should close the app itself
without a crash. That fix also awaits a signed rerun.

## Payload provenance and limits

The runtime template and the prebuilt Joplin Desktop payload (with its native
libraries) come from the sources and commits recorded in
[`third_party/Joplin-ohos-PROVENANCE.md`](../third_party/Joplin-ohos-PROVENANCE.md).
The Joplin payload was built and validated by the community port; this
workspace rebuilds the ArkTS host and packages that payload. See
[`docs/BUILD_VERIFICATION.md`](../docs/BUILD_VERIFICATION.md) for build results
and the unverified list.
