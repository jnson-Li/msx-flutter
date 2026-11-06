# Android CI 测试包打包配置

> 渠道命名说明：旧测试渠道名及涉及的历史命令已统一为当前 `MSXTest` / `MSXTestPlay`；同一命令中的正式渠道名使用 `MSXPro` / `MSXProPlay`。历史验证结论仍对应当时执行，本次仅更新文档，未重新执行更名后的构建命令。

## 问题来源

原先 `internal` 从 release 复制签名配置，覆盖了测试 flavor 的 debug 签名。`ff43003d` 只修改了 flavor，未清除 buildType 覆盖，导致测试包读取正式 keystore。

`0852ef57` 修正签名配置后新增了逐变体身份检查，但实际 CI 的 `assembleMSXTestInternal` 又执行到 `verifyMSXProPlayInternalPackageIdentity`，把正常测试构建误拦截。按本次要求，移除这些逐变体守卫，以及上传前额外的 APK 校验脚本和对应测试，直接使用正常的构建与上传流程。

## 当前配置

| 入口 | Gradle 变体 | App ID | 签名 |
| --- | --- | --- | --- |
| CI test | MSXTestInternal | com.aiden | Android 默认 debug 证书 |
| CI pre | MSXTestRelease | com.aiden | Android 默认 debug 证书 |
| Google Play 测试 flavor | MSXTestPlay | com.aiden | Android 默认 debug 证书 |
| 正式 flavor | MSXPro / MSXProPlay | com.msx.exapp | release 证书 |

- CI test 显式传入 `netenv:test flavor:MSXTest build_type:internal`。
- release/internal buildType 不指定证书，由 flavor 选择签名。
- Android 插件在配置阶段固定签名参数，因此非无签名模式会提前解析 `key.properties`；缺失或损坏只在正式签名校验任务中失败。测试 flavor 始终使用 debug 证书，不执行正式签名校验；无签名 AAB 模式不读取本地凭据。
- Fastlane 保留简单的参数检查：develop/test/pre 不允许选择 MSXPro/MSXProPlay。
- 测试 Firebase 配置使用测试包身份，正式 Firebase 配置匹配正式包身份；五份 `google-services.json` 继续由仓库提供并由 Google Services 插件读取，不要求本机目录或 CI File 变量。华为推送已停用，不再要求 AGConnect 配置，详见[Android构建与故障排查](03-Android构建与故障排查.md)。
- 不再注册 `verify*PackageIdentity` 任务，也不在 FIR 上传前运行额外校验脚本。

## CI 流程

准备 Flutter 和 Ruby 依赖 → Fastlane 传入测试环境参数 → Gradle 生成 MSXTestInternal arm64 APK → 上传 FIR → 发送通知。

失败时完整日志保存在 `ci-failure-logs/fastlane.log`。定位原因应查看最先出现的 `FAILURE` / `What went wrong`；Fastlane 的更新提示和外层 exit status 不是具体失败原因。
