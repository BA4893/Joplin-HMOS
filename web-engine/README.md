# web_engine — HarmonyOS Electron runtime HAR

`web_engine` is the Electron runtime host library used by `desktop_entry` and
exposed for 2-in-1 devices. It is derived from the HarmonyOS Electron runtime
template and the Joplin-ohos host adaptations. It is not part of the mobile
RNOH entry.

## What it contains

- `src/main/ets/components/WebWindow.ets` — the main window owns an
  `XComponent({ type: SURFACE, libraryname: 'adapter' })`; the native
  `libadapter.so` bridges its surface and input into `libelectron.so`.
- `src/main/ets/ability/`, `adapter/`, `common/`, `jsbindings/`, `process/`
  and `utils/` — Electron runtime lifecycle, window management, input,
  clipboard, file dialogs, networking, permissions and other adapters.
- `src/main/resources/resfile/` — Electron 40.1.0 resources and the Joplin
  Desktop 3.7.24 application under `resources/app/`. The Electron main process
  is `resources/app/main-ohos.cjs`.
- Joplin host adaptations:
  - `src/main/ets/utils/JoplinFileAccess.ets` — stage a granted Markdown URI
    into the app's private directory for import;
  - `WebAbility`/`Window`/dialog adapters — `joplin://` and Markdown file
    delivery, error feedback, and foregrounding a minimized ability.
  - `src/main/ets/application/WebAbilityStage.ets` and `WebAbility.ets` —
    publish the active HarmonyOS color mode to a state file and push it into
    Electron's native theme at startup and on configuration changes.
  - `src/main/ets/utils/JoplinSystemTheme.ets` — publishes that color mode to
    `joplin-system-theme.json`.
  - `src/main/ets/adapter/StatusBarManager.ets` — omits hidden and title-less
    top-level and submenu items before forwarding the tray menu to the HarmonyOS
    status bar service, so Joplin's hidden duplicate tray Quit and its
    separator-derived blank row are not shown. The platform separator and Quit
    remain.
  - `resources/app/ohos-system-theme.cjs`, loaded from `main-ohos.cjs` — feeds
    the host color mode into Joplin's main bridge and theme events, and sets
    Electron's `nativeTheme.themeSource` for native menus and updates
    BrowserWindow backgrounds for the native menu strip, because Electron's
    nativeTheme did not switch Joplin on the signed device build. It loads
    before `main.bundle.js` so Joplin's menus and window see the mode. The same
    adapter consumes new `joplin-quit-request.json` markers and invokes
    Joplin's own wrapper `quit()` so a dock/system-tray Quit follows Joplin's
    normal Electron shutdown.
  - The packaged Joplin renderer is patched so `Preferred light theme` follows
    system dark/light mode while automatic theme switching is enabled and the
    open Appearance screen refreshes with the new value. This local payload
    change is applied by `../tools/patch_joplin_desktop_theme.py` and must be
    re-applied when the Joplin Desktop payload is refreshed.
  - The packaged Joplin renderer also hides Joplin's own duplicate tray `Quit`
    because HarmonyOS appends a system-managed `Quit` to the menu. The host
    omits title-less items, so the renderer's separator is not forwarded as an
    empty row. The platform bottom `Quit` remains and cannot be removed from
    app code. This payload change is applied by
    `../tools/patch_joplin_desktop_tray.py` and must be re-applied when the
    Joplin Desktop payload is refreshed.
  - The desktop entry's `AbilityStage.ets` overrides the application-level
    pre-close callback. It writes a local quit-request marker through
    `desktop-entry/src/main/ets/utils/JoplinQuitSignal.ets` and returns
    `CANCEL`, allowing the Electron main process to run Joplin's own quit flow
    and exit by itself. The earlier version that returned
    `TERMINATE_IMMEDIATELY` after requesting Electron exit was reported to
    crash Joplin and has been removed. Window close still uses the UIAbility
    pre-close path.

The optional `JoplinPasteButton`/`JoplinPasteController` overlay from the
reference port was removed: `WebWindow` and `WebNodeHandleWindow` now render
only the base XComponent/ContentSlot content, and clipboard paste relies on
Electron's normal handling rather than the host's system-paste authorization
control.

- `Index.ets` — the public HAR exports consumed by `desktop_entry`.

`WebNodeHandleWindow` uses `ContentSlot` for the runtime's node-handle window
paths; the normal Electron window uses the XComponent surface, not ContentSlot.

## Build wiring

`desktop_entry` depends on this HAR through its `oh-package.json5`:

```json5
"dependencies": {
  "web_engine": "file:../web-engine"
}
```

The HAR source was taken from the Electron runtime template and the Joplin-ohos
release. The desktop entry's `libs/arm64-v8a` directory carries the runtime,
Joplin and Electron N-API native libraries. Keep `nativeLib.collectAllLibs`
module-scoped in `desktop_entry` so the mobile HAP does not collect them.

The source and artifact provenance is in
[`third_party/Joplin-ohos-PROVENANCE.md`](../third_party/Joplin-ohos-PROVENANCE.md).
