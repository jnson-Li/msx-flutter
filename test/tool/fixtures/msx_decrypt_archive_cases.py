"""Synthetic archive regression cases; never read user logs or configured keys."""
import importlib.util
import io
import os
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile

from cryptography.hazmat.primitives.ciphers.aead import AESGCM


SCRIPT = Path(__file__).resolve().parents[3] / "scripts/log/decrypt_user_behavior_logs.py"
spec = importlib.util.spec_from_file_location("diagnostic_decrypt", SCRIPT)
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


class ArchiveCases(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(dir=os.environ["MSX_TEST_SCRATCH"])
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.output = self.root / "output"
        self.key = bytes.fromhex("12" * 32)

    def archive(self, entries):
        stream = io.BytesIO()
        with zipfile.ZipFile(stream, "w") as archive:
            for name, data in entries:
                archive.writestr(name, data)
        return stream.getvalue()

    def cli(self, payload, *, legacy=False, wrong=False, tamper=False):
        # 合成密钥和固定测试 IV 仅供回归；实际加密实现仍由生产 AESGCM 解密。
        passphrase = "synthetic-passphrase"
        key = ((passphrase.encode() * 3)[:32] if legacy else self.key)
        iv = bytes(range(12))
        encrypted = iv + AESGCM(key).encrypt(iv, payload, None)
        if tamper:
            encrypted = encrypted[:-1] + bytes([encrypted[-1] ^ 1])
        source = self.root / "fixture.zip.enc"
        source.write_bytes(encrypted)
        env = {
            "USER_BEHAVIOR_LOG_AES_KEY": ("34" * 32 if wrong else self.key.hex()),
            "USER_BEHAVIOR_LOG_PASSPHRASE": passphrase,
        }
        return subprocess.run(
            [sys.executable, "-I", str(SCRIPT), str(source), "--output",
             str(self.output), "--key-format", "legacy" if legacy else "hex"],
            env=env, capture_output=True, text=True, timeout=10,
        )

    def test_hex_round_trip(self):
        result = self.cli(self.archive([("nested/a.json", b'{"event":"fixture"}'),
                                        ("ignored.txt", b"excluded")]))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.output / "nested/a.json").read_bytes(),
                         b'{"event":"fixture"}')
        self.assertFalse((self.output / "ignored.txt").exists())
        self.assertEqual(self.output.stat().st_mode & 0o777, 0o700)

    def test_legacy_round_trip(self):
        result = self.cli(self.archive([("a.json", b"{}")]), legacy=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.output / "a.json").read_bytes(), b"{}")

    def test_wrong_key(self):
        result = self.cli(self.archive([("a.json", b"{}")]), wrong=True)
        self.assertEqual(result.returncode, 1)
        self.assertIn("解密失败", result.stderr)
        self.assertNotIn(self.key.hex(), result.stderr)
        self.assertFalse(self.output.exists())

    def test_tampered_archive(self):
        result = self.cli(self.archive([("a.json", b"{}")]), tamper=True)
        self.assertEqual(result.returncode, 1)
        self.assertFalse(self.output.exists())

    def test_unsafe_paths(self):
        for name in ["../outside.json", "/absolute.json", "C:/drive.json",
                     "nested\\windows.json"]:
            with self.subTest(name=name):
                result = self.cli(self.archive([(name, b"{}")]))
                self.assertEqual(result.returncode, 1)
                self.assertFalse(self.output.exists())
                self.assertFalse((self.root / "outside.json").exists())

    def test_symlink(self):
        link = zipfile.ZipInfo("link.json")
        link.create_system = 3
        link.external_attr = (stat.S_IFLNK | 0o777) << 16
        result = self.cli(self.archive([(link, b"../outside")]))
        self.assertEqual(result.returncode, 1)
        self.assertFalse(self.output.exists())

    def test_duplicate_paths(self):
        # a/./b.json 与 a/b.json 指向同一路径，也必须拒绝。
        result = self.cli(self.archive([("a/b.json", b"{}"),
                                        ("a/./b.json", b"[]")]))
        self.assertEqual(result.returncode, 1)
        self.assertFalse(self.output.exists())

    def test_non_json_only(self):
        result = self.cli(self.archive([("a.txt", b"not a log")]))
        self.assertEqual(result.returncode, 1)
        self.assertFalse(self.output.exists())

    def test_member_limit(self):
        with patch.object(tool, "MAX_MEMBERS", 1):
            with self.assertRaisesRegex(ValueError, "条目数量超限"):
                tool.extract_json(self.archive([("a.json", b"{}"),
                                                ("b.json", b"{}")]), self.output)
        self.assertFalse(self.output.exists())

    def test_json_size_limit(self):
        with patch.object(tool, "MAX_JSON_BYTES", 1):
            with self.assertRaisesRegex(ValueError, "解压大小超限"):
                tool.extract_json(self.archive([("a.json", b"{}")]), self.output)
        self.assertFalse(self.output.exists())

    def test_encrypted_size_limit(self):
        source = self.root / "oversized.enc"
        source.write_bytes(b"x" * 33)
        with patch.object(tool, "MAX_ARCHIVE_BYTES", 32), \
                patch.dict(os.environ, {"USER_BEHAVIOR_LOG_AES_KEY": self.key.hex()}), \
                patch.object(sys, "argv", [str(SCRIPT), str(source), "-o",
                                           str(self.output), "--key-format", "hex"]):
            self.assertEqual(tool.main(), 1)
        self.assertFalse(self.output.exists())

    def test_partial_extraction_cleanup(self):
        # 首个文件已经写出后制造目录/文件冲突，验证整个新输出目录回滚。
        payload = self.archive([("a.json", b"{}"), ("a.json/b.json", b"[]")])
        with self.assertRaises(OSError):
            tool.extract_json(payload, self.output)
        self.assertFalse(self.output.exists())

    def test_existing_output_preserved(self):
        self.output.mkdir()
        marker = self.output / "keep"
        marker.write_text("untouched")
        result = self.cli(self.archive([("a.json", b"{}")]))
        self.assertEqual(result.returncode, 1)
        self.assertEqual(marker.read_text(), "untouched")

    def test_invalid_hex_configuration(self):
        for key in ["", "a" * 63, "a" * 65, "z" * 64]:
            with self.subTest(length=len(key)), \
                    patch.dict(os.environ, {"USER_BEHAVIOR_LOG_AES_KEY": key}):
                with self.assertRaises(ValueError):
                    tool.read_key("hex")


if __name__ == "__main__":
    unittest.main()
