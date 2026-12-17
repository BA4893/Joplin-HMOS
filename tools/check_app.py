#!/usr/bin/env python3
"""Static checks for the Joplin HarmonyOS two-entry skeleton.

Hvigor is the authority for ArkTS correctness. This script checks the things
that are easy to lose while the two-entry project is being assembled:
disjoint entry device types, valid module manifests, local HAR wiring,
referenced resources and imports, balanced ArkTS files and forbidden
constructs. It does not replace a build or a device run.
"""

from __future__ import annotations

import json
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENTRY_TYPES = {"entry"}
MODULE_TYPES = {"entry", "feature", "har", "shared"}
DEVICE_TYPES = {"phone", "tablet", "2in1", "tv", "wearable", "car"}
# The HarmonyOS Electron runtime and its Joplin host adaptations are vendored
# third-party ArkTS. Hvigor and the upstream runtime validate their ArkTS
# conventions; this project's stricter source checks apply to first-party code.
VENDOR_ARKTS_MODULES = {"desktop_entry", "web_engine"}
SEMVER_RE = re.compile(r"^\d+\.\d+\.\d+$")
IMPORT_RE = re.compile(
    r"import\s+(?:type\s+)?\{([^}]*)\}\s+from\s+['\"]([^'\"]+)['\"]", re.S
)
EXPORT_RE = re.compile(
    r"export\s+(?:default\s+)?(?:declare\s+)?(?:abstract\s+)?"
    r"(?:class|struct|function|enum|interface|const|let|var|type)"
    r"\s+([A-Za-z_][A-Za-z0-9_]*)"
)

errors: list[str] = []
warnings: list[str] = []


def fail(message: str) -> None:
    errors.append(message)


def warn(message: str) -> None:
    warnings.append(message)


@dataclass
class Module:
    name: str
    path: Path
    module_type: str
    device_types: set[str]
    package_name: str
    dependencies: dict[str, Path] = field(default_factory=dict)

    @property
    def src_main(self) -> Path:
        return self.path / "src/main"

    @property
    def ets_dir(self) -> Path:
        return self.src_main / "ets"

    @property
    def resources_dir(self) -> Path:
        return self.src_main / "resources"


def strip_code(source: str) -> str:
    """Replace strings/comments with spaces while preserving newlines."""
    out: list[str] = []
    i = 0
    n = len(source)
    state = "normal"
    while i < n:
        ch = source[i]
        nxt = source[i + 1] if i + 1 < n else ""
        if state == "normal":
            if ch == "/" and nxt == "/":
                state = "line"
                out.append("  ")
                i += 2
                continue
            if ch == "/" and nxt == "*":
                state = "block"
                out.append("  ")
                i += 2
                continue
            if ch in "'\"":
                state = "single" if ch == "'" else "double"
                out.append(" ")
                i += 1
                continue
            if ch == "`":
                state = "template"
                out.append(" ")
                i += 1
                continue
            out.append(ch)
            i += 1
            continue
        if state == "line":
            out.append("\n" if ch == "\n" else " ")
            if ch == "\n":
                state = "normal"
            i += 1
            continue
        if state == "block":
            out.append("\n" if ch == "\n" else " ")
            if ch == "*" and nxt == "/":
                out.append(" ")
                i += 2
                state = "normal"
                continue
            i += 1
            continue
        if state in ("single", "double", "template"):
            out.append("\n" if ch == "\n" else " ")
            if ch == "\\":
                out.append(" ")
                i += 2
                continue
            closing = "'" if state == "single" else ('"' if state == "double" else "`")
            if ch == closing:
                state = "normal"
            i += 1
            continue
    if state in ("single", "double", "template"):
        fail("unterminated string literal in file scan")
    return "".join(out)


def check_balance(path: Path, code: str) -> None:
    opens = "([{"
    closes = ")]}"
    stack: list[tuple[str, int]] = []
    line = 1
    for ch in code:
        if ch == "\n":
            line += 1
        if ch in opens:
            stack.append((ch, line))
        elif ch in closes:
            if not stack:
                fail(f"{path.relative_to(ROOT)}:{line}: unmatched closing {ch!r}")
                return
            top, top_line = stack.pop()
            if opens.index(top) != closes.index(ch):
                fail(
                    f"{path.relative_to(ROOT)}:{line}: {top!r} opened at line "
                    f"{top_line} closed by {ch!r}"
                )
                return
    for top, top_line in stack:
        fail(f"{path.relative_to(ROOT)}:{top_line}: unclosed {top!r}")


def strip_imports(code: str) -> str:
    return re.sub(
        r"import\s+(?:type\s+)?(?:[\w*\s{},]+)\s+from\s+['\"][^'\"]+['\"];?",
        "",
        code,
    )


def exported_names(path: Path) -> set[str]:
    code = strip_code(path.read_text(encoding="utf-8"))
    names = set(EXPORT_RE.findall(code))
    for group in re.findall(r"export\s*\{([^}]*)\}", code):
        for part in group.split(","):
            name = part.strip().split(" as ")[-1].strip()
            if name:
                names.add(name)
    return names


def load_json5(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    # The project files use // comments and trailing commas but no comments
    # inside strings; a line-comment strip is sufficient for these manifests.
    text = re.sub(r"(?m)//.*$", "", text)
    text = re.sub(r",\s*([}\]])", r"\1", text)
    return json.loads(text)


def resolve_module_file(module: Module, specifier: str, source_path: Path | None = None) -> Path | None:
    if specifier.startswith("."):
        base = source_path.parent if source_path is not None else module.path
        target = (base / specifier).resolve()
        candidates = [target, target.with_suffix(".ets"), target / "index.ets"]
        return next((candidate for candidate in candidates if candidate.is_file()), None)
    if specifier in module.dependencies:
        dep_path = module.dependencies[specifier]
        if dep_path.is_file():
            return None
        pkg = load_json5(dep_path / "oh-package.json5")
        main = pkg.get("main", "")
        if not main:
            return None
        target = (dep_path / main).resolve()
        return target if target.is_file() else None
    return None


def check_imports(path: Path, module: Module) -> None:
    text = path.read_text(encoding="utf-8")
    source_without_imports = strip_imports(strip_code(text))
    for match in IMPORT_RE.finditer(text):
        specifiers = [part.strip() for part in match.group(1).split(",") if part.strip()]
        specifier = match.group(2)
        target = resolve_module_file(module, specifier, path)
        if target is None:
            if not specifier.startswith("@") and specifier not in module.dependencies:
                fail(
                    f"{path.relative_to(ROOT)}: unresolved import {specifier!r}"
                )
            # @kit/@ohos imports are resolved by the toolchain.
        else:
            exports = exported_names(target)
            for spec in specifiers:
                clean = spec[5:].strip() if spec.startswith("type ") else spec
                imported = clean.split(" as ")[0].strip()
                local = clean.split(" as ")[-1].strip()
                if imported not in exports:
                    fail(
                        f"{path.relative_to(ROOT)}: {imported!r} is not exported by "
                        f"{target.relative_to(ROOT)}"
                    )
        for spec in specifiers:
            clean = spec[5:].strip() if spec.startswith("type ") else spec
            local = clean.split(" as ")[-1].strip()
            if not re.search(rf"\b{re.escape(local)}\b", source_without_imports):
                warn(f"{path.relative_to(ROOT)}: imported symbol {local!r} appears unused")


def check_structs(path: Path, code: str) -> None:
    for match in re.finditer(r"struct\s+([A-Za-z_][A-Za-z0-9_]*)\s*\{", code):
        start = match.end() - 1
        depth = 0
        end = len(code)
        for index in range(start, len(code)):
            if code[index] == "{":
                depth += 1
            elif code[index] == "}":
                depth -= 1
                if depth == 0:
                    end = index
                    break
        if "build(" not in code[start:end]:
            fail(f"{path.relative_to(ROOT)}: struct {match.group(1)} has no build()")


def module_for_path(path: Path, modules: list[Module]) -> Module | None:
    resolved = path.resolve()
    for module in modules:
        try:
            resolved.relative_to(module.path)
            return module
        except ValueError:
            continue
    return None


def check_able_resources(module: Module, manifest: dict) -> None:
    manifest_text = json.dumps(manifest)
    for kind, resource in re.findall(r'"\$(string|media|color|profile):([A-Za-z0-9_]+)"', manifest_text):
        if kind == "string":
            found = False
            for strings in module.resources_dir.glob("*/element/string.json"):
                data = load_json5(strings)
                if any(item.get("name") == resource for item in data.get("string", [])):
                    found = True
            if not found:
                fail(f"{module.name}: missing string resource {resource!r}")
        elif kind == "media":
            if not list(module.resources_dir.glob(f"*/media/{resource}.*")):
                fail(f"{module.name}: missing media resource {resource!r}")
        elif kind == "color":
            found = False
            for colors in module.resources_dir.glob("*/element/color.json"):
                data = load_json5(colors)
                if any(item.get("name") == resource for item in data.get("color", [])):
                    found = True
            if not found:
                fail(f"{module.name}: missing color resource {resource!r}")
        elif kind == "profile":
            if not list((module.resources_dir / "base/profile").glob(f"{resource}.json")):
                fail(f"{module.name}: missing profile resource {resource!r}")


def load_modules() -> list[Module]:
    profile = load_json5(ROOT / "build-profile.json5")
    raw_modules = profile.get("modules", [])
    if not raw_modules:
        fail("build-profile.json5 has no modules")
        return []
    modules: list[Module] = []
    seen_names: set[str] = set()
    for raw in raw_modules:
        name = raw.get("name", "")
        src_path = raw.get("srcPath", "")
        path = (ROOT / src_path).resolve()
        if not path.is_dir():
            fail(f"module {name!r}: srcPath {src_path!r} does not exist")
            continue
        if name in seen_names:
            fail(f"duplicate module name {name!r}")
        seen_names.add(name)
        package_path = path / "oh-package.json5"
        manifest_path = path / "src/main/module.json5"
        if not package_path.is_file() or not manifest_path.is_file():
            fail(f"module {name!r}: missing oh-package.json5 or module.json5")
            continue
        package = load_json5(package_path)
        module_json = load_json5(manifest_path)
        info = module_json.get("module", {})
        module_type = info.get("type", "")
        module_name = info.get("name", "")
        device_types = set(info.get("deviceTypes", []))
        if module_type not in MODULE_TYPES:
            fail(f"{path.relative_to(ROOT)}: unsupported module type {module_type!r}")
        if module_name != name:
            fail(f"{name}: module.json5 name is {module_name!r}")
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", module_name):
            fail(f"{name}: invalid HarmonyOS module name {module_name!r}")
        if not device_types:
            fail(f"{name}: deviceTypes is empty")
        invalid_devices = device_types - DEVICE_TYPES
        if invalid_devices:
            fail(f"{name}: unknown device types {sorted(invalid_devices)}")
        package_name = package.get("name", "")
        if package_name != module_name:
            fail(
                f"{name}: oh-package name {package_name!r} does not match module name "
                f"{module_name!r}"
            )
        if not SEMVER_RE.fullmatch(str(package.get("version", ""))):
            fail(f"{name}: oh-package version is not SemVer")
        dependencies: dict[str, Path] = {}
        for dep_name, dep_spec in package.get("dependencies", {}).items():
            if isinstance(dep_spec, str) and dep_spec.startswith("file:"):
                dep_path = (path / dep_spec[5:]).resolve()
                if not dep_path.exists():
                    fail(f"{name}: local dependency {dep_name!r} path does not exist")
                    continue
                if dep_path.is_dir():
                    dep_package = load_json5(dep_path / "oh-package.json5")
                    if dep_package.get("name") != dep_name:
                        fail(f"{name}: local dependency {dep_name!r} has a mismatched package name")
                elif dep_path.suffix != ".har" or not dep_path.is_file():
                    fail(f"{name}: local dependency {dep_name!r} is not a module directory or HAR file")
                    continue
                dependencies[dep_name] = dep_path
        entry = Module(
            name=name,
            path=path,
            module_type=module_type,
            device_types=device_types,
            package_name=package_name,
            dependencies=dependencies,
        )
        modules.append(entry)
        # Manifest-level checks.
        if module_type == "entry":
            abilities = info.get("abilities", [])
            main_element = info.get("mainElement", "")
            names = [ability.get("name", "") for ability in abilities]
            if main_element not in names:
                fail(f"{name}: mainElement {main_element!r} does not match an ability")
            if not info.get("pages"):
                fail(f"{name}: entry module has no pages profile")
            for ability in abilities:
                src_entry = ability.get("srcEntry", "")
                if not src_entry or not (entry.src_main / src_entry).is_file():
                    fail(f"{name}: ability source {src_entry!r} is missing")
            pages_ref = info.get("pages", "")
            if pages_ref.startswith("$profile:"):
                pages_path = entry.resources_dir / "base/profile" / (pages_ref[9:] + ".json")
                if not pages_path.is_file():
                    fail(f"{name}: pages profile {pages_path.relative_to(ROOT)} is missing")
                else:
                    pages = load_json5(pages_path).get("src", [])
                    for page in pages:
                        if not (entry.ets_dir / (page + ".ets")).is_file():
                            fail(f"{name}: page {page!r} is missing")
        elif module_type == "har":
            if info.get("abilities"):
                fail(f"{name}: HAR module must not declare abilities")
        check_able_resources(entry, module_json)
    return modules


def check_module_set(modules: list[Module]) -> None:
    entries = [module for module in modules if module.module_type == "entry"]
    if not entries:
        fail("no entry modules found")
    device_owner: dict[str, str] = {}
    for entry in entries:
        for device_type in sorted(entry.device_types):
            owner = device_owner.get(device_type)
            if owner is not None:
                fail(
                    f"device type {device_type!r} is targeted by both {owner!r} and "
                    f"{entry.name!r}"
                )
            device_owner[device_type] = entry.name
    # Local HARs must support every device type of entries that consume them.
    modules_by_path = {module.path: module for module in modules}
    for entry in entries:
        for dep_path in entry.dependencies.values():
            dep_module = modules_by_path.get(dep_path)
            if dep_module is None:
                if dep_path.is_dir():
                    fail(f"{entry.name}: local dependency {dep_path.relative_to(ROOT)} is not a project module")
                continue
            missing = entry.device_types - dep_module.device_types
            if missing:
                fail(
                    f"{entry.name}: local module {dep_module.name!r} does not support "
                    f"entry device types {sorted(missing)}"
                )
    # Detect an orphaned entry module left in the project root.
    active_paths = {module.path for module in modules}
    for path in ROOT.glob("*/src/main/module.json5"):
        if path.parents[2].resolve() not in active_paths:
            fail(
                f"{path.relative_to(ROOT)}: module directory is not listed in "
                "build-profile.json5"
            )


def check_artifacts_note() -> None:
    # Artifact checks are intentionally left to the Hvigor build.
    pass


def check_desktop_theme_patch() -> None:
    bundle = ROOT / "web-engine/src/main/resources/resfile/resources/app/main-html.bundle.js"
    if not bundle.is_file():
        fail("desktop Joplin renderer bundle is missing")
        return
    text = bundle.read_text(encoding="utf-8")
    if text.count("ohos-theme-sync:") != 1:
        fail(
            f"{bundle.relative_to(ROOT)}: HarmonyOS system-theme sync is missing; "
            "run tools/patch_joplin_desktop_theme.py"
        )
    if text.count("ohos-theme-screen-sync:") != 1:
        fail(
            f"{bundle.relative_to(ROOT)}: HarmonyOS live theme update for the Appearance screen is missing; "
            "run tools/patch_joplin_desktop_theme.py"
        )

    resources = ROOT / "web-engine/src/main/resources/resfile/resources/app"
    bridge = resources / "ohos-system-theme.cjs"
    main_ohos = resources / "main-ohos.cjs"
    if not bridge.is_file() or "joplin-system-theme.json" not in bridge.read_text(encoding="utf-8"):
        fail(f"{bridge.relative_to(ROOT)}: HarmonyOS system-theme host bridge is missing")
    if bridge.is_file() and "nativeTheme.themeSource" not in bridge.read_text(encoding="utf-8"):
        fail(f"{bridge.relative_to(ROOT)}: Electron nativeTheme override for native menus is missing")
    if bridge.is_file() and "setBackgroundColor" not in bridge.read_text(encoding="utf-8"):
        fail(f"{bridge.relative_to(ROOT)}: BrowserWindow background sync for the native menu strip is missing")
    if not main_ohos.is_file() or "require('./ohos-system-theme.cjs')" not in main_ohos.read_text(encoding="utf-8"):
        fail(f"{main_ohos.relative_to(ROOT)}: HarmonyOS system-theme host bridge is not loaded")
    if main_ohos.is_file():
        main_ohos_text = main_ohos.read_text(encoding="utf-8")
        theme_index = main_ohos_text.find("require('./ohos-system-theme.cjs')")
        joplin_index = main_ohos_text.find("require('./main.bundle.js')")
        if theme_index < 0 or joplin_index < 0 or theme_index > joplin_index:
            fail(
                f"{main_ohos.relative_to(ROOT)}: the system-theme bridge must load before "
                "the Joplin bundle so native menus get the right Electron theme"
            )

    theme_helper = ROOT / "web-engine/src/main/ets/utils/JoplinSystemTheme.ets"
    if not theme_helper.is_file():
        fail(f"{theme_helper.relative_to(ROOT)}: HarmonyOS system-theme publisher is missing")
    for relative_path in [
        "web-engine/src/main/ets/ability/WebAbility.ets",
        "web-engine/src/main/ets/application/WebAbilityStage.ets",
    ]:
        host_file = ROOT / relative_path
        if not host_file.is_file() or "JoplinSystemTheme.publish" not in host_file.read_text(encoding="utf-8"):
            fail(f"{relative_path}: HarmonyOS system theme is not published by the desktop host")


def check_desktop_tray_patch() -> None:
    bundle = ROOT / "web-engine/src/main/resources/resfile/resources/app/main-html.bundle.js"
    if not bundle.is_file():
        fail("desktop Joplin renderer bundle is missing")
        return
    text = bundle.read_text(encoding="utf-8")
    if text.count("ohos-tray-hide-quit:") != 1:
        fail(
            f"{bundle.relative_to(ROOT)}: Joplin's duplicate tray Quit is not hidden; "
            "run tools/patch_joplin_desktop_tray.py"
        )
        return
    marker_index = text.find("ohos-tray-hide-quit:")
    if "visible:false" not in text[marker_index:marker_index + 700]:
        fail(f"{bundle.relative_to(ROOT)}: the HarmonyOS tray Quit item is not marked hidden")

    status_bar = ROOT / "web-engine/src/main/ets/adapter/StatusBarManager.ets"
    if not status_bar.is_file():
        fail(f"{status_bar.relative_to(ROOT)}: HarmonyOS status bar adapter is missing")
        return
    status_bar_text = status_bar.read_text(encoding="utf-8")
    if (
        "isRenderableMenuItem(item)" not in status_bar_text
        or "isRenderableMenuItem(subItem)" not in status_bar_text
        or "item.visible !== false" not in status_bar_text
        or "typeof item.label === 'string'" not in status_bar_text
        or "item.label.length > 0" not in status_bar_text
    ):
        fail(
            f"{status_bar.relative_to(ROOT)}: the HarmonyOS status bar adapter must "
            "omit hidden and title-less menu items (including separators) from "
            "top-level and submenu lists"
        )


def check_desktop_quit_lifecycle() -> None:
    stage = ROOT / "desktop-entry/src/main/ets/Application/AbilityStage.ets"
    if not stage.is_file():
        fail(f"{stage.relative_to(ROOT)}: Joplin ability stage is missing")
        return
    text = stage.read_text(encoding="utf-8")
    if "extends WebAbilityStage" not in text:
        fail(f"{stage.relative_to(ROOT)}: Joplin ability stage no longer extends WebAbilityStage")
    if "async onPrepareTerminationAsync" not in text:
        fail(
            f"{stage.relative_to(ROOT)}: the Joplin ability stage must override "
            "onPrepareTerminationAsync so dock/system-tray Quit can close the app"
        )
    if "JoplinQuitSignal.request(this.context)" not in text:
        fail(
            f"{stage.relative_to(ROOT)}: dock/system-tray Quit must signal the "
            "Electron process to run Joplin's own quit flow"
        )
    if "PrepareTermination.CANCEL" not in text:
        fail(
            f"{stage.relative_to(ROOT)}: the ability stage must cancel HarmonyOS "
            "termination while Joplin's quit flow is in progress"
        )
    if "TERMINATE_IMMEDIATELY" in text or "await super.onPrepareTerminationAsync()" in text:
        fail(
            f"{stage.relative_to(ROOT)}: dock/system-tray Quit must not force "
            "HarmonyOS termination while Electron is still shutting down"
        )

    signal = ROOT / "desktop-entry/src/main/ets/utils/JoplinQuitSignal.ets"
    if not signal.is_file():
        fail(f"{signal.relative_to(ROOT)}: Joplin quit-request publisher is missing")
        return
    signal_text = signal.read_text(encoding="utf-8")
    if "joplin-quit-request.json" not in signal_text:
        fail(f"{signal.relative_to(ROOT)}: quit-request file name is missing")
    if "context.getApplicationContext().filesDir" not in signal_text or "context.filesDir" not in signal_text:
        fail(f"{signal.relative_to(ROOT)}: quit request must use the host files directories")

    bridge = ROOT / "web-engine/src/main/resources/resfile/resources/app/ohos-system-theme.cjs"
    if not bridge.is_file():
        fail(f"{bridge.relative_to(ROOT)}: HarmonyOS Electron main-process bridge is missing")
        return
    bridge_text = bridge.read_text(encoding="utf-8")
    for required in [
        "joplin-quit-request.json",
        "readQuitRequestIds",
        "seenQuitRequestIds",
        "globalThis.joplinBridge",
        "electronApp()",
        "joplin.quit()",
    ]:
        if required not in bridge_text:
            fail(
                f"{bridge.relative_to(ROOT)}: the Electron main-process bridge must "
                f"consume the quit request and run Joplin's own quit path (missing {required!r})"
            )


def check_mobile_dark_mode() -> None:
    required_colors = {
        "start_window_background",
        "app_background",
        "text_prompt_scrim",
        "text_prompt_surface",
        "text_prompt_input_background",
        "text_prompt_text",
        "text_prompt_placeholder",
    }
    color_files = {
        "base": ROOT / "mobile-entry/src/main/resources/base/element/color.json",
        "dark": ROOT / "mobile-entry/src/main/resources/dark/element/color.json",
    }
    values: dict[str, dict[str, str]] = {}
    for qualifier, path in color_files.items():
        if not path.is_file():
            fail(f"{path.relative_to(ROOT)}: mobile {qualifier} color resource is missing")
            continue
        try:
            data = load_json5(path)
        except Exception as error:
            fail(f"{path.relative_to(ROOT)}: invalid color resource: {error}")
            continue
        resource_values: dict[str, str] = {}
        for item in data.get("color", []):
            name = item.get("name")
            value = item.get("value")
            if isinstance(name, str) and isinstance(value, str):
                resource_values[name] = value
        values[qualifier] = resource_values
        missing = sorted(required_colors - resource_values.keys())
        if missing:
            fail(f"{path.relative_to(ROOT)}: missing mobile dark-mode colors {missing}")

    if "base" in values and "dark" in values:
        for name in ["start_window_background", "app_background", "text_prompt_surface", "text_prompt_text"]:
            if values["base"].get(name) == values["dark"].get(name):
                fail(
                    f"mobile-entry: {name!r} has the same light and dark value; "
                    "dark-mode resources must actually change the host UI"
                )

    prompt_host = ROOT / "mobile-entry/src/main/ets/rn/JoplinHarmonyTextPromptHost.ets"
    if not prompt_host.is_file():
        fail(f"{prompt_host.relative_to(ROOT)}: native text-prompt host is missing")
    else:
        prompt_text = prompt_host.read_text(encoding="utf-8")
        for name in [
            "text_prompt_scrim",
            "text_prompt_surface",
            "text_prompt_input_background",
            "text_prompt_text",
            "text_prompt_placeholder",
        ]:
            if f"$r('app.color.{name}')" not in prompt_text:
                fail(
                    f"{prompt_host.relative_to(ROOT)}: native text prompt must use "
                    f"the {name!r} color resource"
                )
        if re.search(r"#[0-9A-Fa-f]{3,8}\b", prompt_text):
            fail(f"{prompt_host.relative_to(ROOT)}: native text prompt must not hard-code colors")

    index = ROOT / "mobile-entry/src/main/ets/pages/Index.ets"
    if not index.is_file() or "$r('app.color.app_background')" not in index.read_text(encoding="utf-8"):
        fail(
            "mobile-entry/src/main/ets/pages/Index.ets: the RNOH root surface must "
            "use the system-following app_background color resource"
        )

    ability = ROOT / "mobile-entry/src/main/ets/entryability/RnohEntryAbility.ets"
    if ability.is_file():
        ability_text = ability.read_text(encoding="utf-8")
        if re.search(
            r"setColorMode\s*\(\s*ConfigurationConstant\.ColorMode\.COLOR_MODE_(?:LIGHT|DARK)",
            ability_text,
        ):
            fail(
                f"{ability.relative_to(ROOT)}: the mobile ability must not pin the "
                "application to a fixed light or dark color mode"
            )
        if (
            "JoplinSystemColorMode.update(this.context.config.colorMode)" not in ability_text
            or "JoplinSystemColorMode.update(config.colorMode)" not in ability_text
            or "override onForeground(): void" not in ability_text
        ):
            fail(
                f"{ability.relative_to(ROOT)}: the mobile ability must publish "
                "its system color mode on creation, configuration updates and foreground"
            )
    else:
        fail(f"{ability.relative_to(ROOT)}: mobile ability is missing")

    mode_state = ROOT / "mobile-entry/src/main/ets/utils/JoplinSystemColorMode.ets"
    if not mode_state.is_file():
        fail(f"{mode_state.relative_to(ROOT)}: mobile system color-mode state is missing")
    else:
        mode_text = mode_state.read_text(encoding="utf-8")
        for required in [
            "COLOR_MODE_DARK",
            "return 'dark'",
            "COLOR_MODE_LIGHT",
            "return 'light'",
        ]:
            if required not in mode_text:
                fail(f"{mode_state.relative_to(ROOT)}: missing color-mode mapping {required!r}")

    harmony_module = ROOT / "mobile-entry/src/main/ets/rn/JoplinHarmonyModule.ets"
    if not harmony_module.is_file() or "getSystemColorMode(): string" not in harmony_module.read_text(encoding="utf-8"):
        fail(
            "mobile-entry/src/main/ets/rn/JoplinHarmonyModule.ets: the native bridge "
            "must expose getSystemColorMode() to the Joplin renderer"
        )

    native_bridge = ROOT / "mobile-entry/src/main/cpp/JoplinHarmonyTurboModule.cpp"
    if (
        not native_bridge.is_file()
        or "ARK_METHOD_METADATA(getSystemColorMode, 0)" not in native_bridge.read_text(encoding="utf-8")
    ):
        fail(
            "mobile-entry/src/main/cpp/JoplinHarmonyTurboModule.cpp: "
            "getSystemColorMode is not registered in the native method map"
        )

    sync_script = ROOT / "mobile-rn/scripts/syncJoplinBundle.js"
    if sync_script.is_file():
        sync_text = sync_script.read_text(encoding="utf-8")
        for marker in ["ohos-mobile-theme-sync:", "ohos-mobile-theme-screen-sync:"]:
            if marker not in sync_text:
                fail(
                    f"{sync_script.relative_to(ROOT)}: the mobile bundle sync must "
                    f"apply the {marker!r} theme patches"
                )
    else:
        fail(f"{sync_script.relative_to(ROOT)}: mobile Joplin sync script is missing")

    bundle = ROOT / "mobile-entry/src/main/resources/rawfile/joplin.bundle.harmony.js"
    if not bundle.is_file():
        fail(f"{bundle.relative_to(ROOT)}: Joplin mobile bundle is missing")
        return
    bundle_text = bundle.read_text(encoding="utf-8")
    for required in [
        "themeAutoDetect",
        "AUTODETECT_THEME",
        "onSystemColorSchemeChange",
        "Appearance.addChangeListener",
        "Appearance.getColorScheme",
        "getSystemColorMode",
        "preferredLightTheme",
        "ohos-mobile-theme-sync:",
        "ohos-mobile-theme-screen-sync:",
    ]:
        if required not in bundle_text:
            fail(
                f"{bundle.relative_to(ROOT)}: Joplin mobile theme auto-detection is "
                f"missing the {required!r} hook required for system dark mode"
            )
    for marker in ["ohos-mobile-theme-sync:", "ohos-mobile-theme-screen-sync:"]:
        if bundle_text.count(marker) != 1:
            fail(
                f"{bundle.relative_to(ROOT)}: expected exactly one {marker!r} patch; "
                "run the mobile Joplin sync"
            )


def check_mobile_shortcuts() -> None:
    module_dir = ROOT / "mobile-entry"
    manifest_path = module_dir / "src/main/module.json5"
    if not manifest_path.is_file():
        fail(f"{manifest_path.relative_to(ROOT)}: mobile module manifest is missing")
        return
    manifest = load_json5(manifest_path).get("module", {})
    abilities = manifest.get("abilities", [])
    ability = next((a for a in abilities if a.get("name") == "RnohEntryAbility"), None)
    if ability is None:
        fail(f"{manifest_path.relative_to(ROOT)}: RnohEntryAbility is missing")
        return
    metadata = ability.get("metadata", [])
    if not any(
        item.get("name") == "ohos.ability.shortcuts"
        and item.get("resource") == "$profile:shortcuts_config"
        for item in metadata
    ):
        fail(
            f"{manifest_path.relative_to(ROOT)}: RnohEntryAbility must reference "
            "$profile:shortcuts_config through ohos.ability.shortcuts metadata"
        )
    if ability.get("launchType") != "singleton":
        fail(
            f"{manifest_path.relative_to(ROOT)}: RnohEntryAbility must remain a "
            "singleton so an existing task can receive shortcut wants through onNewWant"
        )

    shortcuts_path = module_dir / "src/main/resources/base/profile/shortcuts_config.json"
    if not shortcuts_path.is_file():
        fail(
            f"{shortcuts_path.relative_to(ROOT)}: mobile launcher shortcut "
            "configuration is missing"
        )
        return
    try:
        shortcuts = json.loads(shortcuts_path.read_text(encoding="utf-8")).get("shortcuts", [])
    except json.JSONDecodeError as error:
        fail(f"{shortcuts_path.relative_to(ROOT)}: invalid JSON ({error})")
        return

    strings_path = module_dir / "src/main/resources/base/element/string.json"
    try:
        label_strings = {
            item.get("name"): item.get("value")
            for item in json.loads(strings_path.read_text(encoding="utf-8")).get("string", [])
        }
    except (OSError, json.JSONDecodeError):
        label_strings = {}
        fail(f"{strings_path.relative_to(ROOT)}: shortcut labels could not be read")

    expected_shortcuts = [
        ("new_note", "shortcut_new_note", "New note", "newNote"),
        ("new_todo", "shortcut_new_todo", "New to-do", "newTodo"),
    ]
    for shortcut_id, label_key, label_value, action in expected_shortcuts:
        matching = [item for item in shortcuts if item.get("shortcutId") == shortcut_id]
        if len(matching) != 1:
            fail(
                f"{shortcuts_path.relative_to(ROOT)}: expected exactly one "
                f"{shortcut_id!r} shortcut, found {len(matching)}"
            )
            continue
        shortcut = matching[0]
        if shortcut.get("label") != f"$string:{label_key}":
            fail(
                f"{shortcuts_path.relative_to(ROOT)}: {shortcut_id!r} must use "
                f"$string:{label_key}"
            )
        if label_strings.get(label_key) != label_value:
            fail(
                f"{strings_path.relative_to(ROOT)}: {label_key!r} must be "
                f"{label_value!r} for the {shortcut_id!r} shortcut"
            )
        if shortcut.get("icon") != "$media:app_icon":
            fail(
                f"{shortcuts_path.relative_to(ROOT)}: {shortcut_id!r} must use "
                "$media:app_icon"
            )
        wants = shortcut.get("wants", [])
        if not any(
            want.get("bundleName") == "com.appfactory.joplin"
            and want.get("moduleName") == "mobile_entry"
            and want.get("abilityName") == "RnohEntryAbility"
            and want.get("parameters", {}).get("quickAction") == action
            for want in wants
        ):
            fail(
                f"{shortcuts_path.relative_to(ROOT)}: {shortcut_id!r} must launch "
                f"mobile_entry/RnohEntryAbility with quickAction={action!r}"
            )

    icon_path = module_dir / "src/main/resources/base/media/app_icon.png"
    if not icon_path.is_file():
        fail(f"{icon_path.relative_to(ROOT)}: shortcut icon media is missing")

    shortcut_actions = module_dir / "src/main/ets/utils/JoplinShortcutActions.ets"
    shortcut_actions_text = shortcut_actions.read_text(encoding="utf-8") if shortcut_actions.is_file() else ""
    for required in ["quickAction", "newNote", "newTodo", "static record(", "static consume()"]:
        if required not in shortcut_actions_text:
            fail(
                f"{shortcut_actions.relative_to(ROOT)}: missing launcher shortcut "
                f"queue logic {required!r}"
            )

    ability_path = module_dir / "src/main/ets/entryability/RnohEntryAbility.ets"
    ability_text = ability_path.read_text(encoding="utf-8") if ability_path.is_file() else ""
    for required in [
        "override onNewWant(",
        "JoplinShortcutActions.record(want)",
    ]:
        if required not in ability_text:
            fail(
                f"{ability_path.relative_to(ROOT)}: missing launcher shortcut "
                f"handling {required!r}"
            )

    harmony_module_path = module_dir / "src/main/ets/rn/JoplinHarmonyModule.ets"
    harmony_text = harmony_module_path.read_text(encoding="utf-8") if harmony_module_path.is_file() else ""
    if "consumeShortcutAction(): string" not in harmony_text:
        fail(
            f"{harmony_module_path.relative_to(ROOT)}: consumeShortcutAction() "
            "must be exposed to the Joplin renderer"
        )

    cpp_path = module_dir / "src/main/cpp/JoplinHarmonyTurboModule.cpp"
    cpp_text = cpp_path.read_text(encoding="utf-8") if cpp_path.is_file() else ""
    if "ARK_METHOD_METADATA(consumeShortcutAction, 0)" not in cpp_text:
        fail(
            f"{cpp_path.relative_to(ROOT)}: consumeShortcutAction is not registered "
            "in the native bridge method map"
        )

    sync_script = ROOT / "mobile-rn/scripts/syncJoplinBundle.js"
    sync_text = sync_script.read_text(encoding="utf-8") if sync_script.is_file() else ""
    for required in ["ohos-mobile-quick-actions:", "consumeShortcutAction"]:
        if required not in sync_text:
            fail(
                f"{sync_script.relative_to(ROOT)}: missing launcher shortcut patch "
                f"marker {required!r}"
            )

    bundle_path = module_dir / "src/main/resources/rawfile/joplin.bundle.harmony.js"
    bundle_text = bundle_path.read_text(encoding="utf-8") if bundle_path.is_file() else ""
    if bundle_text.count("ohos-mobile-quick-actions:") != 1:
        fail(
            f"{bundle_path.relative_to(ROOT)}: expected exactly one launcher-shortcut "
            "patch; run the mobile Joplin sync"
        )
    if "QuickActions unsupported on HarmonyOS bridge." in bundle_text:
        fail(
            f"{bundle_path.relative_to(ROOT)}: the Harmony bundle still disables "
            "launcher shortcuts"
        )


def main() -> int:
    modules = load_modules()
    check_module_set(modules)
    check_desktop_theme_patch()
    check_desktop_tray_patch()
    check_desktop_quit_lifecycle()
    check_mobile_dark_mode()
    check_mobile_shortcuts()
    ets_files: list[Path] = []
    skipped_vendor_ets = 0
    for module in modules:
        for path in sorted(module.path.rglob("*.ets")):
            if any(part in {"build", "oh_modules", ".cxx", ".test"} for part in path.parts):
                continue
            if module.name in VENDOR_ARKTS_MODULES:
                skipped_vendor_ets += 1
                continue
            ets_files.append(path)
            source = path.read_text(encoding="utf-8")
            code = strip_code(source)
            check_balance(path, code)
            check_imports(path, module)
            check_structs(path, code)
            if re.search(r"\b(any|unknown)\b", code):
                fail(f"{path.relative_to(ROOT)}: forbidden any/unknown type")
            if re.search(r"[A-Za-z0-9_\)\]]!\.", source):
                fail(f"{path.relative_to(ROOT)}: non-null assertion is not allowed in ArkTS")
            if "stopPropagation" in code:
                fail(f"{path.relative_to(ROOT)}: ClickEvent.stopPropagation is not available")
    app = load_json5(ROOT / "AppScope/app.json5")
    if not app.get("app", {}).get("bundleName"):
        fail("AppScope/app.json5 has no bundleName")
    if not app.get("app", {}).get("label"):
        fail("AppScope/app.json5 has no label")
    print(
        f"Checked {len(ets_files)} .ets files in {len([m for m in modules if m.module_type == 'entry'])} "
        f"entry modules and {len([m for m in modules if m.module_type == 'har'])} HAR modules"
    )
    if skipped_vendor_ets:
        print(
            f"Skipped {skipped_vendor_ets} vendored Electron-runtime ArkTS files "
            f"in {', '.join(sorted(VENDOR_ARKTS_MODULES))} (Hvigor is authoritative)"
        )
    for message in errors:
        print("ERROR:", message)
    for message in warnings:
        print("WARN:", message)
    print(f"{len(errors)} errors, {len(warnings)} warnings")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
