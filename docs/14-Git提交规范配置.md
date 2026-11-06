# Git 提交规范配置

项目遵循团队 Lark 文档《Git Commit Message 规范指南》（v1.0，基于 Conventional Commits 1.0.0）：

> 完整规范：<https://hsgdbub3nusy.sg.larksuite.com/wiki/AgMhwNjkqif90UkrU1hlZVLfgjb>

提交标题使用 Conventional Commits 结构，标题描述和正文使用中文；提交模板和本地校验由仓库脚本与 Husky Hook 提供。本文档提取日常提交最常用的规则，写不清时查阅原文。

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
[MSX-<数字任务ID>] <type>(<scope>)!: <中文描述>

[按需填写正文 Body]
[按需填写 Footer，如 Refs]
```

各字段说明：

| 字段 | 是否必填 | 说明 |
|------|---------|------|
| Meegle ID | 必填 | 使用对应 Meegle 任务的数字 ID，例如 `[MSX-15892617]`；不同任务使用各自的 ID |
| `type` | 必填 | 变更类型，见下表 |
| `scope` | 可选 | 影响的模块，如 `(futures)`、`(router)` |
| `!` | 可选 | 仅不兼容变更使用，见后文 |
| `description` | 必填 | 中文描述本次变更 |
| Body / Footer | 可选 | 复杂变更写正文，任务关联写 `Refs` |

最简提交只需要一行 Header，例如 `[MSX-15892617] fix: 修复首页图标显示异常`。

## Type 一览

| Type | 什么时候用 | 示例 |
|------|-----------|------|
| `feat` | 新增功能（业务能力、接口、页面） | `feat(welfare-center): 新增福利中心任务列表页` |
| `fix` | 修复缺陷（错误行为、异常、业务逻辑问题） | `fix(futures): 修复收益率弹层盈亏展示错误` |
| `refactor` | 重构，不改变外部行为；若同时修了 bug，按主要目的选 `fix` 或拆分提交 | `refactor(futures): 提取可用余额计算公共逻辑` |
| `perf` | 性能优化 | `perf(market): 减少行情列表重复刷新` |
| `docs` | 文档修改 | `docs(router): 更新深链路由清单` |
| `test` | 测试变更 | `test(futures): 增加张数换算边界用例` |
| `build` | 构建和依赖 | `build(gradle): 接入独立品牌签名配置` |
| `ci` | 持续集成 | `ci(gitlab): 调整 MR 检查流水线阶段` |
| `chore` | 日常维护（dev 分支合并提交均用此类型） | `chore(repo): 合并远端 dev 分支的路由与搜索改动` |
| `style` | 代码格式；不得用于用户可见的 UI 样式变更，那类用 `feat`/`fix` | `style(spot): 统一交易页代码格式` |

## Scope 命名

Scope 表示本次提交主要影响的模块：

- 小写英文，多词用 kebab-case，与实际代码模块一致，如 `futures`、`spot`、`router`、`welfare-center`、`personal-center`、`repo`。
- 优先用实际模块名（`fix(futures): ...`），不用宽泛名（`fix(system): ...`）。
- 不用开发者姓名，不用 `misc` 等无意义名称，不用逗号拼接多个 Scope。
- 跨多个模块时优先写主要业务模块；确实无法归属单一模块可省略，如 `refactor: 统一多个服务的异常处理机制`。

## Description 写法

- 简洁准确的中文，动词开头：**新增、修复、优化、调整、移除、支持、接入、统一**。
- 描述具体变更，说清楚「改了什么」，而不是「干了活」。
- 末尾不加句号，标题建议不超过 72 个字符（校验器只提示，不阻止）。

对照示例：

| ✅ 推荐 | ❌ 不推荐 |
|--------|----------|
| `fix(futures): 修复资产返回RWA合约时余额未刷新` | `fix: 修复问题` |
| `feat(router)!: 统一深链 Scheme 为 msxpro` | `update` / `WIP` / `final version` |
| `chore(repo): 合并远端 dev 分支的搜索优化改动` | `修改代码` / `临时提交` / `代码调整` |

禁止使用的描述：`fix bug`、`update`、`changes`、`WIP`、`test`、`final version`、`修改代码`、`修复问题`、`临时提交`、`代码调整` 等——这些无法说明实际变更内容。

## 什么时候写 Body

简单清晰的变更只写标题即可。以下情况建议补充正文：

- 修复复杂 Bug、修改核心业务逻辑或架构
- 性能优化、并发/事务逻辑调整
- 资金、余额、保证金、风控等高风险逻辑
- 不兼容变更、需要解释技术方案或设计取舍

Body 回答三个问题：**为什么改**（背景）→ **改了什么**（要点列表）→ **有什么影响**（影响范围）。示例：

```text
MeegleIDfix(futures): 修复资产返回RWA合约时余额未刷新

问题原因：
资产页返回 RWA 合约时未触发余额重新拉取。

修改内容：
- 监听合约类型变化并刷新余额
- 补充回归测试

影响范围：
资产页余额展示。
```

注意：没有实际基准测试数据，不要声称性能提升了具体百分比。

## 任务关联 Refs

与研发任务关联的提交，在 Footer 写真实任务名称：

```text
Refs: 【真实研发任务名称】
```

- 一个提交涉及多个任务时可写多行 `Refs`。
- 没有关联任务可省略，但**不允许编造**任务名称、工单编号或 Issue ID。
- `Refs` 必须位于 Footer，不能拼接在标题末尾。
- 校验器检查填写格式，无法判断变更是否真正关联任务。

## 不兼容变更（Breaking Change）

触发条件：删除已有 API、不向后兼容地修改接口请求/响应格式或数据结构、删除配置参数且无兼容方式、修改消息协议导致旧客户端无法使用等。

格式要求：标题加 `!`，Footer 写 `BREAKING CHANGE:` 说明影响与迁移要求，两者缺一不可。完整示例：

```text
MeegleIDchore(repo)!: 合并远端 dev 分支的路由、搜索与构建配置改动

背景：
将 dev 分支的深链路由、行情搜索及构建配置改动同步至当前功能分支。

主要改动：
- 深链 Scheme 统一为 msxpro，推送链接与 App 内部链接共用同一套路由
- 统一各市场抽屉搜索的交易对展示与过滤规则
- 新增 Android 签名配置、CI 测试环境准备脚本并调整流水线

影响范围：
路由深链、行情搜索及 CI 构建。

BREAKING CHANGE: 旧 Scheme（msxexapp/msxappinternal/msxfintech）链接不再被接受，外部依赖旧链接的入口需同步更新。
```

## 提交前本地验证

功能相关提交（`feat`、`fix`、`refactor` 等）在提交之前必须先在本地跑一遍检查和测试，确认通过再提交：

```bash
fvm flutter analyze
fvm flutter test
```

- `analyze` 有新增 `error`/`warning` 时先修复再提交。
- `test` 全量跑或至少覆盖本次改动相关的测试文件；测试失败时定位修复，不允许删除、跳过或弱化测试来获得通过。
- 提交说明中的验证结果只记录实际执行的命令和结果。
- 纯文案、注释、格式化等不改变行为的修改，可按 `AGENTS.md` 的例外说明酌情省略，但需能说明判断依据。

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
