# Imported Joplin app-mobile Harmony artifacts

This directory stages the JavaScript entry and prebuilt bundle of the
community Joplin HarmonyOS port (`OpenHarmonyPCDeveloper/ohos_joplin`,
Joplin app-mobile 3.7.0 / React Native 0.81.6), fetched 2026-12-15 from the
repository's `main` branch.

| File | SHA-256 |
| --- | --- |
| `index.harmony.js` | `6f2780b5cf74313fba8cf0478e99775cf8f8e3e406851a38e4b147c2386918e3` |
| `bundle.harmony.js` | `a141fb807a6b3c3fee7cee1cfe6decce9c48181459e00bb546c1cb8f3f8064ac` |

`fonts/` contains the seven icon fonts used by Joplin's UI. `assets/`
contains the 22 images/font resources referenced by the prebuilt bundle,
including the React Native LogBox, dropdownalert and paper images. Both sets
were fetched from the same community rawfile as the bundle on 2026-12-15.

`index.harmony.js` registers the app as `Joplin`:

```js
AppRegistry.registerComponent('Joplin', () => Root);
```

It imports `./utils/initReact`, `./utils/polyfills`, `./root` and the rest of
Joplin app-mobile. Those files, and the full Joplin workspace source tree, are
not in this directory yet; this is the prebuilt bundle plus its entrypoint,
not a standalone buildable React Native project. `mobile-rn`'s existing
package scripts still build the minimal RNOH hello bundle.

The HarmonyOS host loads Joplin through RNOH with the app key `Joplin`. The
bundle is patched and written into
`mobile-entry/src/main/resources/rawfile/joplin.bundle.harmony.js` with:

```bash
npm run sync:joplin
```

The host now selects the Joplin bundle (`MobileAppConfig.useJoplinApp = true`).
The prebuilt bundle expects:

- the `JoplinHarmony` native module (`getConstants`, `getSystemColorMode` for
  host theme sync, `consumeShortcutAction` for launcher shortcuts, filesystem,
  SQLite, etc.) and its bridge C++ registration;
- the native packages used by Joplin (`SafeAreaContext`, SVG, WebView, SQLite
  storage and others), whose HARs and C++ packages are now wired into
  `mobile-entry`, and their font/asset resources;
- the RN/RNOH version pairing compatible with Joplin's React Native 0.81.6
  baseline.

## Mobile-layout and title-row patches

The community prebuilt bundle treats every Harmony target as a desktop:
`isHarmonyDesktopMode()` and `isHarmonyDesktopLayout()` make the root render a
fixed `SideMenuContent` sidebar instead of Joplin's normal mobile `SideMenu`
drawer. That is wrong for this phone/tablet HAP and left the note title/body
clipped behind a menu that could not be swiped away.

`scripts/syncJoplinBundle.js` replaces both predicate function bodies with
window-size checks in the staged copy, leaving the imported original untouched:

- compact: width < 769 or shortest side < 600 → both false
- medium: width 769–1024 and shortest side ≥ 600 → split layout, mobile drawer
- expanded: width ≥ 1025 and shortest side ≥ 600 → sidebar + note list + note

It also exposes the hamburger in the medium split pane and restricts the
desktop sidebar's auto-close logic to expanded mode. It verifies each exact
patch target once and fails if a future bundle no longer matches.

The Harmony note screen additionally hides a title row when the note title
duplicates the first body line, and its desktopMode branch also compares titles
after stripping a leading list number. That branch would remove the titles of
the five numbered preset notes only in the expanded tablet layout. The sync
script removes that layout-dependent branch, so title visibility no longer
changes with device/window size; exact title/body duplicates remain hidden on
every tier.

The note screen's title row had a second, independent defect: on RNOH,
`Text` height is measured without vertical padding but painted with it. The
title style put `paddingTop: 10`/`paddingBottom: 10` on the text and also set
an explicit `lineHeight`, so the title glyphs were clipped by the divider. The
sync script moves that vertical spacing onto the title's pressable wrapper and
sets the text's vertical padding to zero. Because the title text inherits
`flex:1`, the wrapper is also made an explicit row with centered cross-axis
alignment; otherwise the default column wrapper collapses the unpadded text
to zero height. This keeps the title visible (the community port's
[MR #2](https://gitcode.com/OpenHarmonyPCDeveloper/ohos_joplin/merge_requests/2)
documents the root cause and hides the title row as a workaround instead).

## Mobile launcher-shortcut patch

The imported community bundle replaces Joplin's `setupQuickActions` with a
Harmony-specific stub that only logs `QuickActions unsupported on HarmonyOS
bridge.` The sync script now replaces that stub with a handler that polls
`JoplinHarmony.consumeShortcutAction()` every 250 ms and invokes Joplin's normal
`newNote` command through `CommandService` for each queued
`newNote`/`newTodo` action. `RnohEntryAbility` queues the action from the
static shortcuts' `quickAction` parameters in `onCreate` and `onNewWant`. The
shortcuts themselves are declared in
`mobile-entry/src/main/resources/base/profile/shortcuts_config.json`.

This keeps the menu labels and icons declarative in the HAP resources while
Joplin's own command path creates and navigates to the new note or to-do. A
signed device check of the long-press menu and both commands is still pending.

## Mobile host theme-sync patch

RNOH's `Appearance` path alone did not deliver the system color mode into
Joplin's active theme and `Preferred light theme` on the device. The staged
bundle therefore polls the mobile host's `JoplinHarmony.getSystemColorMode()`
method every 250 ms. While `themeAutoDetect` is enabled, it sets
`preferredLightTheme` to Dark in dark mode and Light in light mode, sets
`theme` to the preferred dark theme or Light, and a `componentDidUpdate` hook
refreshes the open settings screen when those settings arrive from the host.
The host implementation is in
[`JoplinSystemColorMode.ets`](../../mobile-entry/src/main/ets/utils/JoplinSystemColorMode.ets)
and
[`JoplinHarmonyModule.ets`](../../mobile-entry/src/main/ets/rn/JoplinHarmonyModule.ets),
with `RnohEntryAbility` refreshing the mode on creation, window setup,
configuration changes and foreground.

The resulting staged bundle is 26,748,198 bytes with SHA-256:

```text
ae5aa15fb2c136e581dc8dee199b0249cf705999ed45207a0de25aec366bac4a
```

The 2-in-1 desktop experience is owned by the Electron entry, so the mobile
HAP intentionally keeps Joplin's standard mobile screens and gesture drawer.

The native `JoplinHarmonyWebView` component is still not registered. The
community reference host did not register it in its page either; its porting
notes list WebView injection/messaging as unfinished. The first signed run
reached the Joplin UI and exposed the sidebar issue; a later note-screen
capture exposed the title clipping, and a padding-only title fix briefly left
the row blank until the row wrapper was corrected. The compact title fix is
accepted; the responsive tiers and their transitions are staged and await a
signed re-run.
