#!/usr/bin/env python3
"""Add the HarmonyOS system-theme sync to the packaged Joplin Desktop bundle.

Joplin Desktop decides its active theme from Electron's nativeTheme, but the
visible "Preferred light theme" setting is normally a static user preference.
The HarmonyOS desktop product requirement is for that preference to reflect the
current system mode while automatic theme switching is enabled: Dark when
HarmonyOS dark mode is on, Light when it is off.

Because Joplin's Appearance screen keeps a copy of the settings in local
component state, the screen also receives a lifecycle update so the visible
theme controls change while the screen remains open. Unsaved user edits
(tracked by the screen) are left untouched.

Run this after replacing web-engine's Joplin Desktop payload. The script is
idempotent and fails loudly if the expected upstream bundle shape changes.
"""

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BUNDLE = ROOT / "web-engine/src/main/resources/resfile/resources/app/main-html.bundle.js"

ORIGINAL = (
    'handleThemeAutoDetect(){Co.default.value("themeAutoDetect")&&'
    '((0,Eu.default)().shouldUseDarkColors()?'
    'Co.default.setValue("theme",Co.default.value("preferredDarkTheme")):'
    'Co.default.setValue("theme",Co.default.value("preferredLightTheme")))}'
)

PATCHED = (
    'handleThemeAutoDetect(){'
    'if(!Co.default.value("themeAutoDetect"))return;'
    '/* ohos-theme-sync: keep Preferred light theme aligned with the system mode. */'
    'const ohosDark=(0,Eu.default)().shouldUseDarkColors();'
    'Co.default.setValue("preferredLightTheme",ohosDark?2:1);'
    'Co.default.setValue("theme",ohosDark?Co.default.value("preferredDarkTheme"):'
    'Co.default.value("preferredLightTheme"))}'
)

CONFIG_ORIGINAL = "UNSAFE_componentWillMount(){this.setState({settings:this.props.settings})}"

CONFIG_PATCHED = (
    CONFIG_ORIGINAL
    + "componentDidUpdate(prevProps){"
    + "/* ohos-theme-screen-sync: reflect external theme-setting updates in the open Appearance controls. */"
    + "if(!this.state||!this.state.settings||!this.state.changedSettingKeys||"
    + "!prevProps.settings||!this.props.settings||prevProps.settings===this.props.settings)return;"
    + 'const keys=["theme","preferredLightTheme"];'
    + "const next=Object.assign({},this.state.settings);"
    + "let changed=false;"
    + "for(const key of keys){"
    + "if(this.state.changedSettingKeys.indexOf(key)>=0)continue;"
    + "if(next[key]!==this.props.settings[key]){next[key]=this.props.settings[key];changed=true;}"
    + "}"
    + "if(changed)this.setState({settings:next});"
    + "}"
)


def replace_once(text: str, before: str, after: str, description: str) -> str:
    count = text.count(before)
    if count != 1:
        raise SystemExit(
            f"Expected one upstream {description} in {BUNDLE}, found {count}. "
            "The Joplin Desktop payload has changed; review the theme patch before updating it."
        )
    return text.replace(before, after)


def main() -> int:
    text = BUNDLE.read_text(encoding="utf-8")
    changed = False

    if PATCHED not in text:
        text = replace_once(text, ORIGINAL, PATCHED, "handleThemeAutoDetect")
        changed = True

    if CONFIG_PATCHED not in text:
        text = replace_once(text, CONFIG_ORIGINAL, CONFIG_PATCHED, "Appearance component mount")
        changed = True

    if not changed:
        print("Joplin Desktop theme sync and Appearance live sync are already applied.")
        return 0

    BUNDLE.write_text(text, encoding="utf-8")
    print(f"Patched {BUNDLE.relative_to(ROOT)} for HarmonyOS system theme sync and Appearance live sync.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
