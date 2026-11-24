# Charles 抓包

App 通过 `kDebugMode || ENABLE_DEVTOOL` 控制调试代理。正式商店包固定传入 `ENABLE_DEVTOOL=false`；本地、CI、预发及其他内部分发包传入 `ENABLE_DEVTOOL=true`。单独切换业务环境不会覆盖包用途策略。

- Android 和 iOS Fastlane：正式生产商店包固定关闭；其他包开启，传入的开关值不能覆盖包用途策略。
- iOS Ad Hoc、FIR、预发以及本地 `rps buildIos` 均启用 DevTool 与抓包代理。
- 原生 Flutter CLI 内部分发示例使用 `--dart-define=ENABLE_DEVTOOL=true`；App Store 包使用 `false`。

## 使用

1. 手机与 Charles 所在电脑网络互通，在手机 Wi-Fi 中配置电脑 IP 和 Charles 代理端口。
2. 安装 Charles 根证书。iOS 还需在系统“证书信任设置”中开启完全信任；Android 安装为 CA 证书。
3. Charles 开启目标域名的 SSL Proxying，并允许设备连接。
4. 打开 App，或配置后切回 App。无需填写 App 内代理；若之前保存过手动代理，请先清除，因为手动配置优先。

iOS 还需允许 App 的“本地网络”权限，因为 Dart 代理客户端直接连接局域网内的 Charles 电脑。`ios/MSX/Info.plist` 显式声明权限用途，避免 Release 预发包缺少 Flutter 仅为 Debug/Profile 自动补充的权限说明。若此前拒绝过，可在系统设置的“隐私与安全性 → 本地网络”中开启；内部包保留英文、简体中文及繁体中文的权限文案。商店包使用 ios/MSX/Info-Store.plist，归档时移除已复制的本地网络用途文案。业务共用配置需要同步维护两份 Info.plist，CI 回归会核对。

未配置系统代理时正常直连；读取失败时清除旧配置并保留 TLS 校验。读取超时为 3 秒，日志只包含错误类型。错误/不可达的有效代理会正常报网络错误，不自动绕过代理。

## 实现范围

主 API、独立 Dio（包括关闭请求调试采集的实例）、钱包 RPC 使用统一适配器。所有包均保留 Http2Adapter。DevTool 包通过 ConnectionManager 显式配置代理和证书上下文；仅在服务端未协商 h2 时使用依赖原有的 HTTP/1.1 回退，回退也沿用同一代理和证书策略。关闭开关时保持原 HTTP/2 配置。启动前加载配置，返回前台或网络变化时刷新；下一次请求替换旧连接池，不强制中断进行中的请求。

Dart 新建的普通 HttpClient 通过全局 HttpOverrides 读取系统代理。项目旧版和 V2 WebSocket 均显式创建专用客户端，使用同一 DevTool 开关、系统/手动代理与信任上下文，手动代理优先。每次新握手读取最新代理地址；V2 自动重连复用客户端时也重新读取地址。客户端随连接组件关闭，单次握手客户端在升级成功或失败后释放。不再通过 badCertificateCallback 放行无效证书。已连接的 WebSocket 无法迁移到新代理，配置后需重建连接；证书上下文更新同样需要新建客户端。独立 isolate、第三方 SDK 的自定义网络栈或证书固定不受此设置保证。

## 行情 WSS 抓包

Charles 的 `Proxy → SSL Proxying Settings` 中添加 Host `fws-stg.msxzcun.click`、Port `443`，不填写 `wss://` 或 `/market` 路径。手机代理设置、证书完全信任及本地网络权限确认后，完整退出并重新启动 App，让 Charles 捕获新的握手。握手通常显示为 HTTPS 请求及 `101 Switching Protocols`，后续数据在该连接的 WebSocket 消息视图中查看；只看到 CONNECT 时需检查该域名是否开启 SSL Proxying。

若请求为 `/market/market` 并返回 404，WebSocket 尚未建立，因此消息视图为空。2026-10-14 对预发公共行情域名执行无身份、无订阅消息的握手，确认合约 `/market` 返回 101，`/market/market` 返回 404。现货域名 `sws-stg.msxzcun.click` 的 `/public` 返回 101，`/market/public` 返回 404。当前默认现货和合约线路均为域名根地址，分别由连接器追加 `/public`、`/private` 和 `/market`、`/user`；当前读取实现不自动清理接口或缓存中的旧后缀，实际选中线路也必须提供根地址。

现货需单独在 SSL Proxying 中添加 `sws-stg.msxzcun.click:443`。现货旧版连接器切后台不会主动关闭已连接的 WSS，而合约 V2 会关闭并重建；代理启用后仅切前后台，可能只有合约新连接进入 Charles。完整退出并重新启动 App，再进入现货/行情页面建立连接。远端验证仅覆盖公共行情握手，不代表已验收私有认证或行情订阅。

客户端回归执行 `fvm flutter test --no-pub test/web_socket/debug_proxy_test.dart test/web_socket/http_client_lifecycle_test.dart`，13 项通过，覆盖真实本机 WSS 握手、CONNECT 路由、双向消息、同一客户端代理切换、关闭调试代理、无效证书拒绝及重连/销毁资源释放。新增测试已格式化，涉及的 Dart 文件静态分析无诊断。未连接真实行情服务或完成 Charles 真机验收。

Android 原生网络配置同步使用同一个开关，仅 Debug/DevTool 包信任用户安装的 CA。Dart 使用独立 SecurityContext 加载用户 CA，不污染默认信任上下文，也不通过 badCertificateCallback 放行无效证书。iOS 依赖系统对已安装证书的信任，无需修改 ATS。

## 验证

自动测试使用本机 TLS HTTP/2 服务和 CONNECT 代理，实际验证直连/系统/手动代理切换后仍协商 h2、多个存量客户端刷新、不打断进行中的请求、不受信任证书被拒绝，以及 HTTP/1.1 协商回退仍走代理。另覆盖开关关闭、非法代理参数、并发刷新防旧数据覆盖、原生读取失败、释放后的异步返回与 RPC 成功/异常链路。测试证书和密钥在内存临时生成，不需要外部服务或 openssl。

```sh
fvm flutter test test/msx_common/msx_debug_proxy_test.dart test/msx_common/msx_rpc_proxy_test.dart test/msx_login/msx_auth_login_test.dart test/msx_login/msx_auth_registration_test.dart test/msx_login/msx_auth_security_test.dart test/msx_login/msx_auth_navigation_test.dart test/msx_login/msx_auth_layout_test.dart test/msx_login/msx_platform_headers_test.dart
```

真机验收：Android/iOS 各验证 Debug、开启 DevTool 的 Release、关闭 DevTool 的 Release；检查 HTTPS API/RPC、无代理直连、修改/清除代理后返回前台、证书未信任时报错。第三方原生 SDK 与 WebView 需要单独验收；证书固定的 SDK 可能仍拒绝抓包。

## 打包默认值回归

`fvm flutter test test/tool/build_devtool_config_test.dart` 验证 Ruby 默认值决策、真实 FIR lane 参数转发、本地 buildIos 和 GitLab 命令的 shell 参数展开；不执行签名、构建或上传。

Android 正式分发示例：`bundle exec fastlane android netenv:prd build_type:release distribution:store`。
Android 生产环境内测示例：`bundle exec fastlane android netenv:prd build_type:release distribution:internal`。
