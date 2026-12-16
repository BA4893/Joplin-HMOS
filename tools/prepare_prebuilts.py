#!/usr/bin/env python3
"""Restore prebuilt inputs that exceed GitHub's 100 MB per-file limit.

The repository contains all source and all smaller prebuilt assets. Two
required inputs are intentionally fetched instead of committed:

* mobile-entry/local-har/react-native-openharmony-0.82.30.har - copied from
  the pinned @react-native-oh/react-native-harmony npm package (also done by
  mobile-rn's postinstall hook).
* desktop-entry/libs/arm64-v8a/libelectron.so - extracted from the pinned
  HarmonyOS Electron runtime template archive.
"""

from __future__ import annotations

import argparse
import hashlib
import os
from pathlib import Path
import shutil
import sys
import tarfile
from urllib.error import URLError
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parents[1]

RNOH_SOURCE = (
    ROOT
    / "mobile-rn"
    / "node_modules"
    / "@react-native-oh"
    / "react-native-harmony"
    / "react_native_openharmony.har"
)
RNOH_TARGET = (
    ROOT / "mobile-entry" / "local-har" / "react-native-openharmony-0.82.30.har"
)
RNOH_SHA256 = "cac2b5d1b9ce7d306079218931db12489aaceb240002c9c32e6c13185c577011"

RUNTIME_URL = (
    "https://github.com/electerm/electerm-harmony/releases/download/v0.0.1/"
    "electron40_hap_electron_v40.0.0_20260629.tar.gz"
)
RUNTIME_NAME = "electron40_hap_electron_v40.0.0_20260629.tar.gz"
RUNTIME_SHA256 = "2aa90f983ac699be4389b66e10775094b9a5c4da99dc193a3ad213abe7c8c8a5"
ELECTRON_MEMBER = "electron144_ohos_hap/electron/libs/arm64-v8a/libelectron.so"
ELECTRON_TARGET = ROOT / "desktop-entry" / "libs" / "arm64-v8a" / "libelectron.so"
ELECTRON_SHA256 = "a1c3ad6ac4ba279a7ae47534ec6ecdad38099d3eafc3553f4816d089cbd0aefa"
CACHE_DIR = ROOT / ".cache" / "prebuilts"


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def copy_verified(source: Path, target: Path, expected_sha256: str) -> None:
    if sha256_file(source) != expected_sha256:
        raise RuntimeError(f"source digest mismatch: {source}")
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_name(f"{target.name}.tmp")
    try:
        shutil.copyfile(source, temporary)
        if sha256_file(temporary) != expected_sha256:
            raise RuntimeError("copied file digest mismatch")
        os.replace(temporary, target)
    finally:
        temporary.unlink(missing_ok=True)


def ensure_rnoh_har() -> bool:
    if RNOH_TARGET.exists() and sha256_file(RNOH_TARGET) == RNOH_SHA256:
        print(f"OK  {RNOH_TARGET.relative_to(ROOT)}")
        return True
    if not RNOH_SOURCE.exists():
        print(
            "MISSING  RNOH debug HAR. Run `npm install` in mobile-rn first "
            "(its postinstall hook restores this file).",
            file=sys.stderr,
        )
        return False
    try:
        copy_verified(RNOH_SOURCE, RNOH_TARGET, RNOH_SHA256)
    except RuntimeError as error:
        print(f"ERROR  {error}", file=sys.stderr)
        return False
    print(f"RESTORED  {RNOH_TARGET.relative_to(ROOT)}")
    return True


def download_runtime_archive(destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_name(f"{destination.name}.part")
    request = Request(RUNTIME_URL, headers={"User-Agent": "Joplin-HMOS-prebuilts"})
    print(f"Downloading {RUNTIME_URL}")
    try:
        with urlopen(request, timeout=120) as response, temporary.open("wb") as output:
            while True:
                chunk = response.read(1024 * 1024)
                if not chunk:
                    break
                output.write(chunk)
        if sha256_file(temporary) != RUNTIME_SHA256:
            raise RuntimeError("Electron runtime archive digest mismatch")
        os.replace(temporary, destination)
    except (OSError, URLError, RuntimeError) as error:
        raise RuntimeError(f"could not download Electron runtime: {error}") from error
    finally:
        temporary.unlink(missing_ok=True)


def ensure_electron_lib(runtime_tar: Path | None) -> bool:
    if ELECTRON_TARGET.exists() and sha256_file(ELECTRON_TARGET) == ELECTRON_SHA256:
        print(f"OK  {ELECTRON_TARGET.relative_to(ROOT)}")
        return True

    if runtime_tar is None:
        runtime_tar = CACHE_DIR / RUNTIME_NAME
        if not runtime_tar.exists():
            try:
                download_runtime_archive(runtime_tar)
            except RuntimeError as error:
                print(f"ERROR  {error}", file=sys.stderr)
                return False

    if sha256_file(runtime_tar) != RUNTIME_SHA256:
        print(
            f"ERROR  digest mismatch for Electron runtime archive: {runtime_tar}",
            file=sys.stderr,
        )
        return False

    temporary = ELECTRON_TARGET.with_name(f"{ELECTRON_TARGET.name}.tmp")
    try:
        with tarfile.open(runtime_tar, "r:gz") as archive:
            try:
                member = archive.getmember(ELECTRON_MEMBER)
            except KeyError:
                print(
                    f"ERROR  archive does not contain {ELECTRON_MEMBER}",
                    file=sys.stderr,
                )
                return False
            extracted = archive.extractfile(member)
            if extracted is None:
                print(f"ERROR  cannot extract {ELECTRON_MEMBER}", file=sys.stderr)
                return False
            ELECTRON_TARGET.parent.mkdir(parents=True, exist_ok=True)
            with temporary.open("wb") as output:
                shutil.copyfileobj(extracted, output)
        if sha256_file(temporary) != ELECTRON_SHA256:
            print("ERROR  extracted libelectron.so digest mismatch", file=sys.stderr)
            return False
        os.replace(temporary, ELECTRON_TARGET)
    except (OSError, tarfile.TarError) as error:
        print(f"ERROR  could not extract libelectron.so: {error}", file=sys.stderr)
        return False
    finally:
        temporary.unlink(missing_ok=True)

    print(f"RESTORED  {ELECTRON_TARGET.relative_to(ROOT)}")
    return True


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--runtime-tar",
        type=Path,
        help="use an already downloaded Electron runtime archive instead of downloading it",
    )
    arguments = parser.parse_args()

    har_ok = ensure_rnoh_har()
    electron_ok = ensure_electron_lib(arguments.runtime_tar)
    return 0 if har_ok and electron_ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
