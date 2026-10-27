import importlib.util
import tempfile
import unittest
from pathlib import Path


SCRIPT_PATH = Path(__file__).resolve().parents[2] / "scripts" / "refresh_sourcetree_commit_template.py"
SPEC = importlib.util.spec_from_file_location("refresh_sourcetree_commit_template", SCRIPT_PATH)
MODULE = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(MODULE)


class RefreshSourceTreeCommitTemplateTest(unittest.TestCase):
    # Every invocation overwrites SourceTree's draft, including stale or user-edited values.
    def test_always_overwrites_existing_draft(self):
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            config = root / "sourcetreeconfig"
            template = root / "gitmessage"
            template.write_text("<type>: <中文描述>\n# MSX_GIT_COMMIT_TEMPLATE\n", encoding="utf-8")
            config.write_text("draftCommit=fix: 用户正在编辑的草稿\n", encoding="utf-8")

            self.assertTrue(MODULE.refresh(config, template))
            self.assertIn(
                "draftCommit=<type>: <中文描述>{{newline}}# MSX_GIT_COMMIT_TEMPLATE",
                config.read_text(encoding="utf-8"),
            )
            self.assertTrue(MODULE.refresh(config, template))

    def test_preserves_other_settings_and_replaces_legacy_draft(self):
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            config = root / "sourcetreeconfig"
            template = root / "gitmessage"
            template.write_text("# Header\n# Example\n", encoding="utf-8")
            config.write_text(
                "autorefresh=1\n"
                "draftCommit=style:(开发规范):增加git commit模板{{newline}}"
                "# scope 可省略；使用小写英文模块名\n",
                encoding="utf-8",
            )

            self.assertTrue(MODULE.refresh(config, template))
            self.assertIn("draftCommit=# Header{{newline}}# Example", config.read_text(encoding="utf-8"))
            self.assertIn("autorefresh=1", config.read_text(encoding="utf-8"))

    def test_adds_draft_when_config_has_no_template_key(self):
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            config = root / "sourcetreeconfig"
            template = root / "gitmessage"
            original = "autorefresh=1\n"
            config.write_text(original, encoding="utf-8")
            template.write_text("# Header\n", encoding="utf-8")

            self.assertTrue(MODULE.refresh(config, template))
            self.assertEqual(
                "autorefresh=1\ndraftCommit=# Header\n",
                config.read_text(encoding="utf-8"),
            )

    def test_creates_config_and_draft_when_config_is_missing(self):
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            config = root / "sourcetreeconfig"
            template = root / "gitmessage"
            template.write_text("# Header\n", encoding="utf-8")

            self.assertTrue(MODULE.refresh(config, template))
            self.assertEqual("draftCommit=# Header\n", config.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
