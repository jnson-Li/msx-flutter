# GitLab 提交模板与合并请求描述门禁实践

提交时用 Git 模板提示开发者写清改动。新建合并请求（MR）时用 GitLab 模板提示填写变更和验证。CI 再检查描述是否为空，并由 GitLab 的合并检查阻止失败流水线对应的 MR 合并。这三项可分别接入。

## 1. Git 提交模板与格式检查

在仓库根目录保存 `.gitmessage`。以下示例中的任务编号和类型应替换成实际值，简单改动可删掉未填写的正文。

```text
[MSX-123456]fix(router): 修复旧入口跳转

背景：

修改内容：

影响范围：
```

每位开发者在仓库根目录配置一次。随后执行不带 `-m` 或 `-F` 的 `git commit`，编辑器会载入模板。采用其他任务编号规范的团队可以直接改模板中的格式。

```bash
git config --local commit.template "$(git rev-parse --show-toplevel)/.gitmessage"
git config --local --get commit.template
```

本仓库使用 Husky 的 `.husky/commit-msg` 调用 `scripts/validate_commit_message.py`，检查最终提交信息。模板负责预填，钩子负责校验。复用本仓库实现时，先安装项目的 npm 依赖，再执行 `bash tools/setup_git_commit.sh`。该脚本会配置本地模板和钩子。其他团队可根据自己的编号与标题格式调整校验脚本。 [Git 配置](https://git-scm.com/docs/git-config#Documentation/git-config.txt-committemplate) · [Git commit-msg 钩子](https://git-scm.com/docs/githooks#_commit_msg)

## 2. GitLab 合并请求描述模板

将 `.gitlab/merge_request_templates/Default.md` 合入项目默认分支。本仓库的默认分支是 `main_qa`。新建 MR 时，GitLab 可用该文件预填描述。若实际预填内容与文件不同，检查项目设置、群组或实例是否提供了更高优先级的模板。已有 MR 可在编辑页手动选择模板。 [GitLab 描述模板](https://docs.gitlab.com/user/project/description_templates/) · [GitLab MR 模板优先级](https://docs.gitlab.com/user/project/merge_requests/#use-merge-request-templates)

本仓库的模板内容如下。

```markdown
## 变更行为与范围

<!-- 说明最终 diff 改变了哪些用户或调用方可观察的行为。 -->

## 测试与验证

- 对应测试文件及关键场景：
- 实际执行的命令和结果：
- 不需要新增测试的依据（适用时）：
- 未覆盖场景、阻碍、替代验证和剩余风险（适用时）：

<!-- 按 AGENTS.md 核对行为与断言。CI 通过或覆盖率达标不能替代对应业务测试；未运行的检查不得填写通过。 -->
```

## 3. 描述非空校验与合并门禁

将下面的任务加入 `.gitlab-ci.yml`，并确认现有 `workflow: rules` 允许 `merge_request_event` 创建流水线。示例使用本仓库的 `check` 阶段和 `android` Runner 标签。接入时替换成目标项目已有的阶段和可用标签。

```yaml
check-mr-description:
  stage: check
  tags:
    - android
  cache: []
  variables:
    GIT_STRATEGY: none
  rules:
    - if: '$CI_PIPELINE_SOURCE == "merge_request_event"'
  allow_failure: false
  script:
    - |
      case "${CI_MERGE_REQUEST_DESCRIPTION:-}" in
        *[![:space:]]*) ;;
        *)
          echo 'Merge request description is required. Add a description, then select Run pipeline in the merge request Pipelines tab.' >&2
          exit 1
          ;;
      esac
```

在 GitLab 项目 **Settings → Merge requests → Merge checks** 启用 **Pipelines must succeed**。这样，描述为空或只含空白时，校验任务以非零退出码结束，失败的流水线会阻止合并。校验只输出修正指引。 [GitLab 合并检查](https://docs.gitlab.com/user/project/merge_requests/auto_merge/#require-a-successful-pipeline)

如果希望先拦住耗时任务，在仅用于 MR 的下游任务里声明 `needs: [check-mr-description]`，并保留原有依赖。本仓库的顺序是 `check-mr-description` → `flutter-analyze` → `flutter-test-mr`。描述校验失败时，分析和测试子流水线都不会启动。合并后推送、定时任务等入口应使用各自的依赖，避免引用只在 MR 流水线里存在的任务。 [GitLab CI 任务依赖](https://docs.gitlab.com/ci/yaml/needs/)

补写描述后，从该 MR 的 **Pipelines → Run pipeline** 创建一条新流水线，让校验读取更新后的描述。GitLab 16.7 起提供 `CI_MERGE_REQUEST_DESCRIPTION`，GitLab 16.8 起将该变量截断到前 2700 字符。该检查只判断变量里是否有非空白内容，因此直接保留模板原文也会通过。描述质量仍由评审者判断。 [GitLab 16.8 发布说明](https://docs.gitlab.com/releases/16/gitlab-16-8-released/) · [GitLab MR 流水线](https://docs.gitlab.com/ci/pipelines/merge_request_pipelines/)

## 4. 接入后的验收

1. 本地用 `git commit` 打开编辑器，确认模板预填。启用钩子后，用格式错误的提交信息验证钩子会拦截。
2. 模板合入默认分支后，在 GitLab 新建 MR，确认描述按预期预填。
3. 在测试 MR 中清空描述并启动流水线，确认校验失败、依赖任务没有启动，GitLab 显示合并受阻。
4. 填写描述并运行一条新的 MR 流水线，确认校验通过且下游任务按项目规则启动。
