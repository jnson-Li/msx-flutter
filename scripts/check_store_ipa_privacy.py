#!/usr/bin/env python3
"""Verify the three MMKV framework privacy manifests in a Store IPA."""

import argparse
import plistlib
import re
import sys
import zipfile
from xml.parsers.expat import ExpatError


FRAMEWORKS = ("MMKV", "MMKVCore", "mmkv_ios")


def check_ipa(path):
    with zipfile.ZipFile(path) as archive:
        names = archive.namelist()
        apps = [
            name.rsplit("/", 1)[0]
            for name in names
            if re.fullmatch(r"Payload/[^/]+\.app/Info\.plist", name)
        ]
        if len(apps) != 1:
            raise ValueError("Expected one main .app under Payload")

        errors = []
        for framework in FRAMEWORKS:
            entry = f"{apps[0]}/Frameworks/{framework}.framework/PrivacyInfo.xcprivacy"
            if names.count(entry) != 1:
                errors.append(f"Expected exactly one {entry}")
                continue
            try:
                manifest = plistlib.loads(archive.read(entry))
            except (ValueError, OverflowError, ExpatError):
                errors.append(f"Invalid privacy plist: {entry}")
                continue
            if not isinstance(manifest, dict) or not manifest:
                errors.append(f"Expected a nonempty privacy dictionary: {entry}")
                continue

            if "NSPrivacyAccessedAPITypes" in manifest:
                api_types = manifest["NSPrivacyAccessedAPITypes"]
                if not isinstance(api_types, list) or not api_types:
                    errors.append(
                        f"NSPrivacyAccessedAPITypes must be omitted or a nonempty array: {entry}"
                    )

    if errors:
        raise ValueError("\n".join(errors))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa")
    args = parser.parse_args()
    try:
        check_ipa(args.ipa)
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        print(error, file=sys.stderr)
        return 1
    print("Store IPA privacy manifests verified: " + ", ".join(FRAMEWORKS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
