# Android CI 测试包打包配置

## 问题来源

原先 `internal` 从 release 复制签名配置，覆盖了测试 flavor 的 debug 签名。`ff43003d` 只修改了 flavor，未清除 buildType 覆盖，导致测试包读取正式 keystore。

`0852ef57` 修正签名配置后新增了逐变体身份检查，但实际 CI 的 `assembleJuTestInternal` 又执行到 `verifyJuProGpInternalPackageIdentity`，把正常测试构建误拦截。按本次要求，移除这些逐变体守卫，以及上传前额外的 APK 校验脚本和对应测试，直接使用正常的构建与上传流程。

## 当前配置

| 入口 | Gradle 变体 | App ID | 签名 |
| --- | --- | --- | --- |
| CI test | JuTestInternal | com.aiden | Android 默认 debug 证书 |
| CI pre | JuTestRelease | com.aiden | Android 默认 debug 证书 |
| Google Play 测试 flavor | JuTestGp | com.aiden | Android 默认 debug 证书 |
| 正式 flavor | JuPro / JuProGp | com.app.msx | release 证书 |

- CI test 显式传入 `netenv:test flavor:JuTest build_type:internal`。
- release/internal buildType 不指定证书，由 flavor 选择签名。
- 仅构建测试 flavor 时，不读取正式 `key.properties`，不配置正式 keystore 和密码。
- Fastlane 保留简单的参数检查：develop/test/pre 不允许选择 JuPro/JuProGp。
- 测试 Firebase、AGConnect 配置使用测试包身份；正式 Firebase 配置匹配正式包身份。
- 不再注册 `verify*PackageIdentity` 任务，也不在 FIR 上传前运行额外校验脚本。

## CI 流程

准备 Flutter 和 Ruby 依赖 → Fastlane 传入测试环境参数 → Gradle 生成 JuTestInternal arm64 APK → 上传 FIR → 发送通知。

失败时完整日志保存在 `ci-failure-logs/fastlane.log`。定位原因应查看最先出现的 `FAILURE` / `What went wrong`；Fastlane 的更新提示和外层 exit status 不是具体失败原因。
