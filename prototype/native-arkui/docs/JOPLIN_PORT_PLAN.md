# Joplin for HarmonyOS — two-entry Electron + RNOH port plan

**Status:** proposed architecture (2026-12-15). The checked-in application is
still the native ArkUI prototype described in [ARCHITECTURE.md](ARCHITECTURE.md);
it is not the production architecture below. Nothing in this plan has been
implemented yet.

## 1. Decision

Build **one HarmonyOS project** with **one AppScope identity** and **two
device-specific entry modules**:

| Module | Type | `deviceTypes` | Main UIAbility | Runtime |
| --- | --- | --- | --- | --- |
| `desktop-entry` | `entry` (HAP) | `["2in1"]` | `ElectronEntryAbility` | HarmonyOS-adapted Electron + Joplin Desktop |
| `mobile-entry` | `entry` (HAP) | `["phone", "tablet"]` | `RnohEntryAbility` | XComponent + RNOH + Joplin Mobile (`app-mobile`) |
| `common` | `har` | `["phone", "tablet", "2in1"]` | none | shared ArkTS host code and resources |

The two entries build as two entry HAPs under the same AppScope and app
identity. They do not run together: a 2-in-1 receives only the desktop HAP,
and a phone or tablet receives only the mobile HAP. This is the
"desktop binary" versus "phone/tablet binary" split.

The current native `entry` module declares all three device types
(`phone`, `tablet`, `2in1`) and would overlap both new entries. It must be
removed from the production build once the new skeleton is proven. It can be
kept as a separate design/reference project.

### Two UIAbilities, not one mixed ability

HarmonyOS permits more than one UIAbility in an application, and the current
app already contains one per module ([UIAbility Overview](https://developer.huawei.com/consumer/en/doc/doccenter-capabilities/uiability-overview)).
The production design uses **one main launcher UIAbility per entry**:

- `ElectronEntryAbility` owns the Electron runtime and its window;
- `RnohEntryAbility` owns the XComponent/RNOH surface and mobile lifecycle.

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
  `ohos_react_native`) adapts React Native's Fabric renderer to the
  HarmonyOS/OpenHarmony XComponent surface
  ([RNOH project](https://gitee.com/openharmony-sig/ohos_react_native),
  [RNOH architecture](https://gitee.com/openharmony-sig/ohos_react_native/blob/ae4e47d6290ecf4a4970efa3116d568fb25c21f1/docs/en/architecture.md)).
- The community [`ohos_joplin`](https://atomgit.com/OpenHarmonyPCDeveloper/ohos_joplin)
  port demonstrates React Native Joplin on HarmonyOS PC through RNOH. It is a
  useful reference for the mobile runtime, but it is not an Electron desktop
  port.

### Version alignment is a gate, not a detail

The HarmonyOS-adapted Electron versions seen during planning stop at Electron
**40**, while Joplin's desktop line moved to Electron **42** at v3.7.2.
The Joplin v3.7.1 release uses Electron 40.9.2; v3.7.22 includes Electron
42.11.18
([Joplin 3.7 release notes](https://discourse.joplinapp.org/t/desktop-pre-release-v3-7-is-now-available-updated-25-06-2026/49829),
[Electron 40→42 PR](https://github.com/laurent22/joplin/pull/15571),
[v3.7.22 release notes](https://newreleases.io/project/github/laurent22/joplin/release/v3.7.22)).
The community RNOH port is based on Joplin 3.7.0 with React Native 0.81.6.

**Recommended baseline: Joplin v3.7.1.** Its desktop package pins Electron
40.9.2 and its mobile package pins React Native 0.81.6, matching both the
HarmonyOS Electron 40 line and the community RNOH baseline. The desktop
package's native/Electron-adjacent dependencies include `sqlite3`, `keytar`,
`@electron/remote`, `node-notifier` and `@joplin/onenote-converter`; these are
the first audit targets. Starting with v3.7.2 the desktop moved to Electron 42,
and later 3.7 releases add more native dependencies such as `onnxruntime-node`
and `sqlite-vec`, increasing the porting burden. Do not assume the latest
Joplin tag is compatible with the HarmonyOS Electron runtime.

v3.7.1 is an integration baseline, not a final security position. Plan to
backport security fixes or upgrade the HarmonyOS Electron runtime and Joplin
baseline together at Gate 0.

## 3. What gets built: HAPs, HARs and the app package

Yes — this layout produces **multiple HAPs and at least one HAR** from the
same project. One module can depend on another locally built module, and
Hvigor can build the two entry HAPs plus the `common` HAR in one workspace;
the constraint is on overlapping `entry` device types, not on the number of
modules.

HAP boundaries follow module boundaries, not ability count. Declaring two
UIAbilities inside one module still builds one HAP. The plan gets two HAPs
because `ElectronEntryAbility` and `RnohEntryAbility` live in two separate
entry modules; `common` becomes a HAR because it is a separate library module.

Expected build artifacts:

| Artifact | Produced by | Purpose |
| --- | --- | --- |
| `desktop-entry-default.hap` (name provisional) | `desktop-entry` | Installable 2-in-1 HAP; contains `ElectronEntryAbility`, the adapted Electron runtime and the Joplin Desktop bundle |
| `mobile-entry-default.hap` | `mobile-entry` | Installable phone/tablet HAP; contains `RnohEntryAbility`, the XComponent/RNOH host and the Joplin Mobile bundle |
| `common.har` | `common` | Static ArkTS host library/resources consumed by both HAPs |
| Runtime HARs/native libraries | RNOH and Electron distributions | RNOH, Hermes, React Native Harmony packages, Electron native libraries; loaded by their respective entry |
| App package (`.app`) | project/product packaging | Distribution container combining the signed HAPs under one AppScope |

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
├── build-profile.json5              modules: desktop-entry, mobile-entry, common
├── oh-package.json5
├── desktop-entry/
│   ├── module.json5                 type entry, deviceTypes ["2in1"]
│   └── src/main/
│       ├── ets/entryability/ElectronEntryAbility.ets
│       ├── ets/pages/               Electron host/container entry
│       └── resources/
├── mobile-entry/
│   ├── module.json5                 type entry, deviceTypes ["phone", "tablet"]
│   └── src/main/
│       ├── ets/entryability/RnohEntryAbility.ets
│       ├── ets/pages/Index.ets      XComponent + RN instance/surface lifecycle
│       └── resources/rawfile/       packaged Joplin JS bundle/assets
└── common/
    ├── module.json5                 type har
    ├── oh-package.json5
    └── src/main/                    shared ArkTS host utilities/resources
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

Module-directory names in this document are proposals; validate exact module
and HAP naming rules in the target DevEco/Hvigor version before creating them.

## 5. Desktop entry — Joplin Desktop in HarmonyOS Electron

Responsibilities of `desktop-entry`:

- declare `type: "entry"`, `deviceTypes: ["2in1"]`, and a single main launcher
  ability (`ElectronEntryAbility`);
- ship the Huawei-adapted Electron runtime and Joplin Desktop's main/renderer
  bundles;
- launch Joplin's Electron main process, let it create the window and keep the
  normal Joplin desktop menus/titlebar behavior;
- own desktop window policy: normal/floating/resizable modes, minimum size,
  keyboard/mouse focus, and clean termination;
- adapt profile paths, native Node add-ons, file dialogs, notifications,
  auto-update, tray/background behavior and other Electron/Node APIs that do
  not map directly to HarmonyOS.

Required investigation before locking the design:

1. Whether the Huawei-adapted Electron prebuilt HAP can be imported as the
   `desktop-entry` module while another entry HAP targets phone/tablet, or
   whether the Electron distribution must remain its own project. This is the
   main packaging risk.
2. Joplin Desktop's native Node module set. N-API `.node` addons must be
   rebuilt for HarmonyOS; incompatible modules must be replaced. Joplin's
   desktop main process cannot assume a normal Linux/macOS/Windows Node
   environment.
3. The chosen Joplin desktop release's Electron major must match an available
   HarmonyOS-adapted runtime. Electron 40/Joplin 3.7.x is the current candidate.
4. Profile/database location in the HarmonyOS app sandbox. Joplin Desktop must
   use its normal SQLite schema and profile layout.
5. Auto-update/tray/global shortcut/plugin behavior that conflicts with
   HarmonyOS store or app lifecycle rules.

The custom Windows-style ArkUI menu strip in the current prototype is not used
by this entry. A real Joplin Desktop build supplies its own menus; the
HarmonyOS host should preserve them rather than draw a second menu.

## 6. Mobile entry — Joplin Mobile through RNOH

Responsibilities of `mobile-entry`:

- declare `type: "entry"`, `deviceTypes: ["phone", "tablet"]`, and
  `RnohEntryAbility`;
- create an XComponent surface and drive the RNOH instance/surface lifecycle;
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

The prototype's `workspace_v2` Preferences store is not a Joplin database and
is not a migration source for this product. It can remain only as UI/design
reference.

## 8. Build, signing and packaging

- Root `build-profile.json5` will list `desktop-entry`, `mobile-entry` and
  `common`; the current single `entry` module is removed from the production
  product.
- Build the common HAR, then each entry HAP. Validate the final `.app` package
  (or the supported multi-device packaging flow) contains both entry HAPs and
  that each device receives only the HAP for its device type.
- One AppScope bundle identity and one app signing profile must cover all
  target device types. The local automatic signing profile used for the
  prototype may need to be recreated for 2-in-1 and phone/tablet.
- The Electron runtime may be a very large dependency; device-specific HAP
  delivery is what keeps the phone/tablet download from carrying Electron.
  Confirm this in AppGallery/App Pack behavior before relying on it.
- Each runtime has its own native build step (Electron/HarmonyOS runtime and
  Node addons; RNOH CMake/Hermes/RN packages). Those steps belong in a
  reproducible build script; `hvigor assembleHap` alone is not a complete
  build.

## 9. Delivery phases and gates

| Phase | Work | Exit criterion |
| --- | --- | --- |
| 0. Baseline and proofs | Lock Joplin tag, Electron/RNOH/RN versions, source strategy and licenses. Prove the Huawei Electron HAP module and a minimal RNOH HAP can live under one DevEco project, or record the fallback. | A written version matrix and a buildable two-entry skeleton; no unresolved packaging blocker |
| 1. Multi-HAP/HAR skeleton | Create AppScope, `desktop-entry`, `mobile-entry`, `common`; stub abilities with the correct `deviceTypes`; retire current `entry` from the production product. | `assemble` produces two entry HAPs and the common HAR; installing the app on 2-in-1 launches the desktop ability; on phone/tablet it launches the mobile ability |
| 2. Runtime spikes | In parallel: host a minimal Electron window in the desktop entry; render a minimal RN view through XComponent in the mobile entry. | Each runtime launches from its entry HAP with correct lifecycle and input |
| 3. Application integration | Bring up Joplin Desktop in Electron; bring up Joplin `app-mobile` in RNOH with the minimum native shims. | Desktop opens a Joplin window and a note; mobile opens the note list/editor |
| 4. Data and sync | Implement SQLite/fs and profile compatibility; verify real Joplin profiles; implement sync and E2EE. | A note created on one device can sync and open on the other Joplin client without format loss |
| 5. Feature and quality | Menus/window behavior, editor/WebView, pickers, sharing, rotation/keyboard, background, performance and release polish. | Signed test matrix passes and store packaging is validated |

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
| Electron major mismatch | Adapted runtime list ends at Electron 40; Joplin 3.7.2+ moved to Electron 42 | Candidate baseline v3.7.1 (Electron 40.9.2/RN 0.81.6); confirm in Phase 0 and plan security backports or a runtime upgrade |
| Electron HAP cannot merge into one project | Unknown; Huawei distributes an `ohos_hap` project | Build the combined skeleton early; fallback to two projects/apps |
| RNOH/RN/Joplin version mismatch | Community port gives Joplin 3.7.0/RN 0.81.6 as a reference | Build a minimal RNOH Joplin screen and lock versions together |
| Native Node add-ons on HarmonyOS | Not audited | Dependency audit and rebuild/replace plan in Phase 0/3 |
| Joplin mobile native modules | Large surface; community port is the reference | Phase 3-4 |
| Two entries in one `.app` delivery | Supported by HarmonyOS multi-device deployment, but the Electron-specific packaging must be tested | Validate signed package on 2-in-1 and phone/tablet |
| Current prototype overlap | Native `entry` targets all three device types and cannot coexist as another entry | Archive/remove it before Phase 1 |
| Source and license | Joplin is AGPL-3.0-or-later; Huawei-adapted Electron requires its own distribution/license steps | Confirm source-offer, notices and runtime redistribution terms |
| Brand identity | Current prototype uses a neutral note-sheet icon; upstream Joplin uses its own icon | Confirm product branding separately from the runtime plan |
| Fallback | Two separate projects/apps if the combined single-project packaging fails | Decide after the Phase 0 packaging proof |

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
- [Community ohos_joplin RNOH port](https://atomgit.com/OpenHarmonyPCDeveloper/ohos_joplin)
- [Joplin HarmonyOS forum planning thread](https://discourse.joplinapp.org/t/planning-a-native-version-of-harmonyos-next-for-joplin/47942)
- [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.html)
