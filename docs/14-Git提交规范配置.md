# Git 提交规范配置

项目遵循团队 Lark 文档《Git Commit Message 规范指南》。提交标题使用 Conventional Commits 结构，标题描述和正文使用中文；提交模板和本地校验由仓库脚本与 Husky Hook 提供。

## 首次配置

首次拉取代码后，在仓库根目录执行：

```bash
npm install
bash tools/setup_git_commit.sh
```

`npm install` 安装 Husky 并生成 Git Hook dispatcher。`setup_git_commit.sh` 为当前仓库设置提交模板和 Hook 路径，不修改用户全局 Git 配置。每位团队成员在自己的 clone 中执行一次。

项目的 `npm install` 准备流程、`bash tools/setup_team_environment.sh`，以及日常 Debug 启动入口（`rps run`、`sh tool/flutter_run.sh`、VS Code 的 MSX iOS/Android Debug 配置）都会检查此配置。配置已完整时脚本直接跳过；缺失时才尝试补配。若 Husky 依赖尚未安装，Debug 启动会显示提示并继续运行，之后安装依赖或单独执行脚本即可补齐配置。

## 提交格式

```text
<type>: <一句中文描述>
```

完整格式可按需要加上 scope、正文和 Footer：

```text
<type>(<scope>)!: <中文描述>

[按需填写正文或关联信息]
```

最简提交只需要一行 Header，例如 `fix: 修复首页图标显示异常`；Scope、正文和 Footer 都不是普通提交的必填项。

- `type`：`feat`、`fix`、`refactor`、`perf`、`docs`、`test`、`build`、`ci`、`chore`、`style`。
- `scope` 和 `!` 可省略。Scope 使用简短稳定的小写英文模块名，多词使用 kebab-case；跨模块时可省略，不用开发者姓名或 `misc` 等无意义名称。
- 描述使用简洁中文，说明具体变更，优先用“新增、修复、优化、调整、移除”等动作词，末尾不加句号。
- 标题建议不超过 72 个字符，校验器只提示，不阻止提交。
- 与研发任务关联时，必须在 Footer 填写真实任务名，例如 `Refs: 【新平台】统一交易账户 - 子任务`。校验器检查填写格式，无法判断变更是否关联任务。
- 标题带 `!` 表示不兼容变更，正文必须补充 `BREAKING CHANGE: <说明>`。
- 简单清晰的变更可以只写标题；复杂 Bug、核心逻辑、架构、性能、并发/事务及资金风控变更建议补充背景、修改内容和影响范围。

## 使用与检查

- 执行 `git commit` 不带 `-m` 时，Git 会使用仓库 `.gitmessage` 模板打开编辑器。正文提供可直接填写的“背景 / 修改内容 / 影响范围”结构；简单提交可以删掉未填写的正文。
- 默认标题为 `feat: 简述本次改动`，直接替换中文描述即可；修复问题改用 `fix`，日常维护改用 `chore`，scope 按需添加。
- 模板说明位于 scissors 分隔线之后，仓库配置 `commit.cleanup=scissors` 后，Git 会在提交时自动丢弃说明区，不需要手动删除行首的 `#`。
- `.husky/commit-msg` 会在提交时调用 `scripts/validate_commit_message.py`。不符合必需格式时，提交会被阻止。
- `git commit -m "..."` 也会经过同一检查。
- 如需重新启用配置，重新执行 `bash tools/setup_git_commit.sh`。
- SourceTree 已打开的提交框会保留内存草稿，可能把旧内容写回磁盘。需要刷新时，先关闭该仓库窗口，再执行 `bash tools/setup_git_commit.sh`，最后重新打开仓库；脚本每次都会覆盖磁盘草稿。

验证校验器：

```bash
python3 -m unittest test/scripts/test_validate_commit_message.py
```
