# Archived native ArkUI prototype

`native-arkui/` is a snapshot of the earlier fully native ArkTS/ArkUI
prototype of the Joplin workspace. It was useful for exploring the desktop,
tablet and phone layouts, the Markdown editor/preview, the logo-free window
chrome and the native UI verification setup.

It is **not part of the active build**. The active project is now the
two-entry skeleton:

- `desktop-entry` (`desktop_entry`) for `2in1`;
- `mobile-entry` (`mobile_entry`) for `phone` and `tablet`;
- `common` for shared HarmonyOS host code.

The production target remains the Electron desktop entry and the RNOH mobile
entry described in
[docs/JOPLIN_PORT_PLAN.md](../docs/JOPLIN_PORT_PLAN.md). The archived snapshot
is kept as a visual/interaction reference and as the prior verification
record; its own README and docs describe that prototype.
