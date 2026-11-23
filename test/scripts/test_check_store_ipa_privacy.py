import plistlib
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import zipfile


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/check_store_ipa_privacy.py"
MANIFEST = plistlib.dumps({"NSPrivacyTracking": False})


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
        result = self.run_check({name: MANIFEST for name in ("MMKV", "MMKVCore", "mmkv_ios")})
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_reports_missing_and_invalid_manifests(self):
        invalid_xml = b"<?xml version='1.0'?><plist><dict></plist>"
        result = self.run_check({"MMKV": MANIFEST, "MMKVCore": invalid_xml})
        self.assertEqual(result.returncode, 1)
        self.assertIn("Invalid privacy plist: Payload/MSX.app/Frameworks/MMKVCore.framework", result.stderr)
        self.assertIn("mmkv_ios.framework/PrivacyInfo.xcprivacy", result.stderr)


if __name__ == "__main__":
    unittest.main()
