import plistlib
import os
import shutil
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import zipfile


PROJECT_ROOT = Path(__file__).resolve().parents[2]
SCRIPT = PROJECT_ROOT / "scripts/check_store_ipa_privacy.py"
MMKV_MANIFEST = PROJECT_ROOT / "ios/PrivacyManifests/MMKV/PrivacyInfo.xcprivacy"
MANIFEST = plistlib.dumps({"NSPrivacyTracking": False})
FRAMEWORKS = ("MMKV", "MMKVCore", "mmkv_ios")


class StorePrivacyTest(unittest.TestCase):
    def run_check(self, manifests, info=None):
        with tempfile.TemporaryDirectory() as directory:
            ipa = Path(directory) / "App Store.ipa"
            with zipfile.ZipFile(ipa, "w") as archive:
                archive.writestr("Payload/MSX.app/Info.plist", plistlib.dumps(info or {}))
                for name, data in manifests.items():
                    archive.writestr(
                        f"Payload/MSX.app/Frameworks/{name}.framework/PrivacyInfo.xcprivacy",
                        data,
                    )
            return subprocess.run(
                [sys.executable, SCRIPT, ipa], capture_output=True, text=True
            )

    def test_accepts_all_embedded_manifests(self):
        manifests = {name: MMKV_MANIFEST.read_bytes() for name in FRAMEWORKS}
        result = self.run_check(manifests)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_store_plist_differs_only_in_debug_network_settings(self):
        ios = PROJECT_ROOT / "ios/MSX"
        internal = plistlib.loads((ios / "Info.plist").read_bytes())
        store = plistlib.loads((ios / "Info-Store.plist").read_bytes())
        ats = internal["NSAppTransportSecurity"]
        exceptions = ats.pop("NSExceptionDomains")
        for host in ("localhost", "127.0.0.1"):
            self.assertTrue(exceptions[host]["NSExceptionAllowsInsecureHTTPLoads"])
        self.assertEqual(internal.pop("NSBonjourServices"), ["_dartVmService._tcp"])
        self.assertTrue(internal.pop("NSLocalNetworkUsageDescription"))
        self.assertTrue(internal.pop("MSXSimulatorRepositoryPath"))
        self.assertEqual(store, internal)
        self.assertIs(store["NSAppTransportSecurity"]["NSAllowsArbitraryLoads"], False)
        for locale in ("en", "zh-Hans", "zh-Hant"):
            localized = ios / f"{locale}.lproj/InfoPlist.strings"
            self.assertIn("NSLocalNetworkUsageDescription", localized.read_text())

    @unittest.skipUnless(shutil.which("plutil") and sys.platform == "darwin", "requires macOS plutil")
    def test_store_build_strips_localized_debug_permission_after_copy(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            strings = root / "MSX.app/zh-Hans.lproj/InfoPlist.strings"
            strings.parent.mkdir(parents=True)
            original = {"NSLocalNetworkUsageDescription": "Local", "NSCameraUsageDescription": "Camera"}
            strings.write_bytes(plistlib.dumps(original, fmt=plistlib.FMT_BINARY))
            script = PROJECT_ROOT / "scripts/strip_store_local_network_strings.sh"
            env = dict(os.environ, TARGET_BUILD_DIR=str(root),
                       UNLOCALIZED_RESOURCES_FOLDER_PATH="MSX.app")
            subprocess.run(["sh", script], env=dict(env, CONFIGURATION="Release"), check=True)
            self.assertEqual(plistlib.loads(strings.read_bytes()), original)
            subprocess.run(["sh", script], env=dict(env, CONFIGURATION="Release-Store"), check=True)
            self.assertEqual(plistlib.loads(strings.read_bytes()), {"NSCameraUsageDescription": "Camera"})

    def test_rejects_broad_ats_exceptions(self):
        for key in ("NSAllowsArbitraryLoads", "NSAllowsLocalNetworking"):
            with self.subTest(key=key):
                result = self.run_check(dict.fromkeys(FRAMEWORKS, MANIFEST),
                                        {"NSAppTransportSecurity": {key: True}})
                self.assertEqual(result.returncode, 1)
                self.assertIn(key, result.stderr)

    def test_rejects_malformed_entries_and_array_fields(self):
        for manifest in (
            {"NSPrivacyAccessedAPITypes": [{}]},
            {"NSPrivacyAccessedAPITypes": [{"NSPrivacyAccessedAPIType": "Example",
                                          "NSPrivacyAccessedAPITypeReasons": [""]}]},
            {"NSPrivacyTrackingDomains": "invalid"},
            {"NSPrivacyCollectedDataTypes": False},
        ):
            with self.subTest(manifest=manifest):
                result = self.run_check(dict.fromkeys(FRAMEWORKS, plistlib.dumps(manifest)))
                self.assertEqual(result.returncode, 1)
                self.assertIn(next(iter(manifest)), result.stderr)

    def test_missing_app_info_has_clear_error(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "Missing.ipa"
            with zipfile.ZipFile(path, "w"):
                pass
            result = subprocess.run([sys.executable, SCRIPT, path], capture_output=True, text=True)
            self.assertEqual(result.returncode, 1)
            self.assertIn("Expected one main .app", result.stderr)
            self.assertNotIn("Traceback", result.stderr)

    def test_project_rename_updates_both_plist_paths(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            script = root / "scripts/rename_ios_project_name.py"
            script.parent.mkdir()
            script.write_bytes((PROJECT_ROOT / "scripts" / script.name).read_bytes())
            old_project = root / "ios/MXCM.xcodeproj"
            old_project.mkdir(parents=True)
            old_app = root / "ios/MXCM"
            old_app.mkdir()
            plist_names = ("Info.plist", "Info-Store.plist")
            for name in plist_names:
                (old_app / name).write_bytes((PROJECT_ROOT / "ios/MSX" / name).read_bytes())
            (old_project / "project.pbxproj").write_text(
                "\n".join(f"INFOPLIST_FILE = MXCM/{name};" for name in plist_names)
            )

            result = subprocess.run(
                [sys.executable, script, "--yes"], capture_output=True, text=True
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            project = root / "ios/MSX.xcodeproj/project.pbxproj"
            for name in plist_names:
                self.assertTrue((root / "ios/MSX" / name).is_file())
                self.assertIn(f"INFOPLIST_FILE = MSX/{name};", project.read_text())
            (root / "ios/MSX/Info-Store.plist").unlink()
            missing = subprocess.run(
                [sys.executable, script, "--yes"], capture_output=True, text=True
            )
            self.assertEqual(missing.returncode, 1)
            self.assertIn("Info-Store.plist", missing.stdout)

    def test_rejects_debug_network_configuration_in_store_ipa(self):
        configurations = {
            "NSLocalNetworkUsageDescription": {"NSLocalNetworkUsageDescription": "Debug"},
            "NSBonjourServices": {"NSBonjourServices": ["_dartVmService._tcp"]},
            "MSXSimulatorRepositoryPath": {"MSXSimulatorRepositoryPath": "debug/path"},
            **{
                host: {"NSAppTransportSecurity": {"NSExceptionDomains": {
                    host: {"NSExceptionAllowsInsecureHTTPLoads": True}
                }}}
                for host in ("localhost", "127.0.0.1")
            },
        }
        for key, info in configurations.items():
            with self.subTest(key=key):
                result = self.run_check(dict.fromkeys(FRAMEWORKS, MANIFEST), info)
                self.assertEqual(result.returncode, 1)
                self.assertIn(key, result.stderr)

    def test_rejects_empty_or_non_array_accessed_api_types_in_each_framework(self):
        for api_types in ([], "invalid"):
            with self.subTest(api_types=api_types):
                invalid = plistlib.dumps(
                    {"NSPrivacyTracking": False, "NSPrivacyAccessedAPITypes": api_types}
                )
                result = self.run_check(dict.fromkeys(FRAMEWORKS, invalid))
                self.assertEqual(result.returncode, 1)
                for framework in FRAMEWORKS:
                    self.assertIn(
                        f"{framework}.framework/PrivacyInfo.xcprivacy", result.stderr
                    )
                self.assertIn("NSPrivacyAccessedAPITypes", result.stderr)

    def test_accepts_a_manifest_with_a_declared_accessed_api(self):
        manifest = plistlib.dumps({
            "NSPrivacyTracking": False,
            "NSPrivacyAccessedAPITypes": [{
                "NSPrivacyAccessedAPIType": "NSPrivacyAccessedAPICategoryFileTimestamp",
                "NSPrivacyAccessedAPITypeReasons": ["C617.1"],
            }],
        })
        result = self.run_check(dict.fromkeys(FRAMEWORKS, manifest))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_reports_missing_and_invalid_manifests(self):
        invalid_xml = b"<?xml version='1.0'?><plist><dict></plist>"
        result = self.run_check({"MMKV": MANIFEST, "MMKVCore": invalid_xml})
        self.assertEqual(result.returncode, 1)
        self.assertIn("Invalid privacy plist: Payload/MSX.app/Frameworks/MMKVCore.framework", result.stderr)
        self.assertIn("mmkv_ios.framework/PrivacyInfo.xcprivacy", result.stderr)


if __name__ == "__main__":
    unittest.main()
