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
        self.assertEqual(MODULE.validate("[MSX-12345678]refactor: 统一多个服务的异常处理机制"), [])

    def test_accepts_scoped_commit_with_task_reference(self):
        message = "[MSX-12345678]feat(account): 新增子账户查询功能\n\nRefs: 【统一交易账户 - 查询功能】\n"
        self.assertEqual(MODULE.validate(message), [])

    def test_accepts_body_with_standalone_change_heading(self):
        message = (
            "[MSX-12345678]fix(account): 修复余额展示\n\n"
            "问题原因：\n余额刷新后展示过期数据。\n\n"
            "修改内容：\n- 刷新后更新余额。\n\nRefs: 【余额展示】\n"
        )
        self.assertEqual(MODULE.validate(message), [])

    def test_rejects_body_without_standalone_change_heading(self):
        for body in (
            "刷新后更新余额。",
            "修改内容：刷新后更新余额。",
            "修改内容:\n刷新后更新余额。",
            "# 修改内容：\n刷新后更新余额。",
        ):
            with self.subTest(body=body):
                message = (
                    "[MSX-12345678]fix(account): 修复余额展示\n\n"
                    f"{body}\n\nRefs: 【余额展示】\n"
                )
                self.assertIn(
                    "正文必须包含独占一行的「修改内容：」小标题",
                    MODULE.validate(message),
                )

    def test_accepts_only_footers_without_change_heading(self):
        message = (
            "[MSX-12345678]feat(api)!: 移除旧版接口\n\n"
            "# Git 提交模板注释\n"
            "Refs: 【接口迁移】\nBREAKING CHANGE: 调用方需迁移至新版接口。\n"
        )
        self.assertEqual(MODULE.validate(message), [])

    def test_accepts_different_numeric_meegle_ids(self):
        for task_id in ("12345678", "000000"):
            with self.subTest(task_id=task_id):
                self.assertEqual(
                    MODULE.validate(f"[MSX-{task_id}]fix(account): 修复余额展示"),
                    [],
                )

    def test_rejects_missing_or_non_numeric_meegle_id(self):
        for header in (
            "feat(account): 新增查询",
            "[MSX-abc123]feat(account): 新增查询",
        ):
            with self.subTest(header=header):
                errors = MODULE.validate(header)
                self.assertTrue(any("数字MeegleID" in error for error in errors))

    def test_rejects_unknown_type_and_non_chinese_description(self):
        errors = MODULE.validate("[MSX-12345678]update(account): add endpoint")
        self.assertTrue(any("type 必须" in error for error in errors))
        self.assertIn("标题描述必须使用中文", errors)

    def test_rejects_period_at_end_of_description(self):
        errors = MODULE.validate("[MSX-12345678]fix(account): 修复余额计算错误。")
        self.assertIn("标题描述末尾不能添加句号", errors)

    def test_requires_breaking_change_footer_when_header_has_bang(self):
        errors = MODULE.validate("[MSX-12345678]feat(api)!: 移除旧版接口")
        self.assertIn("标题包含 ! 时，正文还需提供 BREAKING CHANGE: <说明>", errors)

    def test_rejects_malformed_refs_footer(self):
        errors = MODULE.validate("[MSX-12345678]feat(account): 新增查询\n\nRefs: task-123")
        self.assertIn(
            "任务关联格式应为 Refs: 【真实任务名称】；多个任务用中文逗号分隔",
            errors,
        )


if __name__ == "__main__":
    unittest.main()
