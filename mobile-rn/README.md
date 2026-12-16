# React Native side of the RNOH mobile host

This directory holds the minimal React Native project used to prove the RNOH
host path in `../mobile-entry`, plus the native-package dependencies needed by
Joplin. It is **not yet Joplin's `app-mobile` source**. The Joplin app bundle
is imported as a prebuilt artifact; the full Joplin workspace will replace or
augment this project when the bundle needs to be rebuilt.

## Versions

| Component | Version |
| --- | --- |
| React Native | 0.82.1 |
| React | 19.1.1 |
| `@react-native-oh/react-native-harmony` | 0.82.30 |
| `@react-native-oh/react-native-harmony-cli` | 0.82.30 |
| Native RNOH HAR in `../mobile-entry/local-har` | 0.82.30 (debug/source variant) |

Fifteen `@react-native-ohos` native packages are installed at the versions
used by the community Joplin port. Their npm packages provide both the HARs
copied into `../mobile-entry/local-har/` and the C++ sources consumed by the
host CMake build:

```text
clipboard, netinfo, react-native-device-info,
react-native-document-picker, react-native-file-viewer,
react-native-image-picker, react-native-inappbrowser-reborn,
react-native-localize, react-native-permissions,
react-native-safe-area-context, react-native-share,
react-native-sqlite-storage, react-native-svg,
react-native-webview, react-native-zip-archive
```

The RNOH 0.82 release line pairs with React Native 0.82.1. The Joplin v3.7.1
baseline identified in the plan uses React Native 0.81.6, so the application
integration still needs a Phase 0 decision on RN/RNOH alignment. The
`ohos_joplin` community port is a useful reference: it reports running RNOH
0.82.29 against Joplin's React Native 0.81.6, with a known peer mismatch.

## Build the bundle

Install the JavaScript dependencies once:

```bash
npm install
```

`npm install` also runs `scripts/syncLocalHar.js`, which copies the pinned RNOH
debug HAR into `../mobile-entry/local-har/react-native-openharmony-0.82.30.har`
and verifies its SHA-256. That HAR is larger than GitHub's 100 MB file limit and
is not committed. Run `npm run sync:local-har` manually if install scripts were
skipped.

Generate the offline bundle consumed by the HarmonyOS host:

```bash
npm run dev
```

This writes:

```text
../mobile-entry/src/main/resources/rawfile/bundle.harmony.js
../mobile-entry/src/main/resources/rawfile/assets/
```

`npm run bundle` produces a minified bundle instead. The app is registered
as `Joplin` in `app.json`; the ArkTS host in `../mobile-entry` uses the same
`appKey`.

Metro mode is not wired into the host yet. The host uses
`ResourceJSBundleProvider` and loads the packaged Joplin bundle by default;
the hello bundle is available by setting
`MobileAppConfig.useJoplinApp = false`.

## Imported Joplin app-mobile artifacts

`joplin/` contains the imported Joplin Harmony entrypoint and prebuilt
production bundle from the community `ohos_joplin` port:

```text
joplin/index.harmony.js
joplin/bundle.harmony.js
joplin/assets/
joplin/fonts/
```

See [joplin/README.md](joplin/README.md) for provenance, hashes and the
remaining native gaps. Sync the prebuilt bundle into the HarmonyOS host with:

```bash
npm run sync:joplin
```

That writes `joplin.bundle.harmony.js` plus the Joplin assets and fonts into
`../mobile-entry/src/main/resources/rawfile/` and applies responsive layout
tiers: compact windows keep Joplin's standard gesture drawer, medium windows
use two panes, and expanded windows use the three-column tablet layout. The
community prebuilt bundle otherwise treats every Harmony target as a desktop
and draws a permanent sidebar over the notes. The sync step also
moves the note title's vertical padding to its wrapper to avoid RNOH clipping
its `Text` glyphs, and makes that wrapper a row so the title's inherited
`flex:1` expands horizontally instead of collapsing the text height. It also
removes the layout-dependent duplicate-title rule that hid preset-note titles
on expanded tablet layouts. It also patches Joplin's theme auto-detect to poll
the mobile host's `JoplinHarmony.getSystemColorMode()` and keep the active
theme and `Preferred light theme` synchronized with the system when automatic
theme switching is enabled. The host's
`MobileAppConfig.useJoplinApp` switch is now `true`, and the Joplin bundle is
the active RN app. The full Joplin source tree to regenerate the Joplin bundle
is not in this project yet.
