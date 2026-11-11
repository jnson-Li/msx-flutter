"""Exercise the production reader with synthetic events only."""
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[3] / "scripts/log/generate_diagnostic_reader.py"
spec = importlib.util.spec_from_file_location("reader", SCRIPT)
reader = importlib.util.module_from_spec(spec)
spec.loader.exec_module(reader)


class ReaderCases(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(dir=os.environ["MSX_TEST_SCRATCH"])
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.source = self.root / "json"
        self.source.mkdir()
        self.output = self.root / "阅读器.html"

    def event(self, kind="api_request", **fields):
        return dict(event_type=kind, timestamp="2026-11-11T18:25:51.049272", **fields)

    def write(self, events):
        (self.source / "events.json").write_text(json.dumps(events), encoding="utf-8")

    def rows(self):
        return reader.collect_rows(self.source)

    def test_http_balance_and_missing_body(self):
        response = {"code": 200, "data": {"availableBalance": "0.123456789012345678"}}
        self.write([
            self.event(api_path="https://fixture.invalid/ex/future-u/user/rwa/balance/detail?coin=USDT", method="get", status_code=200, diagnostic_response=response),
            self.event(api_path="/legacy", method="get", status_code=200),
            self.event(api_path="/empty", diagnostic_response={}),
        ])
        rows = self.rows()
        self.assertEqual(rows[0][2:6], ["GET", "/ex/future-u/user/rwa/balance/detail", 200, response])
        self.assertIsNone(rows[1][5])
        self.assertEqual(rows[2][5], {})

    def test_ws_connection_and_business(self):
        self.write([
            self.event("WS信息", topic="balance", extra_data={"availableBalance": "0.000000000000000001", "walletBalance": "123.123456789012345678", "coin": "USDT", "uid": "synthetic-private", "token": "synthetic-private"}),
            self.event("WS信息", extra_data={"action": "connected", "is_connected": False, "queue_size": 0, "error_msg": "synthetic-private"}),
        ])
        business, connection = self.rows()
        self.assertEqual(business[3], "balance")
        self.assertEqual(business[5], {"availableBalance": "0.000000000000000001", "walletBalance": "123.123456789012345678", "coin": "USDT"})
        self.assertEqual(connection[5], {"action": "connected", "is_connected": False, "queue_size": 0})
        self.assertNotIn("synthetic-private", json.dumps(self.rows()))

    def test_ws_count_only_and_absent(self):
        self.write([
            self.event("WS信息", topic="balance", extra_data={"fieldCount": 8}),
            self.event("WS信息", extra_data={"uid": "synthetic-private"}),
            self.event("WS信息"),
        ])
        rows = self.rows()
        self.assertEqual(rows[0][5], {"fieldCount": 8})
        self.assertEqual(rows[0][6], "仅记录字段数量，未采集消息正文")
        self.assertIsNone(rows[1][5])
        self.assertIsNone(rows[2][5])

    def test_ws_suppressed_summary(self):
        summary = {"action": "diagnostic_suppressed", "source_action": "connection_changed",
                   "suppressed_count": 99, "max_queue_size": 99, "first_at": "2026-11-11T18:25:00.000",
                   "last_at": "2026-11-11T18:25:09.000"}
        self.write([self.event("WS信息", extra_data=summary)])
        self.assertEqual(self.rows()[0][5], summary)

    def test_invalid_values_and_precision(self):
        self.write([self.event("WS信息", extra_data={"positionSize": "NaN", "entryPrice": "1e3", "symbol": "synthetic@example.invalid", "queue_size": True, "walletBalance": "0.58"})])
        self.assertEqual(self.rows()[0][5], {"walletBalance": "0.58"})
        # JSON 十进制字面量也不经二进制浮点解析和重新格式化。
        text = json.dumps([self.event("WS信息", extra_data={"walletBalance": "DECIMAL"})])
        (self.source / "events.json").write_text(text.replace('"DECIMAL"', '123.123456789012345678'))
        self.assertEqual(self.rows()[0][5], {"walletBalance": "123.123456789012345678"})

    def test_html_escape_and_permissions(self):
        response = {"code": "</script><script>alert(1)</script>"}
        self.write([self.event(diagnostic_response=response)])
        self.assertEqual(reader.generate(self.source, self.output), 1)
        html = self.output.read_text()
        self.assertNotIn(response["code"], html)
        data = html.split('<script type="application/json" id="data">', 1)[1].split('</script>', 1)[0]
        self.assertEqual(json.loads(data)[0][5], response)
        self.assertEqual(self.output.stat().st_mode & 0o777, 0o600)
        self.assertIn("未记录响应正文", html)
        self.assertIn("查看 WS 记录", html)

    def test_existing_output_preserved(self):
        self.write([])
        self.output.write_text("untouched")
        with self.assertRaises(FileExistsError):
            reader.generate(self.source, self.output)
        self.assertEqual(self.output.read_text(), "untouched")

    def test_sort_filter_and_target_redaction(self):
        older = self.event("page_view", page_name="合约主页面显示")
        older["timestamp"] = "2026-11-10T00:00:00"
        self.write([older, self.event(api_path="/users/123456789?token=synthetic-private"), {}, None, self.event("unsupported")])
        rows = self.rows()
        self.assertEqual(len(rows), 2)
        self.assertEqual(rows[0][3], "/users/[ID]")
        self.assertEqual(rows[1][3], "合约主页面显示")
        self.assertNotIn("synthetic-private", json.dumps(rows))

    def test_cli_and_invalid_input(self):
        self.write([self.event("WS信息", extra_data={"fieldCount": 3})])
        command = [sys.executable, "-I", str(SCRIPT), str(self.source), str(self.output)]
        result = subprocess.run(command, capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("已生成 1 条事件", result.stdout)
        result = subprocess.run(command, capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 1)
        self.output.unlink()
        (self.source / "events.json").write_text('{"synthetic-private":')
        result = subprocess.run(command, capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("synthetic-private", result.stderr)
        self.assertFalse(self.output.exists())


if __name__ == "__main__":
    unittest.main()
