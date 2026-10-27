import importlib.util
import unittest
from pathlib import Path


SCRIPT_PATH = (
    Path(__file__).resolve().parents[2]
    / "scripts"
    / "validate_commit_message.py"
)
SPEC = importlib.util.spec_from_file_location("validate_commit_message", SCRIPT_PATH)
MODULE = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(MODULE)


class ValidateCommitMessageTest(unittest.TestCase):
    def test_accepts_header_only_without_scope(self):
        self.assertEqual(MODULE.validate("refactor: 统一多个服务的异常处理机制"), [])

    def test_accepts_scoped_commit_with_task_reference(self):
        message = "feat(account): 新增子账户查询功能\n\nRefs: 【统一交易账户 - 查询功能】\n"
        self.assertEqual(MODULE.validate(message), [])

    def test_rejects_unknown_type_and_non_chinese_description(self):
        errors = MODULE.validate("update(account): add endpoint")
        self.assertTrue(any("type 必须" in error for error in errors))
        self.assertIn("标题描述必须使用中文", errors)

    def test_rejects_period_at_end_of_description(self):
        errors = MODULE.validate("fix(account): 修复余额计算错误。")
        self.assertIn("标题描述末尾不能添加句号", errors)

    def test_requires_breaking_change_footer_when_header_has_bang(self):
        errors = MODULE.validate("feat(api)!: 移除旧版接口")
        self.assertIn("标题包含 ! 时，正文还需提供 BREAKING CHANGE: <说明>", errors)

    def test_rejects_malformed_refs_footer(self):
        errors = MODULE.validate("feat(account): 新增查询\n\nRefs: task-123")
        self.assertIn(
            "任务关联格式应为 Refs: 【真实任务名称】；多个任务用中文逗号分隔",
            errors,
        )


if __name__ == "__main__":
    unittest.main()
