# Architecture

This document describes the checked-in native ArkUI prototype. The production
architecture — one AppScope with a 2-in-1 Electron entry HAP and a
phone/tablet RNOH entry HAP — is in
[JOPLIN_PORT_PLAN.md](JOPLIN_PORT_PLAN.md).

## Design stance

Joplin's desktop client is Electron + React + Node and its mobile client is
React Native. This checked-in prototype does not embed either runtime; it takes
the **native ArkUI** path so the workspace can be exercised without them.
Huawei now provides a HarmonyOS-adapted Electron runtime and RNOH provides the
React Native/XComponent bridge; the production plan uses those in separate
device-specific entries.

- the Markdown workspace and local data model are implemented once in ArkTS;
- `DesktopShell`, `TabletShell` and `MobileShell` are presentation shells over
  that model;
- no JavaScript runtime, WebView or Node process is required to show notes;
- all user data stays in ArkData Preferences and no runtime permissions are
  requested.

The model, store and editing commands are deliberately independent of the
shells. The production plan replaces this presentation layer with the upstream
Electron and React Native apps and keeps the prototype as a design reference;
it does not reuse this prototype's data model.

## Runtime diagram

```text
EntryAbility (light mode, window, lifecycle flush)
  └─ pages/Index.ets (@Entry @ComponentV2)
       ├─ measures the window → UiStore.updateSize()
       ├─ reads deviceInfo.deviceType → UiStore.setDeviceClass()
       ├─ routes back gestures → UiStore.handleBack()
       └─ Stack
            ├─ DesktopShell | TabletShell | MobileShell
            ├─ DrawerHost          (when uiStore.drawerOpen)
            └─ DialogHost          (when uiStore.dialog != NONE)

AppStore  ── notes, notebooks, selection, filters, sort, persistence
UiStore   ── device class, window size, shell policy, overlays, editor mode

Shells and components read both observable singletons directly.
```

State is V2 observable state (`@ObservedV2`, `@Trace`, `@ComponentV2`,
`@Param`, `@Event`, `@Local`). There is no prop drilling for workspace data:
components subscribe to the fields they read through the singletons, and
mutations replace the affected array. This keeps note edits, selection and
search results consistent across the sidebar, list and editor.

## Source map

| Area | Files | Responsibility |
| --- | --- | --- |
| Entry | `entryability/EntryAbility.ets`, `pages/Index.ets` | Window/background configuration, root stack, page lifecycle, size/device measurement, back dispatch |
| Domain | `model/Models.ets`, `model/SeedData.ets` | `Note`/`Notebook`/`TagCount` contracts, sort modes, seed workspace |
| State | `store/AppStore.ets` | Observable workspace, filtering, mutations, ArkData Preferences encoding |
| UI state | `store/UiStore.ets` | Device/window classification, shell constraints, navigation and overlays |
| Editing logic | `core/MarkdownParser.ets`, `core/MarkdownEditing.ets` | Markdown → blocks/inline spans, checkbox line toggle, selection-aware edit commands |
| Presentation | `views/DesktopShell.ets`, `views/TabletShell.ets`, `views/MobileShell.ets` | Shell composition |
| Workspace UI | `components/DesktopMenuBar.ets`, `Sidebar*.ets`, `NoteListPane.ets`, `MobileAppBar.ets`, `NavRail.ets`, `NoteEditorPane.ets` | Windows menu strip, notebook navigation, list, editor header/toolbar and mobile app bar |
| Markdown UI | `components/MarkdownBody.ets`, `TagsBar.ets` | Block/tables/images/inline rendering, fixed tag strip |
| Overlays | `components/DrawerHost.ets`, `DialogHost.ets` | Notebook drawer and all modal dialogs |
| Primitives | `components/AppIcon.ets`, `AppIconButton.ets`, `AppMenuButton.ets`, `AppButton.ets`, `CheckMark.ets`, `SearchBox.ets`, `IconAssets.ets` | Reusable visual primitives |
| Design tokens | `core/Theme.ets`, `core/TimeFormat.ets` | Palette, sizes and timestamp formatting |

## Data model and seed

`Note` fields: `id`, `title`, `body` (Markdown source), `notebookId`, `tags`,
`isTodo`, `completed`, `isPinned`, `createdAt`, `updatedAt`.

`Notebook` fields: `id`, `title`, `parentId` (`''` for a top-level notebook),
`createdAt`, `updatedAt`.

On a fresh install the store seeds 33 notes in four top-level notebooks:

- `Joplin Notes` (8 notes);
- `Notes 3` (6 notes);
- `Notes 4` (5 notes);
- `Vault` (14 notes).

`Vault` is selected and `note_joplin_in_joplin` ("Joplin in Joplin") is the
default note. Its timestamp is local 15 December 2022 21:39, matching the
reference header; Vault's note timestamps are one hour apart so the default
Updated-descending order reproduces the reference list. The eight tags and
counts are `ideas` 1, `introduction` 1, `joplin` 2, `learning` 1,
`productivity` 1, `tutorial` 4, `working` 1 and `zettelkasten` 1. The selected
note carries `joplin` and `learning` and its source body contains the internal
links, bare URL, headings and bullet lists seen in the reference.

The seed is intentionally used instead of empty state so first-run evaluation
shows the intended Joplin workspace. After the first successful initialization
it is written once; user changes are never overwritten by the seed except via
the explicit **Restore sample notes** action.

## Persistence

`AppStore` stores one JSON document at key `workspace_v2` in the preferences
file `joplin_workspace`:

```json
{
  "version": 2,
  "notes": [],
  "notebooks": [],
  "selectedNoteId": "",
  "selectedNotebookId": "",
  "selectedTag": "",
  "sortMode": "updated",
  "sortReversed": false,
  "hideCompleted": false,
  "expandedNotebookIds": [],
  "lastSavedAt": 0
}
```

`uiStore` state (overlays, editor layout, phone pane, focus mode) is transient
and is not persisted. On load, saved selections are checked against the loaded
data; a stale notebook, tag or note id is repaired before the UI renders.

Writes use a 420 ms debounce (`APPStore.schedulePersist`) and `flushSync()`.
`EntryAbility.onBackground`, `onWindowStageDestroy` and `onDestroy` call
`persistNow()` so a pending edit survives the app leaving the foreground.
Failures are caught and surfaced in Settings; if preferences cannot be opened
the app still runs from memory and reports that.

The rail footer is local status only: it shows the local note count, the
persisted last-save time, "(local only)" and "Sync not configured."; its
`Synchronise` button opens Settings. No remote-sync state is simulated.

The payload is intentionally JSON+Preferences rather than upstream Joplin's
SQLite schema. That keeps this prototype small and offline, but it means it
cannot read or sync a real Joplin profile. See
[JOPLIN_PORT_PLAN.md](JOPLIN_PORT_PLAN.md) for the SQLite/sync work.

## Query and selection pipeline

`AppStore.visibleNotes()` is the single query path used by the list, counts and
selection repair:

1. If `query` is non-empty, notes are searched globally (title, body, tag
   names, notebook title). Tokens are split on spaces and all must match; a
   token of the form `tag:name` requires that tag.
2. Otherwise the list is scoped by the selected notebook (including all
   descendant notebooks) and/or the selected tag, and completed to-dos are
   removed when `hideCompleted` is set.
3. The result is sorted by Updated (descending), Title (case-insensitive then
   update time) or Created (descending); `sortReversed` reverses the chosen
   base order for the direction-arrow control.

Selection changes go through methods that preserve the invariant "the
selected note is visible when anything is visible": notebook/tag/all-notes
selection clears search, search keeps the current note when a query has no
matches, and deleting or hiding the selected note picks the first remaining
note. A note selection also chooses the shell-appropriate pane through
`UiStore` (for phones, `openNoteFromList` switches to the note pane).

Notebook counts include descendants. Deleting/moving/tagging notes updates
counts and tag chips reactively because they read the same arrays.

## Shell policy and overlays

`UiStore` combines `deviceInfo.deviceType` with the measured content width:

- `usesDesktopShell` is true only for `2in1` (or unknown/preview) at
  ≥ 1000 vp. The full sidebar is exclusive to this shell.
- `usesTabletShell` is true for a tablet (or a non-desktop 2-in-1) at
  ≥ 680 vp. It uses a 56 vp rail, a 260 vp note list and the editor.
- `usesMobileShell` is the fallback. Phones always use it, so landscape does
  not turn a phone into a three-pane desktop.

Focus mode (`focusMode` + a selected note) collapses the desktop sidebar and
list. `desktopFocusActive` is also used by the width calculations, so the
editor's content width grows correctly while focused. Focus mode is disabled
when the shell ceases to be the desktop shell.

The desktop 2-in-1 geometry is derived from the reference capture: the rail
scales to about 9.8% of the window (clamped 180–232 vp), the list to about
16.7% (250–350 vp), a light 8 vp pane gap separates them, and the remainder
is split equally between Markdown source and rendered preview. Source/preview
split view requires at least 560 vp of editor width on the desktop shell and
760 vp on the tablet shell; narrower windows fall back to preview-only while
the `M↓` / pencil controls still allow source-only editing.

The drawer is mounted above all shells by `Index`; it hosts the same `Sidebar`
component used on the desktop and is opened by the tablet rail and phone list
app bar. The desktop notebook-create button is revealed on header hover so
the resting rail matches the reference; it is always present in the touch
drawer. `DialogHost` switches on `UiStore.dialog` to render one modal at a
time. Each modal card handles its own content; a tap on the scrim dismisses
it. The custom cards get their actions from the same store methods as the rest
of the UI.

`Index.onBackPress()` delegates to `UiStore.handleBack()`, whose order is:
dialog → drawer → source-only editor → focus mode → phone note-to-list. This
makes the system back gesture and the visible back buttons agree without a
router stack.

## Windows menu strip

The 2-in-1 experience includes a Windows-style in-window menu strip above the
shell: **File, Edit, View, Go, Notebook, Note, Tools, Help**. Each label uses
an underlined first-letter mnemonic, pale-blue hover state and white bar. The
strip is app content; the operating system still owns the native window
title bar. `UiStore.showsDesktopMenu` keeps it on 2-in-1 / desktop-capable
devices in both the desktop shell and the tablet fallback used by narrow
2-in-1 windows. Phones and devices classified as tablets use the mobile
shells without it.

`components/DesktopMenuBar.ets` uses native ArkUI `bindMenu` pop-ups behind
each label. The items are functional rather than decorative:

- **File/Note**: new note and new to-do (`AppStore.createNote(true)`), new
  notebook, and the selected-note actions from `noteMenuItems()`.
- **Edit**: find in notes (focuses the note-list search field), rename note
  (focuses the editor title field), and edit tags. Search and title inputs
  have stable ArkUI ids for this focus hand-off.
- **View**: split/source/preview layout, focus mode, and the shared sort /
  hide-completed items from `sortMenuItems()`.
- **Go/Notebook**: all notes and jump to each top-level notebook.
- **Tools**: settings/options, synchronise (opens settings; no sync engine is
  present) and restore sample notes.
- **Help**: about, Joplin website and Joplin forum links.

The menu is data-driven from the same `AppStore` / `UiStore` actions as the
rest of the UI, so it stays in step with notebook and note changes. Alt-key
mnemonic navigation is visual only; pointer/touch menu opening is implemented.

## Markdown and the editor

`MarkdownParser.ets` is a small line-oriented parser. It supports:

- `#`–`######` headings;
- paragraphs and blockquotes;
- `- [ ]` / `- [x]` task lists, preserving the original source line index and
  two-space indentation level;
- bullet and numbered lists;
- pipe tables with a separator row and ragged-row normalization;
- image-only lines grouped into an image block;
- fenced code blocks and horizontal rules.

Inline parsing produces spans for bold, italic, strikethrough, inline code and
links, and auto-links bare `http://` / `https://` URLs. The renderer maps
those spans to ArkUI `Span` styles. No HTML is rendered and no Markdown
extension/plugin is loaded.

`NoteEditorPane` has three layouts shared by the shells:

- **Split** (the desktop default): Markdown source on the left, rendered
  preview on the right, a vertical divider between them, and the tag strip at
  the bottom of the source pane only. This is the reference desktop's 4-pane
  arrangement.
- **Source**: only the `TextArea` plus tag strip at the full editor width.
- **Preview**: a `Scroll` containing `NoteBodyView` plus the tag strip.
  Phones use it by default and split requests degrade to it when the editor
  is below the shell's split threshold (560 vp desktop, 760 vp tablet).

The `M↓` segment toggles source visibility (preview ↔ split/source); the
pencil segment expands to source-only or returns to split/preview. The state
lives in `UiStore.editorLayout`. Formatting commands pressed while in preview
append Markdown at the end and open the source pane. The editor tracks
`onTextSelectionChange`; toolbar commands update the Markdown and restore the
resulting selection with a `TextAreaController`. A non-empty selection is
used when present, otherwise the command appends a placeholder.

`MarkdownEditing.ets` is pure and deterministic (text and selection in,
text and selection out). Wrapping commands (`bold`, `italic`, `strike`,
`code`, `link`, `codeblock`) wrap/insert around the selection; line commands
(`bullet`, `numbered`, `checklist`, `heading`) prefix the affected lines;
`table` inserts a pipe-table template.

The renderer keys blocks with `JSON.stringify(block)` because ArkUI `ForEach`
does not re-run an item builder for an unchanged key; inline spans key on
their content as well. This avoids stale text after source edits while keeping
the parser and rendering free of mutable DOM-like state.

Images resolve only from the bundled `media/piano.png` and `media/vinyl.png`
demo posters (inserted explicitly from the toolbar dialog); any other source
renders an in-place placeholder rather than initiating an unrequested network
fetch. Internal `:/...` links and demo image references show an explanation
sheet because no Joplin resource store is bundled.

## Theme and resources

`AppColors`/`AppMetrics` centralize the charcoal rail (`#313640`, with a black
selected row), cool-grey list and white paper palette, plus phone/toolbar
metric values. Icons are Material Symbols outline SVGs in
`resources/rawfile/icons` (46 at present), exposed through the generated
`IconAssets.byName()` registry and tinted with `Image.fillColor`. Transparent
background shapes and inline fills were removed from the SVGs so tinting
applies uniformly. The icon registry, all rawfile references and page/resource
manifests are checked by `tools/check_app.py`.

The launcher uses HarmonyOS layered-icon assets:
`background.png` (slate gradient) and `foreground.png` (a white note sheet with
cut-out lines) in `AppScope/resources/base/media` and the entry module.
`startIcon.png` is the rounded-square start-window icon. No Joplin logo is
used in the app or launcher and no logo is drawn in the rail, editor, loading
view or tablet rail; the supplied reference captures under `docs/` include the
upstream titlebar icon for comparison only.
`tools/generate_app_icon.py` regenerates the launcher/splash art; see
[CREDITS.md](CREDITS.md).

## What is intentionally not here

- No RNOH, XComponent, Hermes bundle or React Native dependency.
- No sync targets or end-to-end encryption.
- No Joplin SQLite schema, plugin system, resource FTS, PDF viewer, share
  sheet, notifications/reminders, biometric lock, voice/camera or clipper.
- No support for user-selected local images other than the two demo posters.
- No rich-text (WYSIWYG) editor; the desktop `M↓` / pencil control switches
  Markdown source visibility rather than Joplin's editor type.
- No dynamic language switching; dates use fixed English month names.

These are prototype scope decisions, not hidden simulations. The production
port — Electron for 2-in-1 and RNOH for phone/tablet in two device-specific
entry HAPs — is described in [JOPLIN_PORT_PLAN.md](JOPLIN_PORT_PLAN.md).
