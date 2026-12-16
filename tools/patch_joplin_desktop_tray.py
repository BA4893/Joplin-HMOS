#!/usr/bin/env python3
"""Remove Joplin's duplicate tray Quit.

HarmonyOS appends its own system-managed Quit entry to a system-tray menu.
Joplin's renderer also adds an "Open Joplin", separator, "Quit" tray menu, so
the resulting menu contains two Quit entries.

This patch marks Joplin's own Quit entry as invisible. The host's
StatusBarManager adapter omits invisible menu items and title-less entries
(Joplin's separator has no label) before sending a menu to the system, so the
visible menu shows "Open Joplin" plus HarmonyOS's own separator and
system-managed Quit.

Run this after replacing web-engine's Joplin Desktop payload. It is idempotent
and fails loudly if the expected upstream tray template shape changes.
"""

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BUNDLE = ROOT / "web-engine/src/main/resources/resfile/resources/app/main-html.bundle.js"

MARKER = "ohos-tray-hide-quit:"

ORIGINAL = (
    '{label:(0,Wmn._)("Quit"),click:o(()=>{t.quitWithSyncCheck('
    'r=>this.store().dispatch(r),this.store().getState().syncPending)},"click")}'
)

PATCHED = (
    '{/* ohos-tray-hide-quit: HarmonyOS appends its own system Quit; hide '
    'Joplin\'s own entry while keeping the preceding separator. */'
    'label:(0,Wmn._)("Quit"),visible:false,click:o(()=>{t.quitWithSyncCheck('
    'r=>this.store().dispatch(r),this.store().getState().syncPending)},"click")}'
)


def main() -> int:
    text = BUNDLE.read_text(encoding="utf-8")

    marker_count = text.count(MARKER)
    if marker_count == 1:
        if text.count(PATCHED) != 1:
            raise SystemExit(
                f"{BUNDLE}: the tray patch marker is present but the expected "
                "menu item is not. Review tools/patch_joplin_desktop_tray.py."
            )
        print("Joplin Desktop tray Quit suppression is already applied.")
        return 0
    if marker_count > 1:
        raise SystemExit(f"{BUNDLE}: found {marker_count} tray patch markers.")

    count = text.count(ORIGINAL)
    if count != 1:
        raise SystemExit(
            f"Expected one upstream tray Quit item in {BUNDLE}, found {count}. "
            "The Joplin Desktop payload has changed; review the tray patch before updating it."
        )

    BUNDLE.write_text(text.replace(ORIGINAL, PATCHED), encoding="utf-8")
    print(f"Patched {BUNDLE.relative_to(ROOT)} to hide Joplin's duplicate tray Quit.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
