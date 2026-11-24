import plistlib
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
    def run_check(self, manifests):
        with tempfile.TemporaryDirectory() as directory:
            ipa = Path(directory) / "App Store.ipa"
            with zipfile.ZipFile(ipa, "w") as archive:
                archive.writestr("Payload/MSX.app/Info.plist", plistlib.dumps({}))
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
