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
NORMALIZER = PROJECT_ROOT / "scripts/normalize_store_privacy_manifests.py"
POD_HOOK = PROJECT_ROOT / "scripts/ios_store_privacy.rb"
MMKV_MANIFEST = PROJECT_ROOT / "ios/PrivacyManifests/MMKV/PrivacyInfo.xcprivacy"
MANIFEST = plistlib.dumps({"NSPrivacyTracking": False})
FRAMEWORKS = ("MMKV", "MMKVCore", "mmkv_ios")


class StorePrivacyTest(unittest.TestCase):
    def run_check(self, manifests, info=None, extra_manifests=None):
        with tempfile.TemporaryDirectory() as directory:
            ipa = Path(directory) / "App Store.ipa"
            with zipfile.ZipFile(ipa, "w") as archive:
                archive.writestr("Payload/MSX.app/Info.plist", plistlib.dumps(info or {}))
                for name, data in manifests.items():
                    archive.writestr(
                        f"Payload/MSX.app/Frameworks/{name}.framework/PrivacyInfo.xcprivacy",
                        data,
                    )
                for path, data in (extra_manifests or {}).items():
                    archive.writestr(f"Payload/MSX.app/{path}", data)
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

    def test_rejects_empty_api_array_outside_mmkv(self):
        paths = (
            "Frameworks/Example.framework/Resource.bundle/PrivacyInfo.xcprivacy",
            "Example.bundle/PrivacyInfo.xcprivacy",
        )
        invalid = plistlib.dumps({"NSPrivacyTracking": False, "NSPrivacyAccessedAPITypes": []})
        result = self.run_check(dict.fromkeys(FRAMEWORKS, MANIFEST),
                                extra_manifests=dict.fromkeys(paths, invalid))
        self.assertEqual(result.returncode, 1)
        for path in paths:
            self.assertIn(path, result.stderr)

    def test_rejects_retired_frameworks_and_tracking(self):
        manifest = plistlib.dumps({"NSPrivacyTracking": True})
        result = self.run_check(dict.fromkeys(FRAMEWORKS, MANIFEST),
                                info={"NSUserTrackingUsageDescription": "Fixture"},
                                extra_manifests={
                                    "Frameworks/AdjustSdk.framework/PrivacyInfo.xcprivacy": manifest,
                                    "Frameworks/ZendeskSDK.framework/PrivacyInfo.xcprivacy": MANIFEST,
                                })
        self.assertEqual(result.returncode, 1)
        self.assertIn("Tracking permission is not used by the app", result.stderr)
        self.assertIn("Unexpected tracking declaration", result.stderr)
        self.assertIn("Retired framework is still bundled: AdjustSdk.framework", result.stderr)
        self.assertIn("Retired framework is still bundled: ZendeskSDK.framework", result.stderr)

    def test_normalization_preserves_tracking_and_nonempty_api_reasons(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            nested = root / "Resource.bundle"
            nested.mkdir()
            changed = nested / "PrivacyInfo.xcprivacy"
            info = {
                "NSPrivacyTracking": True,
                "NSPrivacyTrackingDomains": ["tracking.example.test"],
                "NSPrivacyAccessedAPITypes": [],
            }
            changed.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_BINARY))
            unchanged = root / "PrivacyInfo.xcprivacy"
            valid = plistlib.dumps({
                "NSPrivacyAccessedAPITypes": [{
                    "NSPrivacyAccessedAPIType": "NSPrivacyAccessedAPICategoryUserDefaults",
                    "NSPrivacyAccessedAPITypeReasons": ["CA92.1"],
                }],
            })
            unchanged.write_bytes(valid)

            for _ in range(2):
                result = subprocess.run(
                    [sys.executable, NORMALIZER, root], capture_output=True, text=True
                )
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(unchanged.read_bytes(), valid)
                self.assertTrue(changed.read_bytes().startswith(b"bplist00"))
                self.assertEqual(plistlib.loads(changed.read_bytes()), {
                    "NSPrivacyTracking": True,
                    "NSPrivacyTrackingDomains": ["tracking.example.test"],
                })

    def test_normalizes_app_root_and_nested_resources_but_skips_code_bundles(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            payload = plistlib.dumps({"NSPrivacyTracking": False,
                                      "NSPrivacyAccessedAPITypes": []})
            clean = plistlib.dumps({"NSPrivacyTracking": False})
            paths = [
                root / "PrivacyInfo.xcprivacy",
                root / "Resources/Outer.bundle/Inner.bundle/PrivacyInfo.xcprivacy",
                root / "Frameworks/Example.framework/PrivacyInfo.xcprivacy",
                root / "PlugIns/Example.appex/PrivacyInfo.xcprivacy",
            ]
            for path in paths:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(payload)
            result = subprocess.run(
                [sys.executable, NORMALIZER, root, "--app-resources"],
                capture_output=True, text=True,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual([p.read_bytes() for p in paths], [clean, clean, payload, payload])

    @unittest.skipUnless(shutil.which("ruby") and shutil.which("bash"), "requires ruby and bash")
    def test_pod_hooks_normalize_only_store_copies_before_signing(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            frameworks = root / "frameworks.sh"
            resources = root / "resources.sh"
            frameworks.write_text(
                'install_framework() {\n  code_sign_if_enabled "${destination}/$(basename "$1")"\n}\n'
            )
            resources.write_text('echo "CocoaPods copied resources"\n')
            ruby = "require 'pathname'; 2.times { MSXIOSStorePrivacy.normalize_copied_pod_resources(*ARGV.map { |file| Pathname.new(file) }) }"
            result = subprocess.run(
                ["ruby", "-r", POD_HOOK, "-e", ruby, frameworks, resources],
                capture_output=True, text=True,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            for script in (frameworks, resources):
                body = script.read_text()
                self.assertEqual(body.count(str(NORMALIZER.name)), 1)
                self.assertIn('"${CONFIGURATION}" == "Release-Store"', body)
                subprocess.run(["bash", "-n", script], check=True)
            embed = frameworks.read_text()
            self.assertLess(embed.index(str(NORMALIZER.name)), embed.index("code_sign_if_enabled"))
            self.assertIn("--app-resources", resources.read_text())

            # Exercise the generated hook in both build configurations.
            ios = root / "ios"
            ios.mkdir()
            scripts = root / "scripts"
            scripts.mkdir()
            shutil.copyfile(NORMALIZER, scripts / NORMALIZER.name)
            app = root / "MSX.app"
            resource_manifest = app / "Nested/PrivacyInfo.xcprivacy"
            resource_manifest.parent.mkdir(parents=True)
            original = plistlib.dumps({"NSPrivacyTracking": False, "NSPrivacyAccessedAPITypes": []})
            resource_manifest.write_bytes(original)
            env = dict(os.environ, SRCROOT=str(ios), TARGET_BUILD_DIR=str(root),
                       UNLOCALIZED_RESOURCES_FOLDER_PATH=app.name)
            subprocess.run(["bash", resources], env=dict(env, CONFIGURATION="Release"),
                           check=True, capture_output=True)
            self.assertEqual(resource_manifest.read_bytes(), original)
            subprocess.run(["bash", resources], env=dict(env, CONFIGURATION="Release-Store"),
                           check=True, capture_output=True)
            self.assertEqual(plistlib.loads(resource_manifest.read_bytes()), {"NSPrivacyTracking": False})


if __name__ == "__main__":
    unittest.main()
