# EngageLab 与 Intercom 双推送适配

> 渠道命名说明：旧测试渠道名及涉及的历史命令已统一为当前 `MSXTest` / `MSXTestPlay`；同一命令中的正式渠道名使用 `MSXPro` / `MSXProPlay`。历史验证结论仍对应当时执行，本次仅更新文档，未重新执行更名后的构建命令。

## 目标与范围

Android、iOS 统一使用 RN 项目的 EngageLab MTPush，同时支持 Intercom 客服通知。Android 使用 EngageLab 5.4.2，iOS 使用 MTPush 5.4.1，与 RN 当前锁定版本一致。本次实现客户端初始化、收件分流、通知权限及点击导航，不修改推送业务的后端设备绑定接口。

## 修改前后

| 场景 | 修改前 | 修改后 |
| --- | --- | --- |
| Android 业务推送 | 国内 JPush 的初始化被注释；保留部分厂商依赖 | EngageLab 原生初始化，注册独立长连接 Service 与点击 Receiver |
| Android FCM | 移除极光 FCM，Intercom 默认 Service 处理消息 | 宿主统一 Service，识别 Intercom 后直接交给 Intercom；MTMessageExtra/JMessageExtra 交给 EngageLab |
| Intercom 初始化 | 点击客服才初始化 | 原生启动阶段初始化，Dart 只设置 UI 和客服身份 |
| iOS APNs | 无设备注册、Token 双注册与推送 entitlement | 申请通知权限，APNs Token 同时提交给 EngageLab 与 Intercom |
| iOS 点击 | 无来源分类，可能打开普通消息页 | Intercom 通知打开客服，业务通知使用 click_link / clickUrl 或通知中心 |
| 冷启动 | 引擎或窗口未就绪时可能丢失点击 | Android 等待 Dart 路由监听握手；iOS 等待 Scene 窗口挂载 |
| 重复回调 | iOS 不去重且延时导航读取共享变量 | 两秒内相同 payload 去重，延时导航使用点击快照 |

## 规则与边界

- Google FCM 只保留宿主业务 Service；Firebase 默认兜底 Service 不承担其他 SDK 的业务分流。Intercom 与 EngageLab 的默认 FCM Service，以及 Flutter Intercom 重复广播处理均移除。
- FCM 新 Token 分别提交两个 SDK；启动时同步已有 Token 给 Intercom。EngageLab 自身初始化管理当前平台 Token。
- 未识别的 FCM 数据不会交给另一个 SDK，也不会凭空生成通知。
- 保留原有 Huawei、Meizu、OPPO、Vivo 支持范围，依赖改为 EngageLab 适配；未新增原先关闭的小米、荣耀通道。
- 无 GMS、FCM 不可达时，Intercom 不会转由 EngageLab 厂商通道投递。
- 点击链接只允许 `msxpro://app.com/...` 与有 host 的 HTTP(S)。缺失或非法时打开通知中心。Android 由已有 Flutter 路由处理，iOS 由已有原生路由处理。
- iOS 使用 `IntercomAutoIntegratePushNotifications = false`，宿主统一处理前台展示、后台接收、点击、Scene 冷启动。接收事件不会触发点击导航；completion handler 调用一次。
- iOS 原有本地解锁门禁保留，客服通知也需通过门禁。
- 客服身份在打开客服时请求后端凭证；2026-10-14 的会话适配改为：请求失败优先保留当前账号会话，首次失败才匿名。退出登录清除 Intercom 会话。具体行为及验证见下方补充说明。

## App 客服入口与帮助中心迁移

在线客服会话使用 `msxpro://app.com/support`。帮助中心使用 `msxpro://app.com/help`。两个链接均无需参数。

| 入口 | 旧行为 | 当前行为 |
| --- | --- | --- |
| 首页在线客服、登录页客服、App 客服链接 | 使用客服入口 | 打开 Intercom 消息页 |
| 充值常见问题、充提不到账、提现白名单、股票入门、现货与合约教程、ADL 说明、理财产品介绍 | 打开旧帮助站点的文章或栏目 | 暂时打开站内帮助中心首页，文章直达需要对应的新地址。充值常见问题页面合并为一个「帮助中心」入口 |
| 帮助中心和安全引导 | 使用外部帮助站点 | 打开当前线路及 App 语言的站内帮助中心，例如 QA 简体中文的 `https://qa.msxzcun.click/zh-CN/help-center?hidNav=true` |
| 充值页的合约服务协议 | 打开旧帮助站点的文章 | 保留合约充值说明，单独显示「帮助中心」链接。恢复协议直达需要核对适用于合约充值的正式文档 |
| 理财和 Launchpool 协议入口 | 打开旧外部协议链接 | 暂时打开站内帮助中心首页，待对应协议发布后恢复直达 |

旧首页公告卡片已随数据源退役，初始化时清理旧公告缓存。首页刷新不再等待该卡片的请求，站内搜索的公告详情继续使用帮助中心。浏览器核对了 QA 站内帮助中心和常见问题分类，未找到上述旧文章对应的新地址。

评审修复使用项目锁定的 Flutter SDK 执行 9 个测试文件，共 128 项通过，覆盖客服与文档分流、充值帮助的繁体路径、历史公告卡片、简繁中文合约名称、WebView 路径及推广链接。

部署侧的历史帮助链接应更新为当前线路的站内帮助中心地址。

## 配置及上线前检查

客户端参数集中在 `lib/msx_untils/msx_intercom_config.dart`。EngageLab AppKey 复制自 RN `.env.local`；不复制 Master Secret。Android 构建自动生成 BuildConfig；iOS 的 pod install 和 Xcode 构建脚本自动生成忽略提交的 PushConfig.plist，无需逐次传打包参数。

渠道按现有包用途自动选择：Debug、Profile、Android Internal、测试 flavor、develop/test/pre 环境，以及启用 ENABLE_DEVTOOL 的内部 Release 包使用 `developer-default`；生产环境正式 Release 包使用 `production`。Android 还要求 JuPro / JuProGp flavor。Fastlane 根据现有 distribution / iOS 导出用途自动注入 MSX_PACKAGE_PURPOSE：Ad Hoc、FIR 内部分发使用 internal，正式发行或 App Store/TestFlight 导出使用 store；内部生产 Release 即使关闭 DevTool 也保留开发渠道。本地 buildIos 的 Ad Hoc 入口同样自动设置 internal；旧 Jenkins 打包入口已移除。无需新增人工参数。沿用 MSXEnv，缺失时兼容 MCMEnv 的 prd 默认值；未知环境保守使用开发渠道。Channel 与 APNs 开发/生产证书环境独立，不修改原有签名选择。iOS 配置生成步骤每次构建执行，切换环境或构建类型后不会复用上一次的渠道。

### 在测试环境验证正式 Intercom

`lib/msx_untils/msx_intercom_config.dart` 的 `intercomWorkspaceOverride` 默认是 `auto`：develop/test 使用 Test workspace，pre/prd 使用正式 workspace。临时改成 `production` 可让两端统一使用正式 App ID 和平台 Mobile SDK API Key；改成 `test` 则强制使用 Test workspace。完成验证后恢复 `auto`。

也可保留代码默认值，在 VS Code `toolArgs` 或 Flutter CLI 添加 `--dart-define=INTERCOM_WORKSPACE=production`。该参数优先于代码配置，支持 `auto`、`test`、`production`；非法值会阻止构建。示例：

```sh
fvm flutter run --dart-define=MSXEnv=develop --dart-define=INTERCOM_WORKSPACE=production
```

这是原生 SDK 初始化配置，切换后需要完整停止并重新构建，热重载无效。它只选择 Intercom workspace，不切换业务 API、推送渠道或签名。测试环境后端仍需使用目标 workspace 对应的平台 Messenger Secret 签发 JWT；仅切换客户端配置不会修复 JWT 签名不匹配。

必须在平台后台确认：

1. EngageLab 应用绑定 Flutter 实际 Android 包名及 iOS Bundle ID；RN 本地 AppKey 不代表已绑定 Flutter。Debug 与其他包名如属不同应用，应改为对应 AppKey。
2. EngageLab 配置各厂商凭证、FCM 配置，以及 iOS APNs 凭证。
3. Intercom 配置对应 Firebase 项目的 FCM 服务账号，以及匹配 Bundle ID / Team ID 的 APNs p8。
4. 当前所有 iOS 配置暂时移除 Push Notifications entitlement，不能接收 APNs。恢复前需准备支持推送的签名 profile，并恢复对应的 aps-environment。
5. 用户定向业务推送的设备绑定仍需单独核对：Flutter 存在旧的 `/ex/message/public/push/register`，RN 使用 `/api/v1/app-push/device/bind`、语言更新和解绑接口。未把 EngageLab Registration ID 自动发送给旧的国内 JPush 接口，也未迁移后端用户设备绑定。SDK 共存与收到按设备/广播发送的通知，不等于后端已能向登录用户定向发送。

## 主要文件

- Android App：原生 SDK 初始化、已有 FCM Token 同步。
- PushMessagingService：FCM Token 与消息分发。
- PushReceiver / PushUserService：EngageLab 点击处理与长连接。
- FlutterChannelManager / MSXUriRouterBridge：冷启动就绪握手与推送链接校验。
- iOS AppDelegate / SceneDelegate / PushTapGate：APNs 注册、分类、解锁门禁、点击去重与窗口等待。
- generate_push_config.rb / Podfile / Xcode Build Phase：单一来源配置生成。

## 验证

- `fvm flutter test test/msx_untils/msx_push_integration_test.dart test/msx_untils/msx_intercom_service_test.dart`：28 项通过。覆盖包用途渠道矩阵、原生初始化不重复、匿名/登录/恢复/账号切换/退出、并发客服打开、路由就绪握手、配置生成、非法链接与真实 Swift 门禁逻辑。Swift 门禁测试在 macOS 执行，其他系统显式跳过该项。
- `fvm dart analyze lib/msx_untils/msx_intercom_service.dart lib/msx_untils/msx_intercom_config.dart lib/msx_router/msx_uri_router_bridge.dart test/msx_untils/msx_push_integration_test.dart`：无告警。
- `fvm flutter test test/tool/build_devtool_config_test.dart`：10 项通过，覆盖实际打包 lane 自动传递用途、内部 Release 关闭 DevTool、本地与当时的 Jenkins Ad Hoc 入口（历史验证；该 Jenkins 入口现已移除）；与上述 28 项合计 38 项通过。
- 渠道相关 Android Manifest 合并（排除无关的 Flutter AOT 编译）：MSXTestRelease、MSXProDebug、MSXProInternal 均为 `developer-default`，MSXProRelease 的生产默认配置为 `production`；显式 MSXEnv=test 或生产环境 MSX_PACKAGE_PURPOSE=internal + ENABLE_DEVTOOL=false 均为 `developer-default`。
- Android `:app:compileMSXTestDebugKotlin` 与 `:app:processMSXTestDebugMainManifest`：通过；最终 Manifest 无国内 JPush 组件，Google FCM 业务服务只有宿主分发服务。
- iOS `xcodebuild -workspace ios/MSX.xcworkspace -scheme Runner -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' ... CODE_SIGNING_ALLOWED=NO build`：通过。
- 原生 APNs/FCM 真实网络、各厂商 ROM、发布包混淆及签名未通过 Dart 单测模拟；本次以原生编译、Manifest 检查和 Swift 门禁执行作为替代验证，尚需真机前台/后台/进程未运行收件和点击，以及拒绝权限、登录、退出登录验证。

## 旧 JPush 残留清理

- 删除 Android 旧 JPUSH_APPKEY / JPUSH_CHANNEL、废弃的 Google 包配置、注释掉的旧 Service / Receiver，以及 Dart 中注释掉的初始化和权限调用。
- 保留 EngageLab 正在使用的厂商凭证和原生 SDK；旧设备上报接口的 channel=2 保持原后端契约，并注明尚未迁移 EngageLab 设备绑定。
- 同步应用商店审核清单中的当前推送 SDK 名称，移除备用 pubspec 中注释掉的旧插件。
- 本次仅清理无效配置和注释，无运行行为变化，未新增或运行单测。
- `:app:processMSXTestDebugMainManifest -x :app:compileFlutterBuildMSXTestDebug`：通过；合并 Manifest 无 cn.jpush / cn.jiguang 组件，保留 EngageLab Receiver。
- `fvm dart analyze lib/main.dart lib/msx_app.dart lib/msx_apis/msx_home/msx_home_repository.dart`：无 error，报告 3 个 warning、5 个 info，位于未改动的字段、导入、命名、异常和异步上下文逻辑中，未在本次清理扩大修改范围。

## 暂停全部 iOS 构建的推送签名权限

当前描述文件不包含 Push Notifications。Debug / Profile / Release 统一使用 `MSX/MSX.entitlements`，仅移除 `aps-environment`，保留 Apple 登录及关联域名。Android 推送不变。

iOS 暂时无法接收 EngageLab 和 Intercom 的 APNs 系统推送；Intercom 客服接入保留。保留原生 SDK 初始化、通知授权、APNs 注册及回调代码。代码调用不会导致签名能力校验失败，但缺少 entitlement 时系统 APNs 注册会失败，可能仍会弹通知授权提示。恢复推送时需提供匹配的描述文件并恢复正确的 aps-environment。

验证：`fvm flutter test test/tool/ios_push_entitlements_test.dart test/msx_untils/msx_intercom_service_test.dart` 共 11 项通过；覆盖所有构建配置、客服和注册代码保留及客服服务回归。Dart 分析无告警，plist 和项目格式检查通过。正式签名归档仍需打包机验证。

## 2026-10-14：客服会话与默认用户资料

按用户最新要求，资料直接使用 Intercom 平台默认字段，不再上传自定义属性，无需创建此前建议的五个用户参考字段及七个设备/环境字段。

### 当前行为与修改前后

| 场景 | 原行为 | 当前行为 |
|---|---|---|
| 同账号 Token 请求失败 | 已识别用户退出并切为匿名 | 保留当前账号现有会话，首次失败才匿名 |
| 匿名后接口恢复 | 主动退出匿名再登录 | 更新凭证并关联当前业务用户 ID |
| SDK 回调 | 仅依据 Future 完成 | 检查成功/失败回调，失败不写入成功状态 |
| App 已登录、客服 Token 失败 | 使用自定义参考属性，标记未验证 | 保持 SDK 匿名登录，用默认 `name`、`email` 更新可用资料 |
| App 未登录、资料属于其他用户 | 过滤身份，上传自定义设备字段 | 不上传残留身份；不发送自定义属性 |
| 已识别用户 | 标准资料和参考属性并存 | 只使用默认登录 `userId`、标准 `name`、`email`、语言 |
| accountId | 自定义账户参考 | 暂不上传；不挪用默认用户 ID 或公司字段 |
| 设备及环境资料 | 主动上传自定义设备/环境字段 | 客服入口不再主动采集上传，使用 SDK 自带的默认设备资料 |

### 规则与边界

- 每次点击客服仍请求 `POST /api/v1/auth/service/token`。未登录或缺少当前业务用户 ID 不请求私有 Token。三段凭证使用 JWT，其它非空凭证兼容 RN 的 HMAC；不持久化旧凭证。
- SDK 匿名降级时不调用已识别登录，也不在资料更新中设置 `userId`。App 有合法当前资料时可以更新标准昵称和邮箱；默认邮箱参与 Intercom 联系人信息处理，不再使用自定义的“未验证”字段隔离它。真实联系人归并及匿名升级行为需要后台/设备联调，资料本身不能作为敏感操作的身份认证依据。
- 默认登录 ID 仍是 Flutter 现有 `userId`，不是模型的 `accountId`；后台应确认它与 RN 用户 ID 和 JWT 的 `user_id` 一致。
- 昵称、邮箱为空不更新对应默认字段。没有默认字段可承载账户参考或未验证状态，因此两者不上传，不把它们伪装成公司等其它标准属性。
- 资料上传不再包含 `customAttributes`，包括此前的 `msx_*`、`device_model`、`os_version`、`app_build_number` 和 `app_*`。原设备采集工具及对应单测保留，但客服入口不再调用；不能把工具内部快照当作已上传数据。
- SDK 自动设备资料不保证等同此前所有自定义字段，尤其自定义环境、渠道和构建号不再由客户端主动传递。
- 同账号 Token 请求失败保留已有会话；不同账号不能复用上一账号身份。SDK 身份处理失败时清理凭证再尝试匿名；匿名失败向入口报告。
- 所有 SDK 操作串行，账号变更/退出立即使旧任务失效，旧请求不再打开会话。原生清理按队列执行，正在进行的 HTTP 请求受现有超时限制。
- 语言、资料内容同步成功后去重；同步失败不阻断消息页打开，下次重试。后台未读刷新只读已有会话，不请求 Token、不改变身份；旧账号未读事件被屏蔽。
- 已经在后台建立的自定义属性及历史值不会因为客户端停止上传而自动删除，本次没有操作 Intercom 后台。

### 代码与验证

- `lib/msx_untils/msx_intercom_service.dart`：会话与原生 SDK 回调处理，只向 updateUser 传标准资料。
- `lib/msx_untils/msx_intercom_profile.dart`：按当前 App 用户归属投影为默认字段。
- `lib/msx_routers_host.dart`：使用当前资料快照，不再等待自定义设备采集。

回归覆盖未登录、登录刷新、首次/持续 Token 失败、匿名升级、账号切换/退出并发、跨账号资料过滤、默认字段传递、SDK 回调及既有推送入口。原生 MethodChannel mock 验证不提交 customAttributes 或把 accountId 设置成登录 ID。未执行真实 JWT/HMAC、联系人归并、历史资料或真机推送联调。

实际验证命令：

```bash
fvm flutter test test/msx_untils/msx_intercom_service_test.dart test/msx_untils/msx_intercom_device_profile_test.dart test/msx_untils/msx_intercom_sdk_callback_test.dart test/msx_untils/msx_push_integration_test.dart
```

61 项全部通过。本次涉及的 6 个 Dart 文件执行 `fvm dart analyze`，无 error、无 warning，仅当时入口文件的 1 项空 catch 提示；`git diff --check` 通过。没有通过删除或禁用测试规避失败，已将旧字段断言更新为当前默认字段契约。

## 2026-10-14：修复注释配置被原生读取

Android 的 SDK/渠道读取和 iOS 配置生成器原先取文件中第一次 `const` 匹配，行注释中的正式配置仍可能被读取。当前先移除行注释、块注释并保留字符串，再匹配未注释的顶层单引号常量定义；只允许一个生效定义，缺失或重复时阻止构建，错误日志不输出参数值。支持值换行，不会把字符串内部的注释标记误当作注释。

修改位置：`android/app/build.gradle.kts`（SDK 和渠道共用读取函数）、`scripts/generate_push_config.rb`（生成前校验）。当前配置的测试 App ID 为 `f97e4yuw`，实际运行生成器后，`ios/Flutter/PushConfig.plist` 已更新为该 ID。没有修改用户当前选择的配置；Android 已存在的 BuildConfig 需要下次原生构建重新生成。

验证：

```bash
fvm flutter test test/msx_untils/msx_push_config_parser_test.dart test/msx_untils/msx_push_integration_test.dart
fvm dart analyze test/msx_untils/msx_push_config_parser_test.dart
ruby -c scripts/generate_push_config.rb
ruby scripts/generate_push_config.rb
```

26 项测试全部通过，其中新增解析测试 7 项。覆盖注释中的正式配置、块注释、缩进、换行、尾部注释、缺失/重复定义和字符串内注释标记。Ruby 测试执行真实生成器；Android 测试提取实际 Gradle 正则验证匹配契约，不替代 Kotlin/Gradle 编译。新增测试已格式化，静态分析无诊断，Ruby 语法检查通过，`git diff --check` 通过。

尚未执行完整 Android/iOS 打包或真机新会话联调。配置在原生启动阶段读取，热重载不会切换 Workspace，需要重新构建、安装并启动 App；后台 JWT 仍须匹配当前 Workspace。

## 2026-10-14：Intercom 认证失败诊断

Token 接口请求成功不等于 Intercom SDK 身份认证成功。原先只记录异常类型，丢失回调错误码，无法区分身份不一致、过期和 Workspace 签发错误。当前保留 SDK 错误码，并将原生错误描述缩减为固定分类；日志绝不输出原始错误描述、完整 UID、邮箱、JWT 或签名。

失败日志包含 `stage`（设置凭证或身份登录）、`code`、固定 `reason`；JWT 另外记录 `id_present`、`id_matches`、`expiry_present`、`expired`。本地解析只用于诊断，不验证签名、不修改登录 ID，也不凭未验证 claims 替换业务用户身份。过期判断基于本机时间，不能替代后台或 SDK 校验。非 JWT 凭证保持 HMAC 兼容。

昵称在打开客服和同账号已有会话的资料刷新时，由当前 App 用户的 `nickName` 映射到 SDK 标准 `name`，空昵称不上传。资料更新日志记录 SDK 成功或失败、`identified`、`name_present`，以及 JWT 中名称的存在性和一致性 `jwt_name_present`/`jwt_name_matches`；不输出姓名、邮箱、用户 ID 或凭据原文。后台补同步不重新获取凭据，使用 `jwt_name_inspected=false` 表示此次未检查 JWT。失败保留 SDK 错误码和固定分类，下次资料刷新或打开客服继续重试。认证失败后可能更新匿名会话，不能据此认定已识别联系人的资料已更新。SDK 更新成功也不能证明后台保护属性已经写入；若 workspace 保护了 name 的 Messenger 更新，需要服务端在 JWT 中签入正确的 name，再由后台核对实际记录。

名称诊断回归执行 `fvm flutter test --no-pub test/msx_untils/msx_intercom_auth_diagnostics_test.dart test/msx_untils/msx_intercom_sdk_callback_test.dart test/msx_untils/msx_intercom_service_test.dart test/msx_untils/msx_intercom_device_profile_test.dart`，50 项通过；覆盖模型昵称到原生 name 字段、认证及匿名边界、失败重试和日志脱敏。涉及的 Dart 文件静态分析无诊断；未验证真实 workspace 的属性保护设置或联系人记录。

### 昵称加载时序修复

此前客服入口在请求 Token 和 SDK 登录之前保存资料快照；昵称在这段等待期间更新时，仍会上传旧快照。昵称在客服打开后才加载或修改时，也只能等下一次打开才更新。现在同步前重新读取当前资料，`MSXUserInfoManager.updateUserInfo` 在资料返回后自动补同步当前账号的现有客服会话。补同步不创建身份、不重复登录，不影响业务资料接口的返回；退出、换账号和过期排队任务会被拦截，失败保留重试机会。

最终执行上述四个 Intercom 测试文件，56 项通过。新增 6 项覆盖 Token 等待期间昵称返回、打开后晚到资料、真实 App 资料更新入口、同账号去重、换账号与退出边界、排队更新被退出作废，以及失败重试。静态分析无 error/warning 和新增 info；用户资料管理文件保留两项原有 info（直接使用传递依赖 webview_flutter、对同步缓存 getter 使用 await）。未做真机后台写入验收。

凭证进入 SDK 前去掉首尾空白及可选的 `Bearer` 前缀，修复将 HTTP Authorization 格式直接交给 SDK 的情况；仍保留认证失败后的匿名处理。

排查方向：

- `id_matches=false`：后台 JWT 的 `user_id` 与客户端传入的业务 `userId` 不同，需要核对签发契约；不能直接把个人中心子账户 `accountId` 替换成登录 ID。
- `expired=true`：核对 JWT 有效期、服务器与设备时钟。
- `signature_or_secret` / `workspace_configuration`：核对当前测试 Workspace 的签发密钥、平台配置和原生 App ID/SDK Key。
- `callback_missing`：插件调用没有成功或失败回调，不视为登录成功。
- `sdk_rejected`：结合错误码继续排查；400/401 仅说明请求被拒绝，不能凭错误码断定某个密钥一定错误。

执行 `fvm flutter test test/msx_untils/msx_intercom_auth_diagnostics_test.dart test/msx_untils/msx_intercom_service_test.dart test/msx_untils/msx_intercom_sdk_callback_test.dart test/msx_untils/msx_push_integration_test.dart`：58 项全部通过，新增 6 项覆盖安全分类、错误码保留、JWT 标识/过期判断及 Bearer 格式。新增文件已格式化，本次涉及的 5 个 Dart 文件执行 `fvm dart analyze` 无诊断，`git diff --check` 通过。

尚未获得真实 SDK 错误码和后台 JWT 契约，不能宣称已修复所有认证失败；需要重新运行 App 后的新脱敏日志判断具体根因。本次没有改动后台签发逻辑或更换用户主键。
