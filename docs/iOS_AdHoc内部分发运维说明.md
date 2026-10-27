# iOS Ad Hoc 内部分发运维说明

## 1. 适用范围

本文适用于将 Flutter 项目生成的 iOS Ad Hoc IPA 上传到公司自有域名服务器，并通过网页或二维码提供给公司内部人员安装。

当前应用信息：

| 项目 | 值 |
| --- | --- |
| 应用名称 | `MSX_NEW` |
| Bundle ID | `com.dac.msx` |
| 当前版本 | `1.10.1` |
| 当前构建号 | `10002` |
| 签名方式 | Ad Hoc |
| 安装包 | `.ipa` |

Ad Hoc 分发不经过 App Store、TestFlight 或 Expo。只有 provisioning profile 中已登记 UDID 的设备可以安装。

## 2. 分发文件结构

建议每个版本使用独立目录，避免新旧版本文件相互覆盖：

```text
/ios/
└── 1.10.1-10002/
    ├── MSX_NEW.ipa
    ├── MSX_NEW.plist
    └── MSX_NEW.png              # 可选，安装清单中的图标
```

假设内部分发域名为：

```text
https://download.example.com
```

则文件地址为：

```text
https://download.example.com/ios/1.10.1-10002/MSX_NEW.ipa
https://download.example.com/ios/1.10.1-10002/MSX_NEW.plist
```

实际域名由运维替换为公司已备案并配置 HTTPS 的域名。

## 3. 安装清单 plist

`MSX_NEW.plist` 是 iOS OTA 安装清单，不是普通应用配置文件。内容如下：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
 "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>items</key>
  <array>
    <dict>
      <key>assets</key>
      <array>
        <dict>
          <key>kind</key>
          <string>software-package</string>
          <key>url</key>
          <string>https://download.example.com/ios/1.10.1-10002/MSX_NEW.ipa</string>
        </dict>
        <dict>
          <key>kind</key>
          <string>display-image</string>
          <key>needs-shine</key>
          <false/>
          <key>url</key>
          <string>https://download.example.com/ios/1.10.1-10002/MSX_NEW.png</string>
        </dict>
      </array>
      <key>metadata</key>
      <dict>
        <key>bundle-identifier</key>
        <string>com.dac.msx</string>
        <key>bundle-version</key>
        <string>10002</string>
        <key>kind</key>
        <string>software</string>
        <key>title</key>
        <string>MSX_NEW</string>
      </dict>
    </dict>
  </array>
</dict>
</plist>
```

每次发布新版本时，必须同步修改：

- IPA URL；
- `bundle-version`，对应 iOS 构建号；
- `title`，保持为 `MSX_NEW`；
- 版本目录。

`bundle-identifier` 必须与 IPA 内的 Bundle ID 完全一致。

## 4. 二维码和安装入口

二维码内容不是 IPA 地址，而是以下安装协议地址：

```text
itms-services://?action=download-manifest&url=https://download.example.com/ios/1.10.1-10002/MSX_NEW.plist
```

运维可将该地址制作成二维码，并在内网下载页面展示。例如页面应至少提供：

```text
MSX_NEW 测试版 1.10.1 (10002)
[二维码]
[点击安装]
```

“点击安装”链接的 `href` 也应使用同一个 `itms-services://` 地址。

## 5. Web 服务器要求

### HTTPS

- IPA、plist、图标和安装页面都必须使用 HTTPS；
- 证书必须有效，不能使用自签名证书；
- 证书域名必须与下载域名一致；
- 若使用 CDN，CDN 回源和边缘访问都应支持 HTTPS。

### MIME 类型

Nginx 示例：

```nginx
types {
    application/octet-stream ipa;
    application/xml plist;
    image/png png;
}
```

建议确认 IPA 响应头至少包含：

```text
Content-Type: application/octet-stream
```

plist 可返回：

```text
Content-Type: application/xml
```

### 访问策略

如果只允许公司内部访问，可使用以下一种或多种措施：

- VPN 或办公网 IP 白名单；
- 公司统一登录；
- 短期签名下载 URL；
- 下载页面增加 HTTP Basic Auth；
- 对 IPA 文件设置防盗链。

不要把包含敏感信息的构建日志、证书、`.p12`、`.mobileprovision` 或 API Key 放到下载目录。

## 6. 发布操作流程

### 开发人员侧

1. 使用项目锁定的 Flutter SDK 构建 IPA：

   ```bash
   fvm flutter build ipa \
     --profile \
     --export-options-plist=ios/ExportOptionsDev.plist \
     --dart-define=MSXEnv=test \
     --dart-define=ENABLE_DEVTOOL=true
   ```

2. 确认产物：

   ```text
   build/ios/ipa/MSX_NEW.ipa
   ```

3. 将实际构建版本、构建号和 IPA 文件交给运维。

### 运维侧

1. 创建版本目录，例如：

   ```text
   /ios/1.10.1-10002/
   ```

2. 上传 IPA 和图标。
3. 根据实际域名和版本目录生成 `MSX_NEW.plist`。
4. 上传 plist。
5. 检查 IPA、plist、二维码链接均可通过 HTTPS 访问。
6. 使用已登记 UDID 的 iPhone 扫码安装。
7. 通过页面或群组通知内部测试人员。

## 7. 发布前检查

```bash
curl -I https://download.example.com/ios/1.10.1-10002/MSX_NEW.ipa
curl -I https://download.example.com/ios/1.10.1-10002/MSX_NEW.plist
```

检查以下结果：

- HTTP 状态码为 `200`；
- IPA 文件没有被登录页或 WAF 替换；
- plist 返回 XML 内容；
- plist 中 IPA URL 可直接访问；
- Bundle ID 为 `com.dac.msx`；
- 构建号与 IPA 实际构建号一致；
- 设备 UDID 已包含在 Ad Hoc provisioning profile 中。

可在本机检查 IPA 的 Bundle ID 和版本：

```bash
unzip -p MSX_NEW.ipa Payload/MSX.app/Info.plist > /tmp/MSX_NEW-Info.plist
plutil -p /tmp/MSX_NEW-Info.plist | \
  grep -E 'CFBundleIdentifier|CFBundleShortVersionString|CFBundleVersion|CFBundleDisplayName'
```

## 8. 版本更新和回滚

### 更新

- 每个版本使用独立目录；
- 构建号必须递增；
- 新版本验证完成后，再更新下载页面上的二维码；
- 旧版本至少保留一个可回滚版本。

### 回滚

推荐只切换下载页面或二维码指向的 plist，不删除旧版本文件。例如将入口从：

```text
/ios/1.10.1-10002/MSX_NEW.plist
```

切回：

```text
/ios/1.9.0-10001/MSX_NEW.plist
```

已安装的旧版本不会因为服务器切换自动卸载；服务器切换只影响后续扫码安装。

## 9. 常见问题

### 扫码后没有安装反应

- 确认是在 iPhone Safari 中打开；
- 检查链接是否为 `itms-services://`；
- 检查 plist URL 是否 HTTPS；
- 检查 plist 是否返回 XML，而不是登录页；
- 检查 IPA URL 是否可以匿名或带有效权限访问。

### 提示无法安装应用

- 设备 UDID 可能不在 Ad Hoc profile 中；
- provisioning profile 可能已过期；
- IPA 可能不是 Ad Hoc 签名；
- IPA 的 Bundle ID 与 plist 不一致；
- 构建号或签名文件可能已被替换。

### 页面能打开，但下载失败

- 检查 CDN/WAF 是否阻断 `.ipa` 文件；
- 检查文件是否被断点上传导致不完整；
- 检查服务器 `Content-Length` 与实际文件大小；
- 检查 HTTPS 证书链和 TLS 配置。

### 新包覆盖旧包

不要复用同一个文件名和目录。使用版本目录，例如 `1.10.1-10002`，可避免 CDN 缓存和旧文件覆盖问题。

## 10. 安全边界

Ad Hoc 是内部测试分发，不是公开发布机制，也不是企业签名。不得通过 Ad Hoc 方式面向未登记设备或外部大量用户分发。若要面向公众发布，应使用 App Store；若要通过 Apple 测试渠道分发，应使用 TestFlight。
