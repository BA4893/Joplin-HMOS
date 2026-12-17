# Joplin for HarmonyOS — two-entry Electron + RNOH port plan

**Status (2026-12-16):** both runtime HAPs now compile under one project and
AppScope. The mobile `mobile_entry` HAP hosts Joplin app-mobile through RNOH
82.30/Hermes; the JoplinHarmony bridge, 15 essential RNOH native packages,
prompt host, fonts/assets, permissions, responsive layout/title patches and
host color-mode bridge/light-dark host color resources are compiled in. The
first signed mobile Joplin run reached the app UI and
exposed the prebuilt bundle's fixed desktop sidebar; the responsive HAP and
preset-title fix await a signed re-run. A signed system-dark check also showed
that RNOH's `Appearance` path alone did not switch the Joplin interface or
`Preferred light theme`; the current build publishes the host mode to the
packaged Joplin theme auto-detect and awaits a signed re-run.

The desktop `desktop_entry` HAP now hosts the Joplin Desktop 3.7.24 payload
in the HarmonyOS-adapted Electron 40.1.0 runtime, using the `web_engine` HAR
and an XComponent surface. The Joplin-ohos URI/activation host patches are
compiled in; the reference floating paste overlay was removed. The unsigned
HAP has 98 native libraries and 3,375 application files (3,374 from Joplin
Desktop 3.7.24 plus the local Electron main-process bridge); a signed build reached the
Joplin Desktop UI. The host
Paste overlay was then removed, and the current host writes HarmonyOS
light/dark mode to a state file read by a Joplin main-bridge adapter, because
the signed nativeTheme-based theme build still did not switch Joplin. The
requester confirmed that the host-file bridge fixes Joplin's automatic theme
and `Preferred light theme`. Electron-native menus still appeared light in dark
mode. A following signed test showed the menu labels and dropdown menus
switching with the theme, but the menu strip kept the window background from
launch. The Joplin main adapter now sets Electron's
`nativeTheme.themeSource` and synchronizes BrowserWindow backgrounds from the
host mode. The current HAP awaits a signed re-run for that menu fix.
The requester also reported duplicate `Quit` entries in the system-tray context
menu. The bottom `Quit` is added by HarmonyOS and cannot be removed via the
app; the current host hides Joplin's own upper `Quit` and omits title-less
entries, so Joplin's separator is no longer shown as a blank item. `Open Joplin`
and the platform separator and `Quit` remain. The current HAP awaits a signed
re-run for that menu change too.
A follow-up capture showed that clicking the remaining platform `Quit` did not
close the Electron app. A first fix let HarmonyOS complete that pre-close after
requesting Electron exit, but the requester reported that Joplin crashed after
closing from the taskbar. The current host writes a local quit-request marker,
returns `CANCEL` from the application-level pre-close and has the Electron main
process run Joplin's own quit flow, so the remaining `Quit` should close the app
itself without a crash. That fix also awaits a signed re-run.
The earlier native ArkUI app is archived at
[`prototype/native-arkui/`](../prototype/native-arkui/), outside the active
build. Signing material is intentionally not part of the public tree;
configure a signing profile in DevEco Studio to produce signed HAPs. Launch
evidence so far is the requester's earlier DevEco and mobile run.

## 1. Decision

Build **one HarmonyOS project** with **one AppScope identity** and **two
device-specific entry modules**:

| Module directory (id) | Type | `deviceTypes` | Main UIAbility | Runtime |
| --- | --- | --- | --- | --- |
| `desktop-entry/` (`desktop_entry`) | `entry` (HAP) | `["2in1"]` | `EntryAbility` | HarmonyOS-adapted Electron 40.1.0 + Joplin Desktop 3.7.24 payload; XComponent surface |
| `web-engine/` (`web_engine`) | `har` | `["2in1"]` | none | Electron host, XComponent/WebWindow, adapters and Joplin host patches |
| `mobile-entry/` (`mobile_entry`) | `entry` (HAP) | `["phone", "tablet"]` | `RnohEntryAbility` | RNOH 0.82 host (RNApp/ContentSlot); Joplin Mobile (`app-mobile`) bundle active |
| `common/` (`common`) | `har` | `["phone", "tablet", "2in1"]` | none | first-party host helpers/resources; `mobile_entry` declares it, while the desktop host uses `web_engine` |

The two entries build as two entry HAPs under the same AppScope and app
identity. They do not run together: a 2-in-1 receives only the desktop HAP,
and a phone or tablet receives only the mobile HAP. This is the
"desktop binary" versus "phone/tablet binary" split.

The original native `entry` module declared all three device types and would
overlap both new entries. It has been removed from the production build and
archived under `prototype/native-arkui/`; it remains a design/reference
project only.

### Two UIAbilities, not one mixed ability

HarmonyOS permits more than one UIAbility in an application, and the active
skeleton contains one per entry module ([UIAbility Overview](https://developer.huawei.com/consumer/en/doc/doccenter-capabilities/uiability-overview)).
The production design uses **one main launcher UIAbility per entry**:

- `EntryAbility` (from the Electron runtime template) owns the Electron
  runtime and its window;
- `RnohEntryAbility` owns the RNOH surface and mobile lifecycle.

Electron and RNOH are not put in the same UIAbility or the same HAP. They have
different native runtimes, build steps and device targets.

## 2. Why two entries and one app identity

HarmonyOS allows multiple `entry` modules in one project only when their
device-type sets do not overlap; DevEco validates this when more than one entry
exists ([multi-device deployment guide](https://developer.huawei.com/consumer/cn/doc/doccenter-multi-device/bpta-multi-device-ide),
[compiler FAQ](https://developer.huawei.com/consumer/en/doc/harmonyos-faqs/faqs-compiling-and-building-20)).
`desktop-entry` owns 2-in-1 and `mobile-entry` owns phone/tablet, so the split
is valid.

The AppScope remains shared: one bundle name, label, icon, app version and
signing identity. Each ability can still have module-specific labels,
resources, window policy and dependencies.

### Current runtime facts

- Huawei now provides a **HarmonyOS-adapted Electron** runtime. The current
  planning material lists Electron 25, 34, 37 and 40 prebuilt branches,
  embedding Chromium and Node.js; this is not stock upstream Electron
  ([Huawei Electron development guide](https://developer.huawei.com/consumer/cn/forum/topic/0204189796759316140?fid=0109140870620153026),
  [OpenHarmony PC Developer Electron page](https://ohpcd.atomgit.com/docs/wiki/01-harmonyos-app/electron)).
  Earlier planning notes that said Electron was unavailable on HarmonyOS are
  superseded by this.
- Joplin's mobile client is React Native. **RNOH** (OpenHarmony SIG
  `ohos_react_native`) adapts React Native's Fabric renderer to a
  HarmonyOS/OpenHarmony native surface (historically XComponent NODE, now
  `ContentSlot`)
  ([RNOH project](https://gitee.com/openharmony-sig/ohos_react_native),
  [RNOH architecture](https://gitee.com/openharmony-sig/ohos_react_native/blob/ae4e47d6290ecf4a4970efa3116d568fb25c21f1/docs/en/architecture.md)).
- The community [`ohos_joplin`](https://atomgit.com/OpenHarmonyPCDeveloper/ohos_joplin)
  port demonstrates React Native Joplin on HarmonyOS PC through RNOH. It is a
  useful reference for the mobile runtime, but it is not an Electron desktop
  port.
- The separate [`ohos-electron/Joplin-ohos`](https://atomgit.com/ohos-electron/Joplin-ohos)
  port demonstrates Joplin Desktop on HarmonyOS PC through the adapted Electron
  runtime. This integration uses its prebuilt desktop payload and host
  adaptations.

### Version alignment is a gate, not a detail

The HarmonyOS-adapted Electron versions seen during planning stop at Electron
**40**, while Joplin's desktop line moved to Electron **42** at v3.7.2.
The Joplin v3.7.1 release uses Electron 40.9.2; v3.7.22 includes Electron
42.11.18
([Joplin 3.7 release notes](https://discourse.joplinapp.org/t/desktop-pre-release-v3-7-is-now-available-updated-25-06-2026/49829),
[Electron 40→42 PR](https://github.com/laurent22/joplin/pull/15571),
[v3.7.22 release notes](https://newreleases.io/project/github/laurent22/joplin/release/v3.7.22)).
The community RNOH port is based on Joplin 3.7.0 with React Native 0.81.6.

Planning initially recommended **Joplin v3.7.1** (Electron 40.9.2, React
Native 0.81.6) because it matched the available Electron-40 line and the RNOH
baseline. The working community Joplin-ohos release subsequently provided a
Joplin Desktop **3.7.24** application payload running on the HarmonyOS
Electron **40.1.0** runtime, so this integration uses that prebuilt pairing as
its effective desktop baseline. The mobile payload remains Joplin 3.7.0 /
React Native 0.81.6. The desktop payload's native addons include `sqlite3`,
`keytar`, `sharp`, ONNX Runtime and the InputKit shortcut addon; those are
packaged in the desktop HAP.

The current RNOH 0.82.30 release line declares a peer on React Native 0.82.1;
the Phase 2 spike therefore used React Native 0.82.1 to validate the host.
The mobile Joplin bundle was built for React Native 0.81.6; that mismatch is
still an open compatibility item, as the community port also reports RNOH
0.82.29 with RN 0.81.6 under a peer caveat.

The 3.7.24 / Electron 40.1.0 pairing is an integration baseline, not a final
security position. Plan to backport security fixes or upgrade the HarmonyOS
Electron runtime and Joplin payload together.

## 3. What gets built: HAPs, HARs and the app package

Yes — this layout produces **multiple HAPs and at least one HAR** from the
same project. One module can depend on another locally built module, and
Hvigor can build the two entry HAPs plus the `common` HAR in one workspace;
the constraint is on overlapping `entry` device types, not on the number of
modules.

HAP boundaries follow module boundaries, not ability count. Declaring two
UIAbilities inside one module still builds one HAP. The plan gets two HAPs
because the Electron host and `RnohEntryAbility` live in two separate entry
modules; `web_engine` and `common` are HAR modules because they are separate
library modules.

Expected build artifacts:

| Artifact | Produced by | Purpose |
| --- | --- | --- |
| `desktop_entry-default-unsigned.hap` | `desktop_entry` | 2-in-1 entry HAP; Electron 40.1.0 host and Joplin Desktop 3.7.24 payload plus official Joplin brand assets (built unsigned, 661,922,142 bytes). |
| `mobile_entry-default-unsigned.hap` | `mobile_entry` | Phone/tablet entry HAP; contains the RNOH host, Joplin native packages and the active Joplin app-mobile bundle. |
| `web_engine` HAR | `web-engine` | Electron host, XComponent window, adapters and Joplin host glue consumed by the desktop HAP |
| `common.har` | `common` | First-party host HAR; `mobile_entry` still declares it, while the desktop entry uses `web_engine` |
| Runtime HARs/native libraries | RNOH and Electron distributions | RNOH/Hermes and the 15 native packages are in the mobile HAP; the Electron runtime and 98 native libraries are now in the desktop HAP |
| App package (`.app`) | project/product packaging | Distribution container with both entry HAPs under one AppScope; rebuild after RNOH/Electron and sign for device use |

HAP = installable HarmonyOS package. HAR = compile-time library whose code is
included in each dependent HAP. A HAR does not have an ability or run on its
own. If a truly shared runtime artifact is needed later, an HSP (dynamic shared
package) is an option, but it adds another installed package and signing
surface; it is not needed just because there are two entry HAPs.

The shared Joplin TypeScript/JavaScript core is **not** a HarmonyOS HAR. It is
built separately by:

- Joplin Desktop's Node/Electron build for `desktop-entry`;
- Metro/Hermes with `react-native-harmony` for `mobile-entry`.

Only HarmonyOS host utilities/resources (for example profile-path helpers,
diagnostics, device/window helpers and host-side constants) belong in
`common`. Electron and RNOH JavaScript runtimes cannot load ArkTS HAR code
directly without an explicit bridge.

## 4. Target project layout

```text
JoplinHarmony/                       one DevEco project, one AppScope identity
├── AppScope/                        bundleName, version, label, shared icon
├── hvigorfile.ts
├── build-profile.json5              modules: desktop_entry, web_engine, mobile_entry, common
├── oh-package.json5
├── desktop-entry/
│   ├── src/main/module.json5        type entry, deviceTypes ["2in1"]
│   └── src/main/
│       ├── ets/entryability/EntryAbility.ets
│       ├── ets/pages/Index.ets      WebWindow/XComponent host page
│       ├── libs/arm64-v8a/          98 Electron/Joplin native libraries
│       └── resources/               Joplin brand icon, labels, manifests
├── web-engine/
│   ├── Index.ets                    public HAR exports
│   ├── src/main/module.json5        type har, deviceTypes ["2in1"]
│   ├── src/main/ets/                XComponent WebWindow, adapters, Joplin glue
│   └── src/main/resources/resfile/  Electron resources + Joplin Desktop payload
├── mobile-entry/
│   ├── src/main/module.json5        type entry, deviceTypes ["phone", "tablet"]
│   ├── src/main/
│       ├── ets/entryability/RnohEntryAbility.ets
│       ├── ets/pages/Index.ets      RNApp entry for the RNOH host
│       ├── ets/RNPackagesFactory.ets
│       ├── ets/rn/                  JoplinHarmonyPackage/Module + prompt service
│       ├── cpp/                     RNOH CMake, PackageProvider, Joplin bridge C++
│       └── resources/rawfile/       hello + Joplin bundles + assets
│   └── local-har/                   pinned RNOH 0.82.30 + FFrt HARs
├── mobile-rn/                       React Native 0.82.1 spike project
│   └── joplin/                      imported Joplin index.harmony.js + bundle
└── common/
    ├── Index.ets                    public HAR entry
    ├── src/main/module.json5        type har
    ├── oh-package.json5
    └── src/main/ets/                shared ArkTS host constants/helpers
```

The upstream Joplin JavaScript/TypeScript source is expected to become a pinned
fork or a pinned source tree referenced by the build. The HarmonyOS project
consumes its desktop and mobile build outputs; it must not reimplement Joplin's
note/sync logic in ArkTS.

Recommended source arrangement (to be confirmed at Gate 0): fork Joplin at the
chosen release and place the HarmonyOS DevEco project under a dedicated
directory, for example `harmony/`. That keeps the desktop/mobile native-module
patches, Metro/Electron build scripts and the HarmonyOS HAP shell in one
version-controlled product. A separate host repository with upstream Joplin as
a pinned source dependency is the alternative; it requires a clear patch and
release process.

Module ids use underscores (`desktop_entry`, `web_engine`, `mobile_entry`,
`common`) because HarmonyOS module names permit only letters, digits and
underscores. The directories use hyphens (`desktop-entry`, `web-engine`,
`mobile-entry`, `common`).

## 5. Desktop entry — Joplin Desktop in HarmonyOS Electron

Responsibilities of `desktop-entry`:

- declare `type: "entry"`, `deviceTypes: ["2in1"]`, and the main launcher
  ability (`EntryAbility`, taken from the locked Electron runtime template);
- ship the Huawei-adapted Electron runtime and Joplin Desktop's main/renderer
  bundles;
- launch Joplin's Electron main process, let it create the window and keep the
  normal Joplin desktop menus/titlebar behavior;
- own desktop window policy: normal/floating/resizable modes, minimum size,
  keyboard/mouse focus, and clean termination;
- adapt profile paths, native Node add-ons, file dialogs, notifications,
  auto-update, tray/background behavior and other Electron/Node APIs that do
  not map directly to HarmonyOS.

Implementation status and remaining investigations:

1. **Resolved:** the HarmonyOS Electron runtime, its `web_engine` HAR and
   Joplin's Desktop payload build together in this project alongside the
   mobile entry. The packaged desktop HAP contains 98 native libraries and the
   Joplin application payload; a signed launch is still pending.
2. **Provided by the payload:** the reference is built with the HarmonyOS
   Electron N-API shim and prebuilt SQLite, keytar, sharp, ONNX and InputKit
   addons. Their feature behavior still needs signed device verification in
   this app identity.
3. **Established pairing:** the current payload targets Electron 40.1.0 with
   Joplin 3.7.24. Refreshing Joplin or the Electron runtime independently
   requires a new compatibility pass.
4. **To verify on a signed run:** profile/database location under the
   HarmonyOS app sandbox, Joplin's SQLite schema, attachment paths and
   restart/upgrade behavior.
5. **To verify or limit:** auto-update, tray/global shortcut/plugin behavior
   and any feature that conflicts with HarmonyOS app lifecycle rules.

The HarmonyOS system tray appends its own `Quit` to Joplin's tray menu and
offers no public API to remove, rename, reorder or localize that system item.
The current host hides Joplin's own duplicate upper `Quit` and omits title-less
entries, so Joplin's separator is not shown; `Open Joplin` and the platform
separator and `Quit` remain. On the application-level pre-close callback
the desktop ability stage publishes a local quit-request marker and returns
`CANCEL`; the Electron main process consumes the marker and calls Joplin's own
wrapper `quit()`, so Joplin closes itself instead of being force-terminated.
An earlier forced-termination version was reported to crash Joplin. These
changes also await a signed device run.

The custom Windows-style ArkUI menu strip in the archived native prototype is
not used by this entry. A real Joplin Desktop build supplies its own menus; the
HarmonyOS host should preserve them rather than draw a second menu.

## 6. Mobile entry — Joplin Mobile through RNOH

Joplin app-mobile's `index.harmony.js` and prebuilt production bundle have
been imported under `mobile-rn/joplin/` and staged into the mobile module
resource directory. The bridge (`JoplinHarmonyPackage`, `JoplinHarmonyModule`
and the C++ forwarding package), the 15 essential RNOH native packages, the
prompt host, fonts/assets and manifest permissions are ported. The host's
`MobileAppConfig.useJoplinApp` switch is on, so the Joplin bundle is active;
the first signed run reached the Joplin UI. The prebuilt bundle had forced the
Harmony desktop sidebar layout; the sync script now gates that layout by
window width, keeps the mobile drawer for compact/medium widths and fixes the
clipped note-title row and preset-title suppression. The responsive HAP
awaits a signed re-run. The host leaves application color mode on the system
setting, uses base/dark color resources for the launch window, RNOH root
surface and native text prompt, and publishes the current mode through
`JoplinHarmony.getSystemColorMode()`; the packaged Joplin auto-theme uses that
mode to drive its active light/dark theme and `Preferred light theme`.

Responsibilities of `mobile-entry`:

- declare `type: "entry"`, `deviceTypes: ["phone", "tablet"]`, and
  `RnohEntryAbility`;
- host RNOH through `RNAbility`/`RNApp`/`RNSurface` (ContentSlot surface) and
  drive the RNOH instance/surface lifecycle;
- package Joplin's `app-mobile` JS/Hermes bundle and assets in
  `resources/rawfile` (or the RNOH-supported equivalent);
- link RNOH and the React Native Harmony packages; compile the RN native core
  for the target ABI;
- implement or link HarmonyOS versions of Joplin's native modules.

Native-module surface to audit against the chosen Joplin mobile version:

| Surface | Why it is required | Risk |
| --- | --- | --- |
| SQLite | notes, notebooks, tags, settings and sync metadata | High: schema/migrations must match Joplin |
| Filesystem | resources, attachments, caches, imports/exports | High |
| HTTP/uploads/network | sync targets, resource transfer | Medium-high |
| Cryptography/E2EE | interoperable encryption | High |
| WebView/editor | Joplin's editor and preview bridge | High |
| Pickers/share/clipboard | attachments and sharing | Medium |
| Notifications/alarms/background | reminders and lifecycle | Medium |
| Secure storage/biometrics/camera/audio | optional features | Lower if explicitly deferred |

The community `ohos_joplin` port is the reference implementation to review for
this host. Reuse requires checking its license, pinned upstream version and
patches before importing any code.

## 7. Shared host code and data compatibility

`common` is intentionally small. It may contain ArkTS utilities/resources that
both HAPs need at the host level, but it cannot make Electron and RNOH share a
JavaScript runtime.

Both entries must implement Joplin-compatible data behavior:

- the same Joplin SQLite schema and migrations;
- the same profile/resource layout within their app sandbox;
- the same sync protocol and at least one sync target for cross-device use;
- interoperable E2EE;
- compatible export/import behavior if promised.

Because the two entries target disjoint device types, only one runs on a given
device. Cross-device sharing is via Joplin sync, not a shared live SQLite file.
If the product later wants both UIs on a single 2-in-1, that becomes a
different design: one entry module with multiple UIAbilities and a single data
layer, plus a proof that the Electron and RNOH native runtimes coexist. Do not
promise that mode in the first milestone.

The archived prototype's `workspace_v2` Preferences store is not a Joplin
database and is not a migration source for this product. It remains only as
UI/design reference.

## 8. Build, signing and packaging

- Root `build-profile.json5` lists `desktop_entry`, `web_engine`,
  `mobile_entry` and `common`; the original single `entry` module is archived
  and no longer in the product.
- Install the JavaScript/native-package dependencies with
  `cd mobile-rn && npm install`, sync the mobile Joplin artifacts with
  `npm run sync:joplin`, and run `ohpm install --all` at the HarmonyOS project
  root. Build each entry with a module-selected Hvigor command:

  ```bash
  hvigor --mode module -p module=desktop_entry@default -p product=default assembleHap
  hvigor --mode module -p module=mobile_entry -p product=default assembleHap
  ```

  The current desktop HAP packages the Electron host, 98 native libraries and
  the prebuilt Joplin Desktop 3.7.24 payload; the mobile HAP packages RNOH and
  the imported Joplin app-mobile bundle. Both have been produced through
  `PackageHap`; neither has a current signed device run in this project.
- The desktop Electron libraries are prebuilt and packaged by Hvigor; there is
  no Electron source/CMake build in this step. `collectAllLibs` is set at the
  `desktop_entry` module level to include `.node` addons; do not move it to
  product level, which makes the mobile HAP collect the Electron libraries.
- The earlier Phase 1 verification also ran `hvigor assembleHar` (common HAR)
  and `hvigor assembleApp -m project -p product=default` (combined app). That
  unsigned `.app` contained both entry HAPs with their disjoint device types.
  It must be rebuilt after the RNOH/Electron integrations and signed before
  device delivery.
- One AppScope bundle identity and one app signing profile must cover all
  target device types. The local automatic signing profile used for the
  prototype may need to be recreated for 2-in-1 and phone/tablet.
- The desktop HAP is large (661,922,142 bytes) because it contains the Electron
  runtime and Joplin Desktop payload; device-specific HAP delivery keeps the
  phone/tablet download at 92,626,827 bytes. Confirm this in AppGallery/App
  Pack behavior before relying on it.
- The two runtimes have different native steps: the mobile side builds RNOH and
  native packages with CMake/ninja, while the desktop side packages prebuilt
  Electron libraries/addons. Hvigor is therefore the common packaging step,
  not the same native build for both.

## 9. Delivery phases and gates

| Phase | Work | Exit criterion | Status |
| --- | --- | --- | --- |
| 0. Baseline and proofs | Lock Joplin tag, Electron/RNOH/RN versions, source strategy and licenses. Prove the Huawei Electron HAP module and a minimal RNOH HAP can live under one DevEco project, or record the fallback. | A written version matrix and a buildable two-entry skeleton; no unresolved packaging blocker | Both HAPs build in one project; desktop uses Joplin Desktop 3.7.24 / Electron 40.1.0 payload; mobile uses Joplin 3.7.0 / RN 0.81.6 on RNOH 0.82.30. Signed device checks remain |
| 1. Multi-HAP/HAR skeleton | Create AppScope, `desktop-entry`, `web-engine`, `mobile-entry`, `common`; entry abilities with disjoint `deviceTypes`; retire the original `entry` from the production product. | `assemble` produces two entry HAPs and the HARs; installing the app on 2-in-1 launches the desktop ability; on phone/tablet it launches the mobile ability | Skeleton built; historical stub launches recorded; mobile and desktop hosts are active; phone/tablet routing still outstanding — see [validation images](validation/) |
| 2. Runtime spikes | In parallel: host a minimal Electron window in the desktop entry; render a minimal RN view through RNOH (ContentSlot surface) in the mobile entry. | Each runtime launches from its entry HAP with correct lifecycle and input | Mobile RNOH host built and launched (minimal RN screen), then Joplin bundle launched in a signed run; Electron XComponent host and Joplin Desktop payload reached the Desktop UI in a signed run |
| 3. Application integration | Bring up Joplin Desktop in Electron; bring up Joplin `app-mobile` in RNOH with the minimum native shims. | Desktop opens a Joplin window and a note; mobile opens the note list/editor | Desktop launched Joplin Desktop; host Paste overlay then removed and awaiting re-sign. Mobile essential packages, bridge, fonts/assets, permissions and responsive/title patches implemented; mobile first signed run reached the UI, but current desktop and responsive HAPs await signed verification |
| 4. Data and sync | Implement SQLite/fs and profile compatibility; verify real Joplin profiles; implement sync and E2EE. | A note created on one device can sync and open on the other Joplin client without format loss | Not started |
| 5. Feature and quality | Menus/window behavior, editor/WebView, pickers, sharing, rotation/keyboard, background, performance and release polish. | Signed test matrix passes and store packaging is validated | Not started |

Phases 2a and 2b can run in parallel. Phase 0 should not be skipped: if the
Electron distribution cannot be combined with the RNOH entry, the fallback is
two separate HarmonyOS projects/app identities, which is a product decision,
not just a build detail.

**MVP definition:** on a real signed build, the 2-in-1 entry launches Joplin
Desktop and the phone/tablet entry launches Joplin Mobile, each opens a
Joplin-compatible local profile, creates and edits a note, survives a restart,
and baseline sync/E2EE behavior is demonstrated or explicitly out of scope.

## 10. Risks and open decisions

| Risk/decision | Current position | Gate/action |
| --- | --- | --- |
| Electron major mismatch | The desktop integration uses the community Joplin Desktop 3.7.24 payload on Electron 40.1.0; changing either independently needs a compatibility pass | Revalidate native addons and renderer APIs whenever the payload or runtime is refreshed; plan security backports or a runtime upgrade |
| Electron HAP + RNOH entry in one project | Resolved for builds: `desktop_entry` uses `web_engine`/prebuilt Electron plus the Joplin payload, and `mobile_entry` uses RNOH; both HAPs build | Validate both on signed devices and rebuild the combined `.app` |
| RNOH/RN/Joplin version mismatch | RNOH 0.82.30 declares peer RN 0.82.1; the host builds with RN 0.82.1, while the mobile Joplin 3.7.0 bundle uses RN 0.81.6; the community port reports RNOH 0.82.29 + RN 0.81.6 with a peer-mismatch caveat. The first Joplin UI startup worked with the 0.81.6 bundle. | Feature-test the RN 0.81.6-bundle / RNOH 0.82.30-host pairing; if issues appear, choose an upgrade, an RNOH 0.81 line, or a pinned community pairing |
| Native Node add-ons on HarmonyOS | The HAP contains the 98 libraries/addons from Joplin-ohos, including SQLite, keytar, sharp, ONNX and InputKit; behavior in this app identity is not yet verified by a signed run | Verify database, credentials, image, AI and shortcut paths on device; replace or rebuild as needed |
| Joplin mobile native modules | JoplinHarmonyPackage/Module, safe-area, SVG, SQLite storage, WebView and the other essential packages are ported and compiled; some bridge features (WebView injection, audio/speech, OAuth redirect) remain limited | Launch Joplin on device, fix the first runtime gaps, then Phase 3-4 |
| Joplin prebuilt JS maintenance | The community bundle hardcodes Harmony desktop mode and has a title-row padding bug plus desktop-only duplicate-title suppression that hides numbered preset titles; `syncJoplinBundle.js` now applies width-gated phone/two-pane/three-pane tiers, medium-tier menu fixes, layout-independent title visibility, and the title-row padding/row-wrapper fix, verifying exact patch targets. The original bundle is preserved. | Replace the patches with source-build fixes when the full Joplin tree is integrated; re-check them whenever the bundle is refreshed |
| Two entries in one `.app` delivery | Phase 1 unsigned `.app` packaging and `pack.info` device mapping verified; RNOH hello and an earlier mobile Joplin HAP were signed/launched; current mobile and desktop HAPs remain unsigned | Rebuild/sign the app bundle and validate on 2-in-1 and phone/tablet |
| Current prototype overlap | Resolved: native `entry` archived under `prototype/native-arkui/` and removed from `build-profile.json5` | Keep the archive outside the active module list |
| Source and license | Joplin is AGPL-3.0-or-later; the Electron runtime and Joplin-ohos payload have recorded upstream sources and hashes. Electron MIT, RNOH MIT and FFrt Apache-2.0 notices are present | Maintain the source offer and recheck the notices when refreshing the Electron/Joplin payload |
| Brand identity | Resolved: active entries use the official Joplin brandmark (app icons) and lockup (main splash) from the Joplin brand guidelines; the archived native prototype keeps its neutral placeholder art | Brand sources and rendered hashes are recorded in `third_party/JoplinBrand/README.md`; this remains an independent port |
| Fallback | Single-project two-HAP integration has built; fallback to two projects is no longer the immediate path | Reconsider only if signed device verification exposes an unresolvable runtime conflict |

## 11. Sources

- [Joplin repository](https://github.com/laurent22/joplin)
- [Joplin architecture](https://joplinapp.org/help/dev/spec/architecture/)
- [Joplin desktop 3.7 release notes](https://discourse.joplinapp.org/t/desktop-pre-release-v3-7-is-now-available-updated-25-06-2026/49829)
- [Joplin Electron 40 → 42 upgrade PR](https://github.com/laurent22/joplin/pull/15571)
- [Joplin v3.7.1 desktop package](https://github.com/laurent22/joplin/blob/v3.7.1/packages/app-desktop/package.json)
  and [v3.7.1 mobile package](https://github.com/laurent22/joplin/blob/v3.7.1/packages/app-mobile/package.json)
- [Joplin v3.7.22 desktop package](https://github.com/laurent22/joplin/blob/v3.7.22/packages/app-desktop/package.json)
- [Huawei UIAbility overview](https://developer.huawei.com/consumer/en/doc/doccenter-capabilities/uiability-overview)
- [Huawei multi-device project deployment guide](https://developer.huawei.com/consumer/cn/doc/doccenter-multi-device/bpta-multi-device-ide)
- [Huawei multi-entry compile FAQ](https://developer.huawei.com/consumer/en/doc/harmonyos-faqs/faqs-compiling-and-building-20)
- [Huawei Electron framework HarmonyOS development guide](https://developer.huawei.com/consumer/cn/forum/topic/0204189796759316140?fid=0109140870620153026)
- [OpenHarmony PC Developer Electron page](https://ohpcd.atomgit.com/docs/wiki/01-harmonyos-app/electron)
- [RNOH project](https://gitee.com/openharmony-sig/ohos_react_native)
- [RNOH architecture](https://gitee.com/openharmony-sig/ohos_react_native/blob/ae4e47d6290ecf4a4970efa3116d568fb25c21f1/docs/en/architecture.md)
- [RNOH release note: ContentSlot replaces XComponent NODE](https://gitee.com/openharmony-sig/ohos_react_native/blob/8eb22b1a736890d3319d54751789e25d79a62792/docs/zh-cn/release-notes/react-native-harmony-v5.0.0.812.md)
- [RNOH package use guide (debug/release HAR)](https://gitcode.com/CPF-RN/ohos_react_native/blob/main/docs/zh-cn/RNOH%E5%8C%85%E4%BD%BF%E7%94%A8%E6%8C%87%E5%8D%97.md)
- [RNOH 0.82 integration package (`@rnoh/react-native-openharmony`)](https://ohpm.openharmony.cn/ohpm/@rnoh/react-native-openharmony)
- [React Native Harmony npm package](https://www.npmjs.com/package/@react-native-oh/react-native-harmony)
- [Community ohos_joplin RNOH port](https://atomgit.com/OpenHarmonyPCDeveloper/ohos_joplin)
- [Community Joplin-ohos Electron desktop port](https://atomgit.com/ohos-electron/Joplin-ohos)
- [CPF-Electron/Electron HarmonyOS runtime](https://atomgit.com/CPF-Electron/Electron)
- [Electerm HarmonyOS runtime release](https://github.com/electerm/electerm-harmony/releases/tag/v0.0.1)
- [Joplin HarmonyOS forum planning thread](https://discourse.joplinapp.org/t/planning-a-native-version-of-harmonyos-next-for-joplin/47942)
- [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.html)
