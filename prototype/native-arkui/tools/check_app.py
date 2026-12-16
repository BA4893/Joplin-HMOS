#!/usr/bin/env python3
"""Static checks for the Joplin HarmonyOS port.

Compilation with Hvigor is the authority for ArkTS correctness; this script
catches structural mistakes early (unresolved imports, stale resource paths,
missing icon registrations, forbidden constructs and broken page manifests)
without needing a device or the HarmonyOS SDK.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAIN = ROOT / "entry/src/main"
ETS = MAIN / "ets"
RAWFILE = MAIN / "resources/rawfile"
ICON_REGISTRY = ETS / "components/IconAssets.ets"

errors: list[str] = []
warnings: list[str] = []


def fail(message: str) -> None:
    errors.append(message)


def warn(message: str) -> None:
    warnings.append(message)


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
        fail("unterminated string literal")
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
    names: set[str] = set()
    pattern = (
        r"export\s+(?:default\s+)?(?:declare\s+)?"
        r"(?:abstract\s+)?(?:class|struct|function|enum|interface|const|let|var|type)"
        r"\s+([A-Za-z_][A-Za-z0-9_]*)"
    )
    for match in re.finditer(pattern, code):
        names.add(match.group(1))
    for match in re.finditer(r"export\s*\{([^}]*)\}", code):
        for part in match.group(1).split(","):
            name = part.strip().split(" as ")[-1].strip()
            if name:
                names.add(name)
    return names


def check_imports(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    unused_code = strip_imports(strip_code(text))
    for match in re.finditer(
        r"import\s+(?:type\s+)?\{([^}]*)\}\s+from\s+['\"]([^'\"]+)['\"]",
        text,
    ):
        specifiers = [part.strip() for part in match.group(1).split(",") if part.strip()]
        specifier = match.group(2)
        if not specifier.startswith("."):
            continue
        target = (path.parent / specifier).resolve()
        candidates = [target, target.with_suffix(".ets"), target / "index.ets"]
        resolved = next((candidate for candidate in candidates if candidate.is_file()), None)
        if resolved is None:
            fail(f"{path.relative_to(ROOT)}: unresolved import {specifier!r}")
            continue
        exports = exported_names(resolved)
        for spec in specifiers:
            clean = spec[5:].strip() if spec.startswith("type ") else spec
            imported = clean.split(" as ")[0].strip()
            local = clean.split(" as ")[-1].strip()
            if imported not in exports:
                fail(
                    f"{path.relative_to(ROOT)}: {imported!r} is not exported by "
                    f"{resolved.relative_to(ROOT)}"
                )
            if not re.search(rf"\b{re.escape(local)}\b", unused_code):
                warn(f"{path.relative_to(ROOT)}: imported symbol {local!r} appears unused")


def check_icons() -> None:
    if not ICON_REGISTRY.is_file():
        fail("missing IconAssets.ets")
        return
    registry = ICON_REGISTRY.read_text(encoding="utf-8")
    registry_icons = set(re.findall(r"static readonly ic_([a-z0-9_]+)\s*:\s*Resource", registry))
    files = {path.name[3:-4] for path in (RAWFILE / "icons").glob("ic_*.svg")}
    if registry_icons != files:
        fail(
            "icon registry and rawfile/icons differ: missing in registry "
            f"{sorted(files - registry_icons)}, missing on disk {sorted(registry_icons - files)}"
        )
    by_name = set(re.findall(r"if \(name === '([a-z0-9_]+)'\)", registry))
    if registry_icons != by_name:
        fail("IconAssets.byName does not cover every registered icon")
    for path in ETS.rglob("*.ets"):
        if path == ICON_REGISTRY:
            continue
        text = path.read_text(encoding="utf-8")
        for match in re.finditer(r"icon:\s*'([a-z0-9_]+)'", text):
            if match.group(1) not in registry_icons:
                fail(
                    f"{path.relative_to(ROOT)}: icon {match.group(1)!r} is missing from IconAssets"
                )
        for match in re.finditer(r"name:\s*'([a-z0-9_]+)'", text):
            if match.group(1) in registry_icons:
                continue
            # 'name' is also used for dialog/route fields, so only block values
            # that look like icon identifiers and are inside an AppIcon call.
            window = text[max(0, match.start() - 40):match.start()]
            if "AppIcon(" in window:
                fail(
                    f"{path.relative_to(ROOT)}: icon {match.group(1)!r} is missing from IconAssets"
                )


def check_resources() -> None:
    for path in ETS.rglob("*.ets"):
        text = path.read_text(encoding="utf-8")
        for match in re.finditer(r"\$rawfile\('([^']+)'\)", text):
            raw = match.group(1)
            if raw.startswith("media/") or raw.startswith("icons/"):
                if not (RAWFILE / raw).is_file():
                    fail(f"{path.relative_to(ROOT)}: missing rawfile {raw!r}")
        for match in re.finditer(r"\$r\('app\.media\.([^']+)'\)", text):
            media = match.group(1)
            candidates = list((MAIN / "resources").glob(f"*/media/{media}.*"))
            if not candidates:
                fail(f"{path.relative_to(ROOT)}: missing media resource {media!r}")


def check_forbidden() -> None:
    for path in ETS.rglob("*.ets"):
        text = path.read_text(encoding="utf-8")
        code = strip_code(text)
        if re.search(r"\b(any|unknown)\b", code):
            fail(f"{path.relative_to(ROOT)}: forbidden any/unknown type")
        if re.search(r"[A-Za-z0-9_\)\]]!\.", text):
            fail(f"{path.relative_to(ROOT)}: non-null assertion is not allowed in ArkTS")
        if "stopPropagation" in code:
            fail(f"{path.relative_to(ROOT)}: ClickEvent.stopPropagation is not available")


def check_manifests() -> None:
    app = json.loads((ROOT / "AppScope/app.json5").read_text(encoding="utf-8"))
    module = json.loads((MAIN / "module.json5").read_text(encoding="utf-8"))
    pages = json.loads(
        (MAIN / "resources/base/profile/main_pages.json").read_text(encoding="utf-8")
    )
    module_info = module.get("module", {})
    device_types = set(module_info.get("deviceTypes", []))
    for required in ("phone", "tablet", "2in1"):
        if required not in device_types:
            fail(f"entry module is missing device type {required!r}")
    main_element = module_info.get("mainElement", "")
    abilities = module_info.get("abilities", [])
    if not any(ability.get("name") == main_element for ability in abilities):
        fail("mainElement does not match an ability")
    for ability in abilities:
        entry = ability.get("srcEntry", "")
        if entry and not (MAIN / entry).is_file():
            fail(f"ability source is missing: {entry}")
    for page in pages.get("src", []):
        if not (ETS / (page + ".ets")).is_file():
            fail(f"page listed in main_pages.json is missing: {page}")
    for match in re.finditer(r'"\$string:([A-Za-z0-9_]+)"', json.dumps(module)):
        resource = match.group(1)
        if resource == "app_name":
            continue
        found = False
        for strings in (MAIN / "resources").glob("*/element/string.json"):
            data = json.loads(strings.read_text(encoding="utf-8"))
            if any(item.get("name") == resource for item in data.get("string", [])):
                found = True
        if not found:
            fail(f"module references missing string resource {resource!r}")
    if not app.get("app", {}).get("bundleName"):
        fail("AppScope/app.json5 has no bundleName")


def main() -> int:
    ets_files = sorted(ETS.rglob("*.ets"))
    for path in ets_files:
        source = path.read_text(encoding="utf-8")
        code = strip_code(source)
        check_balance(path, code)
        check_imports(path)
        check_structs_file(path, code)
    check_icons()
    check_resources()
    check_forbidden()
    check_manifests()

    print(f"Checked {len(ets_files)} .ets files")
    for message in errors:
        print("ERROR:", message)
    for message in warnings:
        print("WARN:", message)
    print(f"{len(errors)} errors, {len(warnings)} warnings")
    return 1 if errors else 0


def check_structs_file(path: Path, code: str) -> None:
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


if __name__ == "__main__":
    sys.exit(main())
