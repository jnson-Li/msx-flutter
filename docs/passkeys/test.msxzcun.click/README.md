# 通行密钥域名关联文件

将 `.well-known/` 中两个文件部署到 `https://test.test9529.xyz/.well-known/`，保持原文件名（Apple 文件无扩展名）。使用 HTTPS，返回 HTTP 200 和 `Content-Type: application/json`，避免重定向和登录鉴权。当前仅生成本地文件，未部署或验证线上内容。

## 配置来源

- Android 正式包与 GP flavors：`android/config.gradle` 的 `com.msx.exapp`。`demo.msxzcun.click`、`pre.msxzcun.click` 和 `test.msxzcun.click` 三份 `assetlinks.json` 已同步此包名。
- Android MSXTest：`com.aiden`。本文件授权这两个包访问该测试域名。
- 签名：关联文件暂时保留历史 `android/keystore/msx.jks` 证书的指纹。本次仅对齐正式包名，测试包、关联权限及证书集合保持不变。当前本机正式 APK 已通过 `android/key.properties` 接入 Expo JKS，测试 flavor 使用 debug 签名；关联文件中的历史指纹不能当作这些当前证书已验证匹配。
- iOS Bundle ID：`com.dac.msx`；按用户指定 App ID 前缀生成 `E73VKWY7KP.com.dac.msx`。
- 当前 Xcode 工程的 DEVELOPMENT_TEAM 是 `36QCPL8SQX`，与指定值不同。需要实际签名的 application-identifier 匹配文件中的 App ID；本次没有修改签名工程。

## Android 指纹复查

验证本机正式 APK 使用的 Expo 证书时，在项目根目录执行以下命令，按提示输入 keystore 密码（不要把密码写进命令或分享日志）：

```sh
keytool -list -v -keystore android/signing/expo-production.jks
```

查看输出的 SHA256。它是签名证书指纹，不是 APK 文件哈希，也不是 keystore 文件哈希。

如果通过 Google Play App Signing 分发，请核对 Play Console 中的 App signing key certificate SHA-256；它可能与本地 upload key 不同。按实际安装包的签名补充对应包的指纹，不要将上传证书误当应用签名证书。

## 尚需完成

- 按实际分发渠道核对 Android 签名指纹，再部署对应域名的关联文件；此次仅修改仓库文件，未部署或验证线上内容。
- 后端 RP ID、origins 与实际使用域名保持匹配；域名关联不等于开启后端 Passkey。
- iOS 添加 Associated Domains 的 `webcredentials:test.test9529.xyz`（假设该域名即后端 RP ID），同步签名权限和 provisioning profile。
- 补齐 Android 通行密钥验证及取消/失败回调，统一 Flutter 功能开关。
- 部署后用真实签名安装包测试创建、登录、取消、删除和过期；保留备用登录方式。

参考：https://developer.android.com/identity/credential-manager/prerequisites
