#!/usr/bin/env python3
"""Verify the app's network configuration and all privacy manifests in a Store IPA."""

import argparse
import plistlib
import re
import sys
import zipfile
from xml.parsers.expat import ExpatError


FRAMEWORKS = ("MMKV", "MMKVCore", "mmkv_ios")


def check_app_info(archive, entry):
    try:
        info = plistlib.loads(archive.read(entry))
    except (ValueError, OverflowError, ExpatError):
        return [f"Invalid app plist: {entry}"]
    if not isinstance(info, dict):
        return [f"Expected an app info dictionary: {entry}"]

    services = info.get("NSBonjourServices", [])
    ats = info.get("NSAppTransportSecurity", {})
    if not isinstance(services, list) or not isinstance(ats, dict):
        return [f"Invalid Bonjour services or ATS dictionary: {entry}"]
    exceptions = ats.get("NSExceptionDomains", {})
    if not isinstance(exceptions, dict):
        return [f"Invalid ATS exception domains dictionary: {entry}"]

    debug_entries = [
        key for key in ("NSLocalNetworkUsageDescription", "MSXSimulatorRepositoryPath")
        if key in info
    ]
    debug_entries.extend(
        key for key in ("NSAllowsArbitraryLoads", "NSAllowsLocalNetworking")
        if ats.get(key, False) is not False
    )
    if "_dartVmService._tcp" in services:
        debug_entries.append("NSBonjourServices (_dartVmService._tcp)")
    debug_entries.extend(
        f"NSExceptionDomains ({host})" for host in exceptions
        if host.lower() in {"localhost", "127.0.0.1"}
    )
    errors = [f"Debug network setting {key} is not allowed: {entry}" for key in debug_entries]
    if "NSUserTrackingUsageDescription" in info:
        errors.append(f"Tracking permission is not used by the app: {entry}")
    return errors


def nonempty_string(value):
    return isinstance(value, str) and bool(value.strip())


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

        errors = check_app_info(archive, f"{apps[0]}/Info.plist")
        for entry in names:
            if not re.fullmatch(re.escape(apps[0]) + r"/[^/]+\.lproj/InfoPlist\.strings", entry):
                continue
            content = archive.read(entry)
            key = "NSLocalNetworkUsageDescription"
            if any(key.encode(encoding) in content
                   for encoding in ("utf-8", "utf-16-le", "utf-16-be")):
                errors.append(f"Debug permission description is not allowed: {entry}")
        retired_frameworks = sorted({
            component
            for name in names if name.startswith(apps[0] + "/Frameworks/")
            for component in [name.split("/")[3]]
            if component.lower().startswith(("adjust", "zendesk"))
        })
        errors.extend(f"Retired framework is still bundled: {name}" for name in retired_frameworks)
        manifests = [name for name in names if name.startswith(apps[0] + "/")
                     and name.endswith("/PrivacyInfo.xcprivacy")]
        for framework in FRAMEWORKS:
            entry = f"{apps[0]}/Frameworks/{framework}.framework/PrivacyInfo.xcprivacy"
            if entry not in manifests:
                errors.append(f"Expected exactly one {entry}")

        for entry in sorted(set(manifests)):
            if manifests.count(entry) != 1:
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
                elif any(
                    not isinstance(api, dict)
                    or not nonempty_string(api.get("NSPrivacyAccessedAPIType"))
                    or not isinstance(api.get("NSPrivacyAccessedAPITypeReasons"), list)
                    or not api["NSPrivacyAccessedAPITypeReasons"]
                    or not all(map(nonempty_string, api["NSPrivacyAccessedAPITypeReasons"]))
                    for api in api_types
                ):
                    errors.append(f"Invalid NSPrivacyAccessedAPITypes entry: {entry}")
            for key in ("NSPrivacyTrackingDomains", "NSPrivacyCollectedDataTypes"):
                if key in manifest and not isinstance(manifest[key], list):
                    errors.append(f"{key} must be an array: {entry}")
            if manifest.get("NSPrivacyTracking") is True or manifest.get("NSPrivacyTrackingDomains"):
                errors.append(f"Unexpected tracking declaration: {entry}")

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
    print("Store IPA network configuration and all embedded privacy manifests verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
