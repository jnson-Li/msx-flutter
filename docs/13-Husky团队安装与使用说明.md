# Husky 团队安装与使用说明

## 1. 目的

Husky 用于配置 Git Hooks，在提交代码前格式化新增 Dart 文件并执行质量检查，避免新代码未格式化或无法通过静态分析进入团队分支，同时避免改写老代码排版。

当前工程已提交 Husky 配置。本方案使用 Node.js/npm 安装或补齐 Husky，Git Hook 内部调用项目自己的 FVM Flutter SDK。

## 团队成员最简操作

首次拉取代码后，在工程根目录执行一次：

```bash
bash tools/setup_team_environment.sh
```

该脚本会先检查 Flutter 3.38.10 / Dart 3.10.9、JDK 17、Ruby 3.3.x、Bundler 2.6.x 和 CocoaPods 1.17.0，再检查 Husky。版本不符合标准时直接报错；Husky、Ruby/Bundler 或切换 Ruby 后缺少 CocoaPods 时，会提示确认后再执行安装。

如果只想单独执行 Husky 初始化，也可以执行：

```bash
npm install
```

`npm install` 会自动触发 `package.json` 中的 `prepare` 脚本，并完成：

- 安装 Husky
- 生成 `.husky/pre-commit`
- 启用仓库提交模板和 `.husky/commit-msg` 格式检查
- 检查 FVM Flutter
- 执行 `fvm flutter pub get`
- 在 macOS 上检查并初始化 iOS、Android 环境
- 写入本地一次性初始化标记

因此，团队成员不需要手工执行 `npx husky init`。如果只需要初始化某一个平台，可以执行：

```bash
MSX_SETUP_PLATFORM=ios npm install
MSX_SETUP_PLATFORM=android npm install
```

之后正常使用 `git commit` 即可触发提交前检查。

提交信息会按《Git Commit Message 规范指南》检查。模板文件为 `.gitmessage`；如需单独重启模板和校验配置，可执行：

```bash
bash tools/setup_git_commit.sh
```

## 2. 检查前置环境

```bash
node --version
npm --version
git --version
fvm --version
fvm flutter --version
```

Node.js 建议使用团队统一的 LTS 版本。Flutter 命令必须通过 FVM 执行，不要在 Hook 中直接调用系统 Flutter。

## 3. 首次安装

当前工程已提供自动安装脚本：

```bash
bash tools/setup_husky.sh
```

脚本会自动完成：

- 检查并安装 Husky
- 生成 `.husky/pre-commit`
- 检查 FVM Flutter
- 初始化 Flutter 依赖
- macOS 检查并初始化 iOS
- 检查 Android JDK/Gradle/NDK
- 写入本地一次性初始化标记

默认在 macOS 执行 iOS 和 Android 检查；也可以指定平台：

```bash
MSX_SETUP_PLATFORM=ios bash tools/setup_husky.sh
MSX_SETUP_PLATFORM=android bash tools/setup_husky.sh
MSX_SETUP_PLATFORM=all bash tools/setup_husky.sh
```

初始化标记位于：

```text
.dart_tool/.msx_dev_env_initialized
```

该文件是本机状态，不提交到 Git。删除该文件后可以重新执行一次完整初始化。

在工程根目录执行：

```bash
npm install
```

安装完成后，工程中会出现：

```text
package.json
package-lock.json
.husky/
```

`package.json`、`package-lock.json` 和 `.husky/` 应提交到 Git；`node_modules/` 不应提交。

## 4. 配置 package.json

工程中的 `package.json` 已配置 `prepare` 脚本：

```json
{
  "scripts": {
    "prepare": "bash tools/setup_husky.sh --prepare"
  },
  "devDependencies": {
    "husky": "^9.1.7"
  }
}
```

`prepare` 的作用是在执行 `npm install` 后调用初始化脚本。团队成员首次拉取代码后执行 `npm install`，即可自动安装 Husky 并执行一次平台检查。

版本号以实际安装的 Husky 版本为准，不要手工覆盖已经生成的 lock 文件。

## 5. 配置 pre-commit

## 5.1 团队统一代码格式

项目统一使用 Flutter SDK 自带的 `dart format`，不要使用个人自定义格式化工具或不同的缩进规则。

- VS Code：工程关闭 Dart 保存/粘贴时自动格式化，避免修改老文件时产生无关 diff；新文件提交前由 Husky 使用项目 FVM 格式化。
- Android Studio：安装 Flutter/Dart 插件后，可使用 `fvm dart format` 或 IDE 的 Dart 格式化功能。
- Xcode：Xcode 不负责格式化 Dart 文件。
- Git 提交：Husky 只对相对当前 `HEAD` 的新增 Dart 文件执行 `fvm dart format`，已有 Dart 文件只执行 analyze，不会自动改写排版。

首次拉取代码后执行：

```bash
npm install
```

如需手动格式化：

```bash
fvm dart format lib test
```

`.editorconfig` 负责统一换行符、文件末尾换行、缩进等通用文本规则；新 Dart 文件的具体排版以项目锁定版本的 `dart format` 结果为准，已有文件不因提交检查被重排。

编辑：

```text
.husky/pre-commit
```

推荐内容：

```sh
#!/usr/bin/env sh

set -e

echo "[Husky] 检查已暂存的 Dart 文件"

files=$(git diff --cached --name-only --diff-filter=ACMR -- '*.dart' || true)

if [ -n "$files" ]; then
  while IFS= read -r file; do
    if ! git cat-file -e "HEAD:$file" 2>/dev/null; then
      fvm dart format "$file"
      git add -- "$file"
    fi
  done <<EOF
$files
EOF

  echo "[Husky] 仅分析本次暂存的 Dart 文件"
  analysis_log="$(mktemp)"
  analysis_status=0
  fvm dart analyze $files >"$analysis_log" 2>&1 || analysis_status=$?
  cat "$analysis_log"
  if grep -Eq '(^|[[:space:]])error[[:space:]]•' "$analysis_log"; then
    rm -f "$analysis_log"
    exit 1
  fi
  if [ "$analysis_status" -ne 0 ] && ! grep -Eq '(^|[[:space:]])(warning|info)[[:space:]]•' "$analysis_log"; then
    rm -f "$analysis_log"
    exit "$analysis_status"
  fi
  rm -f "$analysis_log"
fi

echo "[Husky] pre-commit 检查通过"
```

给 Hook 添加执行权限：

```bash
chmod +x .husky/pre-commit
```

该 Hook 会执行：

1. 只检查暂存区 `pubspec.lock` 的完整内容；其中出现 `https://pub.dev` 时阻止提交。其他文件不检查。镜像统一使用 `https://pub.flutter-io.cn`。
2. 找到本次提交中暂存的 Dart 文件。
3. 仅对相对当前 `HEAD` 的新增 Dart 文件使用 FVM 格式化。
4. 将新增文件的格式化结果重新加入暂存区。
5. 对本次暂存的 Dart 文件执行 `fvm dart analyze`，已有文件不会自动重排。

## 6. 是否在提交前执行测试

完整 Flutter 测试可能耗时较长，建议默认只执行格式化和静态分析：

```bash
    fvm dart format <新增的 Dart 文件>
fvm flutter analyze
```

可以在本地或 CI 执行完整测试：

```bash
fvm flutter test
```

如果团队决定在提交前执行测试，可以在 `.husky/pre-commit` 最后增加：

```bash
fvm flutter test
```

不建议在每次提交前默认执行 iOS/Android 完整构建，因为会显著降低提交效率；平台构建应放在 CI 或合并前检查中。

## 7. 新成员拉取代码后的操作

```bash
cd /你的路径/flutter_jc

fvm install 3.38.10
fvm use 3.38.10
bash tools/setup_husky.sh
```

检查 Hook 是否存在：

```bash
ls -l .husky/pre-commit
```

手动执行 Hook：

```bash
sh .husky/pre-commit
```

之后正常提交即可（`git commit -m` 同样会执行提交信息校验）：

```bash
git add lib/path/to/file.dart
git commit -m "feat: update feature"
```

提交标题描述需使用中文，例如 `feat: 新增统一交易账户子账户查询功能`。完整规则和模板说明见 [Git提交规范配置](14-Git提交规范配置.md)。

## 8. 提交时的执行效果

正常情况下会看到类似输出：

```text
[Husky] 检查已暂存的 Dart 文件
Formatted 3 files
[Husky] 执行 Flutter 静态分析
Analyzing flutter_jc...
No issues found!
[Husky] pre-commit 检查通过
```

如果格式化或分析失败，Git commit 会被阻止，需要修复问题后重新提交。

## 9. 常用命令

### 9.1 手动格式化全部 Dart 代码

```bash
fvm dart format lib test
```

### 9.2 静态分析

```bash
fvm flutter analyze
```

### 9.3 运行测试

```bash
fvm flutter test
```

### 9.4 查看 Git Hook 状态

```bash
git config core.hooksPath
ls -la .husky
```

## 10. 临时跳过 Hook

仅在明确知道风险时使用：

```bash
git commit --no-verify -m "临时提交说明"
```

不建议将 `--no-verify` 作为常规流程。绕过本地 Hook 后，必须在提交前自行执行：

```bash
fvm dart format lib test
fvm flutter analyze
```

## 11. 常见问题

### 11.1 `husky: command not found`

说明依赖未安装，执行：

```bash
npm install
```

### 11.2 Hook 没有执行权限

执行：

```bash
chmod +x .husky/pre-commit
```

### 11.3 Hook 中提示 `fvm: command not found`

Git Hook 的 PATH 可能与终端不同。先确认：

```bash
which fvm
fvm --version
```

如果从 GUI IDE 提交，建议把 FVM 路径加入 `~/.zshrc`，或在终端执行 Git 提交。

### 11.4 Flutter 生成文件导致检查失败

不要手工修改生成目录。先按项目要求生成代码：

```bash
fvm flutter pub get
fvm dart run tool/ensure_l10n_generated.dart --force
```

再重新提交。

## 12. 团队协作规范

- `.husky/` 必须纳入版本控制。
- `package.json` 和 `package-lock.json` 必须纳入版本控制。
- 不提交 `node_modules/`。
- Hook 内统一使用 `fvm dart` 和 `fvm flutter`。
- 不要在 Hook 中写死本机绝对路径。
- 修改 Hook 后必须在干净分支上测试一次提交流程。
- `--no-verify` 只能用于紧急情况，不能替代 CI 检查。
- CI 必须重新执行格式化检查、静态分析和测试，不能只依赖开发者本机 Hook。

## 13. 推荐的 CI 检查命令

```bash
fvm flutter pub get
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter analyze
fvm flutter test
```

本地 Husky 主要用于快速反馈，CI 才是团队合并前的最终质量门禁。
