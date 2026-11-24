#!/usr/bin/env python3
"""Remove empty required-reason API arrays from copied CocoaPods resources."""

import argparse
import os
from pathlib import Path
import plistlib
import sys
from xml.parsers.expat import ExpatError


def normalize(root, app_resources):
    if not root.is_dir():
        raise ValueError(f"Missing copied bundle: {root}")
    def manifest_paths():
        if not app_resources:
            yield from root.rglob("PrivacyInfo.xcprivacy")
            return
        # Executable bundles are normalized by their embedding/signing phase.
        for folder, children, files in os.walk(root):
            children[:] = sorted(
                name for name in children
                if name not in {"Frameworks", "PlugIns", "Watch"}
                and Path(name).suffix not in {".framework", ".appex", ".app"}
            )
            if "PrivacyInfo.xcprivacy" in files:
                yield Path(folder) / "PrivacyInfo.xcprivacy"

    for manifest in sorted(manifest_paths()):
        if not manifest.resolve().is_relative_to(root.resolve()):
            raise ValueError(f"Privacy manifest points outside copied bundle: {manifest}")
        payload = manifest.read_bytes()
        info = plistlib.loads(payload)
        if not isinstance(info, dict):
            raise ValueError(f"Expected a privacy dictionary: {manifest}")
        if info.get("NSPrivacyAccessedAPITypes") != []:
            continue
        if any((parent / "_CodeSignature").is_dir() for parent in
               manifest.parents if parent != root and parent.is_relative_to(root)):
            raise ValueError(f"Cannot normalize a separately signed nested bundle: {manifest}")
        del info["NSPrivacyAccessedAPITypes"]
        fmt = plistlib.FMT_BINARY if payload.startswith(b"bplist00") else plistlib.FMT_XML
        manifest.write_bytes(plistlib.dumps(info, fmt=fmt, sort_keys=False))
        print(f"Removed empty NSPrivacyAccessedAPITypes: {manifest.relative_to(root)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--app-resources", action="store_true")
    args = parser.parse_args()
    try:
        normalize(args.root, args.app_resources)
    except (OSError, ValueError, OverflowError, ExpatError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
