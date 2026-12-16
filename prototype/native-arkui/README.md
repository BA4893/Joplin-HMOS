# Archived: Joplin for HarmonyOS native ArkUI prototype

> This is the earlier native ArkUI prototype, preserved as a reference. It is
> not the active project and is not built by the root DevEco project. See
> [../README.md](../README.md) and
> [../../docs/JOPLIN_PORT_PLAN.md](../../docs/JOPLIN_PORT_PLAN.md) for
> the current two-entry skeleton and plan.

A native, local-first HarmonyOS port of the Joplin note workspace. The app is
written in ArkTS/ArkUI and adapts its shell to the device class: a 2-in-1 gets
Joplin's desktop workspace (notebook rail, note list, Markdown source pane and
rendered preview), a tablet gets a rail with list and editor, and a phone gets
a single-pane mobile experience. This is the desktop arrangement the port
follows:

> **Planning status:** the code in this repository is still the native ArkUI
> prototype. The production target in
> [JOPLIN_PORT_PLAN.md](docs/JOPLIN_PORT_PLAN.md) is one AppScope with two
> device-specific entry HAPs: Joplin Desktop in HarmonyOS-adapted Electron for
> 2-in-1, and Joplin Mobile through RNOH/XComponent for phone and tablet. That
> two-entry architecture is not implemented yet.

![Joplin desktop layout reference](docs/reference-joplin-desktop.png)

The Windows desktop capture supplied for the menu-strip requirement:

![Joplin Windows desktop reference](docs/reference-joplin-desktop-windows.jpg)

> These are supplied reference captures, not runtime captures of this build.
> The open workspace in the first capture remains the reference for the
> default seed; the Windows capture informs the in-window menu strip. Runtime
> layout still needs verification on a signed device build (see
> [Verification](#verification)).

## What is in this port

- **The Joplin desktop workspace**: a logo-free dark notebook rail with local
  status and a Synchronise button, a searchable note list, and a split
  Markdown source + rendered-preview editor, all in one window on a 2-in-1.
- **Windows-style menu strip**: `File`, `Edit`, `View`, `Go`, `Notebook`,
  `Note`, `Tools` and `Help` at the top of the desktop workspace, with
  underlined first-letter mnemonics and working drop-down actions for note
  creation, layout, focus mode, search, tags, notebooks, settings and links.
- **Reference seed workspace**: 33 notes in `Joplin Notes` (8), `Notes 3` (6),
  `Notes 4` (5) and `Vault` (14). `Vault` is selected and **Joplin in Joplin**
  is open with its 15/12/2022 21:39 timestamp. The eight tags and counts match
  the reference: `ideas`, `introduction`, `joplin` 2, `learning`,
  `productivity`, `tutorial` 4, `working`, `zettelkasten`.
- **Joplin-style note list**: search field, calendar sort menu + direction
  arrow, completed-to-do visibility toggle, and new-note button. Rows use
  inset separators, a black selected-notebook band and a grey selected-note
  row; to-do notes keep their checkboxes.
- **Editor layouts**: split source + preview on wide windows, source-only, and
  viewer-only. The `M↓` / pencil segmented control matches the reference
  toolbar; a formatting toolbar applies Markdown commands. On phones preview
  is the default and the pencil in the dark app bar switches to the source
  editor.
- **Mobile shells**: phone layout with dark app bar, one pane, notebook
  drawer, back handling and keyboard-conscious editor; tablet layout with a
  56 vp navigation rail, note list and editor.
- **Real local persistence** through ArkData Preferences. Notes, notebooks,
  tags, selection, sort field/direction, hidden-completed filter and notebook
  expansion survive a restart; writes are debounced and flushed on background.
- **Notebook, tag and note management**: create top-level notebooks, rename
  notes by editing the title, pin/convert/move/complete/delete notes, add or
  remove tags, and restore the sample workspace from Settings.
- **Search and sorting**: global full-text search, `tag:joplin`-style tag
  terms, Updated / Title / Created sorts, and reversible order.
- **Markdown rendering**: headings, paragraphs, nested task lists with
  tappable checkboxes, bullet/ordered lists, dashed pipe tables, inline and
  block images, quotes, fenced code and dividers. Inline bold, italic,
  strikethrough, code, Markdown links and bare URLs are styled spans; internal
  `:/...` links and the demo images show an explanation instead of a fake file.
- **Source editing**: a proportional sans Markdown editor as in Joplin's
  desktop layout, with selection-aware commands for bold, italic,
  strikethrough, link, inline code, code block, bullets, numbered list,
  checklist, heading and table.
- **No Joplin logo**: the rail, editor, loading screen and tablet rail contain
  no logo, and the launcher/splash art is a neutral note sheet. The app label
  and window title remain **Joplin** to identify the port. 46 Material Symbols
  outline icons provide the UI glyphs.
- **Offline and permission-free**: there are no network calls, no analytics
  and no runtime permissions; opening a web link is delegated to the system
  browser only when the user taps it.

## Device shells

The shell is chosen at runtime from `deviceInfo.deviceType` plus the window
width. Tablets stay in the tablet shell for their whole width; phones always
use the single-pane shell, including landscape.

| Device class | Window width | Shell |
| --- | --- | --- |
| 2-in-1 | ≥ 1000 vp | `DesktopShell` — rail + note list + split editor/preview |
| 2-in-1 | 680–999 vp | `TabletShell` — rail + note list + editor |
| 2-in-1 | < 680 vp | `MobileShell` — phone layout for narrow floating windows |
| tablet | ≥ 680 vp | `TabletShell` — rail + note list + editor |
| tablet | < 680 vp | `MobileShell` |
| phone | any | `MobileShell` — one pane with dark app bar |

The Windows-style menu strip appears on 2-in-1/desktop-capable devices while
they use the desktop shell or a narrow-window tablet fallback. Phones and
devices classified as tablets use the touch/mobile shells and do not show it.

The desktop 2-in-1 shell uses Joplin-like proportions: a narrow dark rail, a
note list roughly one-sixth of the window, an 8 vp light pane gap, and equal
source/preview panes. Split view falls back to viewer-only when the editor is
too narrow. Overlays (navigation drawer, dialogs) sit above the shell. The
entry page consumes system back to close overlays, leave source-only editing,
exit focus mode, and move from a phone note to its list; only the phone list
root lets back leave the app.

## Quick start

### DevEco Studio

1. Open this directory in DevEco Studio with the HarmonyOS 26.0.1 SDK.
2. Configure signing for your Huawei developer profile. A local signing
   configuration may already exist for this workstation; it is not portable.
3. Select the `entry` module and a 2-in-1, tablet or phone target, then run.

The app label is **Joplin** and the bundle name is `com.appfactory.joplin`.
It declares `phone`, `tablet` and `2in1` in
[`entry/src/main/module.json5`](entry/src/main/module.json5).

### Command line

The sources compile with the HarmonyOS CLI toolchain (Hvigor 7.26.15, API
26.0.1). DevEco Studio normally supplies the wrapper and signing material; a
direct CLI invocation in this workspace looked like:

```bash
export DEVECO_SDK_HOME=<toolchain>/sdk
export NODE_PATH=<directory containing @ohos/hvigor and @ohos/hvigor-ohos-plugin>
node <toolchain>/hvigor/hvigor/bin/hvigor.js --no-daemon assembleHap
```

`CompileArkTS` and `PackageHap` succeed; a local signing configuration makes
`SignHap` require access to the certificates in `~/.ohos/config`, which this
CLI sandbox cannot read. Use DevEco Studio to sign, or build an unsigned copy
with `signingConfigs` removed. The output is
`entry/build/default/outputs/default/entry-default-unsigned.hap`.
The exact environment, diagnostics and verification limits are recorded in
[docs/BUILD_VERIFICATION.md](docs/BUILD_VERIFICATION.md).

### Static checks and launcher art

```bash
python3 tools/check_app.py        # ArkTS structure, imports, resources, icons
python3 tools/generate_app_icon.py  # neutral note-sheet launcher/splash art
```

`check_app.py` currently checks 32 `.ets` files with 0 errors and 0 warnings.

## Project layout

```text
entry/src/main/
├── ets/
│   ├── entryability/EntryAbility.ets     light window, page load, persistence flush
│   ├── pages/Index.ets                   root stack, size measurement, back handling
│   ├── core/                             theme, dates, Markdown parser + edit commands
│   ├── model/                            note/notebook interfaces and seed workspace
│   ├── store/                            observable AppStore + UiStore
│   ├── components/                       reusable UI, Markdown views, dialogs, drawer
│   └── views/                            DesktopShell, TabletShell, MobileShell
└── resources/
    ├── base/media/                       neutral launcher layers, start icon
    └── rawfile/
        ├── icons/                        46 Material outline icons
        └── media/                        optional demo image-insert posters
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for data flow, state ownership,
Markdown invariants and extension points, and
[docs/JOPLIN_PORT_PLAN.md](docs/JOPLIN_PORT_PLAN.md) for the production plan:
one AppScope with two device-specific entry HAPs (Electron for 2-in-1 and
RNOH/XComponent for phone/tablet), shared host HARs and the phased delivery
plan.

## Verification

Recorded in [docs/BUILD_VERIFICATION.md](docs/BUILD_VERIFICATION.md):

- Hvigor compile and HAP package: **0 compiler errors**. One informational
  ArkTS SysCap warning remains for `TextAreaController`. `SignHap` needs the
  local developer certificates and is not available inside this sandbox.
- Static checks: 32 `.ets` files, **0 errors / 0 warnings**.
- Pure logic tests of the seed counts/tags/order, Markdown block and inline
  parsing (including bare URLs), checkbox line toggle and toolbar edit
  commands: **all passed** under Node 24 with type stripping on mirrored
  TypeScript sources.
- Not verified: signed install, launch, visual layout, input, rotation/window
  resizing and Preferences round-trip on a real device. Those checks must be
  done from DevEco Studio or a signed build pipeline.

## Deliberate limits

The checked-in implementation is a native ArkUI port prototype, not a binary
embedding of Electron, React Native or the Joplin JavaScript codebase. It does
**not** implement Joplin's SQLite/`database.sqlite` format, JEX import/export,
plugins, resource viewers for PDFs and arbitrary images, Web Clipper, share targets,
sync targets (Joplin Server / S3 / WebDAV / Dropbox / OneDrive), or
end-to-end encryption. The editor is Markdown + preview; there is no rich-text
(WYSIWYG) editor. Those are discussed with a concrete module plan in
[docs/JOPLIN_PORT_PLAN.md](docs/JOPLIN_PORT_PLAN.md). Internal `:/...` links
and demo image references open explanatory dialogs rather than fabricated
files.

## License and credits

Joplin is open source under AGPL-3.0-or-later. This port follows that license:
see [LICENSE](LICENSE). No Joplin logo is used in the app or as a bundled
product asset; the supplied reference captures under `docs/` include the
upstream desktop icon for comparison. Asset sources and the Apache-2.0
Material Symbols attribution are listed in
[docs/CREDITS.md](docs/CREDITS.md) and
[third_party/MaterialIcons-LICENSE.txt](third_party/MaterialIcons-LICENSE.txt).
