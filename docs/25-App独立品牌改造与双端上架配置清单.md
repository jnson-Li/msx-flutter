# 自有品牌 App 独立化改造与双端上架全量清单

本文档针对当前外包购入的 Flutter 项目（`flutter_jc`），梳理将其改造为**完全归属自有品牌的独立 App** 并上架 **iOS App Store** 与 **Android Google Play（及国内主流安卓商店）** 所需的**全量工程配置修改项**与**第三方服务账号申请清单**。

---

## 第一部分：需要申请的账号清单（按平台与服务分类）

> **重要提示**：外包公司原有的开发者账号、三方服务账号（Firebase、极光/EngageLab、Intercom、Sumsub 等）数据与权限均归属原主体或测试主体。正式商业化上线前，**必须使用贵司自己的企业主体重新注册并替换配置**，切勿直接复用外包遗留的 AppKey / 配置文件。

### 1.1 应用商店开发者账号（必选）

| 平台 | 账号名称 | 用途说明 | 申请要求与注意事项 |
| :--- | :--- | :--- | :--- |
| **iOS** | **Apple Developer Program**（苹果开发者账号） | 生成 iOS 证书、Provisioning Profile、APNs 推送密钥、Sign in with Apple、上架 App Store & TestFlight | 建议申请**企业/公司（Organization）**级别（$99/年），需准备 **D-U-N-S（邓白氏编码）**；金融/数字资产类 App 严禁使用个人账号提审。 |
| **Android** | **Google Play Console**（谷歌开发者账号） | 上架 Google Play Store、配置 Play App Signing、内测轨道分发 | 注册费 $25（一次性）。若注册企业账号同样需要邓白氏编码；涉及加密货币交易所/钱包功能需在后台完成**金融功能声明（Financial features declaration）**。 |
| **Android（国内可选）** | 华为 / 小米 / OPPO / VIVO / 荣耀 / 魅族 开放平台账号 | 若面向国内安卓用户或需要国内厂商离线推送通道（EngageLab 厂商通道） | 需国内企业营业执照、软著、ICP 备案；若只做海外市场（依赖 Google FCM），可跳过国内厂商账号。 |

---

### 1.2 核心第三方服务账号（必选 / 强烈建议）

当前工程已深度集成以下第三方 SDK，需分别在对应平台注册自有账号并获取新的 `AppId` / `AppKey` / 配置文件：

| 服务类别 | 服务商名称 | 适用范围 | 在当前项目中的作用 | 需获取的产物 / 凭证 |
| :--- | :--- | :--- | :--- | :--- |
| **移动基础与推送** | **Google Firebase** | **iOS + Android** | 1. 崩溃监控（Crashlytics）<br>2. 性能监控（Performance）<br>3. 数据统计（Analytics）<br>4. Android 端 Google FCM 推送<br>5. Google 快捷登录（Google Sign-In） | • **iOS**：下载新的 `ios/MSX/GoogleService-Info.plist`<br>• **Android**：下载新的 `android/app/google-services.json`<br>• 在 Firebase Cloud Messaging 中上传 iOS 的 **APNs `.p8` Auth Key** |
| **消息推送通道** | **EngageLab (极光海外版 MTPush)** | **iOS + Android** | 业务消息推送（订单状态、充提通知、活动通知） | • 申请自有应用的 `AppKey`（替换 `mtpushAppKey`）<br>• **iOS**：在 EngageLab 后台上传 Apple APNs `.p8` 或 `.p12` 生产/开发证书<br>• **Android**：在 EngageLab 后台上传 Firebase 服务账号 JSON 以打通 FCM |
| **在线客服系统** | **Intercom** | **iOS + Android** | App 内置在线客服会话及客服消息推送 | • 注册测试与正式 Workspace，获取：<br>  - `AppId`<br>  - `iOS API Key` (`ios_sdk-...`)<br>  - `Android API Key` (`android_sdk-...`)<br>  - 服务端 JWT 签名密钥（交由后端配置）<br>• 在 Intercom 后台配置 iOS APNs 证书与 Android FCM 密钥 |
| **帮助中心与工单** | **Zendesk** | **iOS + Android** | 帮助中心文章（充提教程、协议说明）及 Messaging 客服插件 | • 注册 Zendesk 站点（替换域名如 `xxx.zendesk.com`）<br>• 若启用原生 `zendesk_messaging`，需在后台获取 iOS / Android 的 `Channel Key` |
| **实名认证 (KYC)** | **Sumsub (Idensic)** | **iOS + Android** | 用户身份认证、证件识别与人脸活体检测（`flutter_idensic_mobile_sdk_plugin`） | • 账号由企业向 Sumsub 商务开通<br>• 客户端通过后端接口（`/authAccess`）动态拿 `accessToken`，**无需在 App 写死密钥**，但后端必须切换为自有的 Sumsub App Token / Secret |
| **人机验证** | **极验 (GeeTest v4)** | **iOS + Android** | 登录、注册、绑卡、修改手机号时的滑块/点选验证码（`gt4_flutter_plugin`） | • 注册极验 v4 账号创建 `Captcha ID`<br>• 当前客户端通过后端接口 `/ex/app/public/captcha/apply` 动态拉取 `sdkKey`，需后端替换为自有极验 ID 与 Key |
| **设备指纹与风控** | **顶象风控 (DXRisk)** | **iOS + Android** | 生成设备风险指纹 `riskToken` 防刷防黑产 | • 联系顶象开通账号，获取专属 `APPID` 及私有化/SaaS 采集地址 `KEY_URL`<br>• 若使用定制版 SDK，需替换 iOS 的 `DXRisk.xcframework` 与 Android 的 `dx-risk-*.aar` |
| **归因与投放统计** | **Adjust** | **iOS + Android** | 渠道归因、广告投放转化追踪（注册、首充、交易、KYC 等事件） | • 注册 Adjust 账号并创建应用，获取 **App Token**<br>• 创建对应的业务事件（见 `lib/msx_adjust/msx_AdjustManager.dart`）并替换全部 6 位 **Event Token** |
| **多语言热更新** | **Lokalise** | **通用 (Flutter)** | 多语言词条在线管理与 OTA 热更新（`lokalise_flutter_sdk`） | • 注册 Lokalise 账号，导入 `lib/l10n/*.arb` 词条<br>• 获取 `Project ID`、`SDK Token`（客户端用）与 `API Token`（CLI 同步脚本用）<br>• *注：若不需要在线热更新词条，也可仅使用本地 ARB 文件生成多语言* |
| **行为埋点分析** | **神策数据 (Sensors Analytics)** | **iOS + Android** | 用户行为埋点（点击、浏览、启动耗时） | • 若启用神策，需部署神策接收端并获取数据接收地址 `serverUrl` 及 iOS Scheme；若不使用可保持注释关闭状态 |
| **Web3 钱包连接** | **Reown (原 WalletConnect)** | **通用 (Flutter)** | Web3 钱包扫码连接 DApp（`reown_walletkit`） | • 若开启 Web3 钱包模块，需在 Reown Cloud 免费注册获取 `projectId` |

---

## 第二部分：工程配置修改清单（区分 iOS / Android / 通用）

### 2.1 iOS 端专属配置修改

| 序号 | 修改项 | 当前外包/旧配置值 | 所在文件路径与位置 | 改造操作说明 |
| :---: | :--- | :--- | :--- | :--- |
| **i-1** | **Bundle Identifier（包名）** | • Release-Store: `com.msxfintech.msxex`<br>• Debug / AdHoc: `com.dac.msx`<br>• Tests: `com.example.flutterJc.MSXTests` | `ios/MSX.xcodeproj/project.pbxproj`（第 996、1019、1109、1268、1316 行） | 用 Xcode 打开 `ios/MSX.xcworkspace`，在 **Runner (MSX) -> Signing & Capabilities** 中将所有 Build Configuration 的 Bundle Identifier 统一改为贵司的新包名（如 `com.yourbrand.app`）。 |
| **i-2** | **Apple Team ID 与签名描述文件** | • Team ID: `36QCPL8SQX`<br>• AppStore Profile: `MSXFlutterAppStore`<br>• AdHoc Profile: `com.dac.msx AdHoc` | • `ios/MSX.xcodeproj/project.pbxproj`<br>• `ios/ExportOptionsAppStore.plist`<br>• `ios/ExportOptionsDev.plist` | 1. 替换为贵司 Apple Developer 账号的 `teamID`；<br>2. 在 Apple 后台为新 Bundle ID 开启 **Push Notifications**、**Sign in with Apple**、**Associated Domains** 能力并生成 Provisioning Profile；<br>3. 同步更新两个 `ExportOptions*.plist` 中的 `teamID` 和 `provisioningProfiles` 字典键值。 |
| **i-3** | **App 桌面显示名称** | `MSX_NEW` | `ios/MSX/Info.plist`（第 17-18 行） | 修改 `CFBundleName`（建议同时补充 `CFBundleDisplayName`）为自有品牌名称；如有按语言区分名称，检查 `ios/MSX/*.lproj/InfoPlist.strings`。 |
| **i-4** | **iOS 应用图标与启动图** | 原有 MSX 图标与启动页 | • `ios/MSX/Assets.xcassets/AppIcon.appiconset`<br>• `ios/MSX/Launch.storyboard` | 替换 `AppIcon.appiconset` 下所有尺寸的 PNG 图标（注意：iOS 图标**不能包含透明通道**，否则 App Store Connect 上传会被拒）。 |
| **i-5** | **URL Schemes（深度链接与三方回调）** | • 内部唤醒：`msxpro`<br>• 神策：`sa5daf467f` | • `ios/MSX/Info.plist`（第 23-47 行）<br>• `ios/MSX/PushTapGate.swift`（第 24-34 行）<br>• `ios/MSX/XCXCXCMCommon/HarborSailHandler.swift`（第 86 行） | 1. 将自定义 Scheme 改为自有品牌标识，并同步修改 `PushTapGate.swift` 与 `HarborSailHandler.swift` 中的判断；<br>2. **重要**：替换新的 `GoogleService-Info.plist` 后，必须将该文件中的 `REVERSED_CLIENT_ID` 添加到 `Info.plist` 的 `CFBundleURLSchemes` 中，否则 iOS 端 Google 登录会闪退或无法回调。 |
| **i-6** | **Associated Domains（通用链接与凭证域名）** | `webcredentials:test/demo/pre.msxzcun.click` | • `ios/MSX/MSX.entitlements`（第 5-10 行）<br>• `ios/MSX/PushTapGate.swift`（第 32-34 行） | 1. 将 `MSX.entitlements` 中的域名替换为自有线上域名（如 `applinks:www.yourbrand.com`、`webcredentials:www.yourbrand.com`）；<br>2. 在自有域名服务器部署 `/.well-known/apple-app-site-association` 文件（填入新的 `TeamID.BundleID`）；<br>3. 修改 `PushTapGate.acceptsUniversalLinkHost` 中的域名关键字匹配逻辑。 |
| **i-7** | **Firebase iOS 配置文件** | `BUNDLE_ID: com.dac.msx`<br>`PROJECT_ID: coinvex2026` | • `ios/MSX/GoogleService-Info.plist`<br>• `ios/MSX/App+FirebaseSDK.swift`（第 76-83 行） | 用新包名在自建 Firebase 项目中注册 iOS 应用，下载新的 `GoogleService-Info.plist` 覆盖原文件。 |
| **i-8** | **顶象风控 iOS AppId** | `a6b7ec2ee...` | `ios/MSX/DXRisk/RiskNetworkManager.swift`（第 32-35 行） | 替换第 32 行的 `appid` 与第 34 行的 `DXRiskManagerKeyURL`（若使用自有风控节点）。 |

---

### 2.2 Android 端专属配置修改

| 序号 | 修改项 | 当前外包/旧配置值 | 所在文件路径与位置 | 改造操作说明 |
| :---: | :--- | :--- | :--- | :--- |
| **a-1** | **ApplicationId（应用包名）与应用名称** | • 正式包 (`applicationId`): `com.app.msx`<br>• 测试包 (`testAppId`): `com.aiden`<br>• GooglePlay 字符串常量: `com.jucoin.app`<br>• 应用名 (`app_name`): `MSX_New` | • `android/config.gradle`（第 18-20 行）<br>• `android/app/build.gradle.kts`（第 364 行）<br>• `lib/msx_common/msx_constants/msx_str_constants.dart`（第 4 行） | 1. 修改 `android/config.gradle` 中的 `applicationId`、`testAppId` 和 `app_name`；<br>2. 检查 `android/app/build.gradle.kts` 第 364 行 `JuProGp` flavor 中写死的 `"MSX_New"`，改为读取配置或自有应用名；<br>3. *注：`android/app/build.gradle.kts` 第 100 行的 `namespace = "com.app.cv"` 对应 Kotlin 源码目录结构，只改上架 `applicationId` 即可，无需改动 `namespace`，以免引发大量原生包名重构。* |
| **a-2** | **Android 签名证书 (Keystore)** | `storeFile=keystore/msx.jks`<br>`keyAlias=MSXCoin` | • `android/key.properties.example`<br>• `android/key.properties`（本地创建）<br>• `android/app/build.gradle.kts`（第 225-244 行） | 1. 使用 `keytool -genkeypair -v -keystore yourbrand.jks -keyalg RSA -keysize 2048 -validity 36500 -alias youralias` 生成全新的正式签名证书；<br>2. 将新证书放入 `android/keystore/`，更新 `android/key.properties` 及 CI 环境变量（`MSX_ANDROID_KEYSTORE_PATH` 等）；<br>3. **妥善备份 `.jks` 文件与密码**，一旦上架 Google Play 丢失将无法更新。 |
| **a-3** | **Android 桌面图标与推送小图标** | `@mipmap/ic_launcher`<br>`@drawable/mtpush_notification_icon` | • `android/app/src/main/res/mipmap-*/`<br>• `android/app/src/main/res/drawable*/mtpush_notification_icon.*` | 1. 使用 Android Studio -> **Image Asset Studio** 生成全套自适应图标（Adaptive Icons）替换 `mipmap-*`；<br>2. 替换状态栏通知纯白透明背景图标 `mtpush_notification_icon`。 |
| **a-4** | **Android DeepLink / App Links 协议与域名** | • Host: `app.com`<br>• Scheme: `msxpro` | • `android/app/src/main/AndroidManifest.xml`（第 192-238 行）<br>• `android/app/src/main/java/com/app/cv/util/UriUtils.kt`（第 18-60 行） | 1. 将 `AndroidManifest.xml` 中第 196、204 行的 `android:host="app.com"` 改为自有官网域名，并在官网部署 `/.well-known/assetlinks.json`（填入新签名证书的 SHA-256 指纹）；<br>2. 替换第 226~235 行的自定义 `android:scheme` 并同步更新 `UriUtils.kt`。 |
| **a-5** | **Firebase Android 配置文件** | `project_id: jucoincom`<br>`package_name: com.app.msx` | `android/app/google-services.json` | 在自建 Firebase 项目中添加新 `applicationId`（以及测试包 `testAppId`），填入新 Keystore 的 **SHA-1 与 SHA-256 证书指纹**（Google 登录必须校验 SHA-1），下载新的 `google-services.json` 覆盖。 |
| **a-6** | **国内安卓厂商推送参数（可选）** | 魅族 / 小米 / OPPO / VIVO / 荣耀 渠道 AppID & AppKey | `android/config.gradle`（第 23-48 行，`pushConfigDebug` 与 `pushConfigRelease`） | 若需国内厂商通道，替换为自有厂商开放平台申请的 `APPID` / `APPKEY`；若仅上线 Google Play 海外市场，可将这些字段清空或移除对应厂商插件依赖。 |
| **a-7** | **顶象风控 Android AppId** | `a6b7ec2ee...` | `android/app/src/main/java/com/app/cv/sdks/risk/JcRiskSdk.kt`（第 16 行） | 替换第 16 行的 `APPID` 常量（与 iOS 端顶象风控保持同一套后台账号配置）。 |

---

### 2.3 Flutter 跨平台通用配置修改（iOS & Android 共用）

| 序号 | 修改项 | 当前外包/旧配置值 | 所在文件路径与位置 | 改造操作说明 |
| :---: | :--- | :--- | :--- | :--- |
| **c-1** | **服务端 API / WebSocket / H5 生产与测试域名** | `test.msxzcun.click`<br>`demo.msxzcun.click`<br>`pre.msxzcun.click` | `lib/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_env.dart`（第 10-74 行） | **最关键项**：当前文件中 `MSXLineSwitchEnv.prod` 仍临时指向 `pre.msxzcun.click`。上线前必须将 `prod` 的 `networkLineListUrls`（动态线路 JSON 地址）和 `defalutLineList`（兜底主域名、现货/合约/链上 WS、H5 地址）全部替换为**自有生产环境域名**。 |
| **c-2** | **Intercom 客服与 EngageLab 推送密钥** | • `intercomTestAppId` / `intercomProductionAppId`<br>• `mtpushAppKey` | `lib/msx_untils/msx_intercom_config.dart`（第 12-28 行） | **双端唯一配置源**：Android Gradle 构建与 iOS `pod install`（通过 `scripts/generate_push_config.rb`）均自动解析此 Dart 文件生成原生配置。只需在此文件中替换为自有的 Intercom 与 EngageLab 参数，然后重新执行 `pod install` 和 Android 构建即可。 |
| **c-3** | **多语言品牌文案与官网/邮箱占位符** | `MSX` / `www.msx.tech` / `support@msx.tech` / `MSXCard` / `MSXPay` | • `lokalise.sh`（第 13-68 行）<br>• `lib/main.dart`（第 320-330 行）<br>• `lib/l10n/*.arb` | 1. 若使用自有 Lokalise，替换 `lokalise.sh` 和 `lib/main.dart` 中的 `projectId` 与 `token`；<br>2. 修改 `lokalise.sh` 中 `replace_placeholders()` 函数的品牌名称、官网域名、客服邮箱，并在 `lib/l10n/*.arb` 中全局替换品牌词后执行 `sh tool/ensure_l10n_generated.sh --force` 重新生成本地化代码。 |
| **c-4** | **App 内置 Logo、启动页动画与品牌图片素材** | MSX 品牌 Logo 及深浅色切图 | • `lib/main.dart`（第 430-454 行）<br>• `assets/msxImage/`、`assets/images/logo/` | 1. 替换 `assets/msxImage/msx_user_app_logo_name_dark.png` 等品牌 Logo 素材；<br>2. **注意**：`lib/main.dart` 第 432 行有明确注释说明——换成新素材后需移除针对旧图不对称留白的 `Positioned(left: -4, top: -3)` 裁剪补偿。 |
| **c-5** | **业务功能模块开关配置** | 控制合约、跟单、C2C、Web3钱包、理财、股票等模块显隐 | `assets/msxImage/msx_config_app_config.json` | 修改 `"app_name"` 为自有品牌名，并根据贵司首期上线范围调整 `hideFutures`、`hideWeb3Wallet`、`hideC2C` 等布尔开关。 |
| **c-6** | **Zendesk 帮助中心、协议与外部链接域名** | `msx.zendesk.com`、`jcwork.zendesk.com`、`support.jucoin.blog`、`storage.jucoin.online` | • `lib/msx_untils/msx_help_center.dart`<br>• `lib/msx_common/msx_app_info_manager.dart`（第 72 行）<br>• 详见 `docs/硬编码域名地址盘点.md` | 对照《硬编码域名地址盘点》，将用户协议、隐私政策、帮助中心文章、币种图标 CDN 地址替换为自有域名与文章 ID。**特别是隐私政策与服务条款链接，应用商店审核必查，且页面内显示的品牌名必须与提审 App 名称一致。** |
| **c-7** | **Adjust 归因 Token 与事件码** | `jcAdjustToken` / `juCoinAdjustToken` 及各事件码 | `lib/msx_adjust/msx_AdjustManager.dart`（第 37-196 行） | 填入自有 Adjust 账号的 `appToken` 以及在 Adjust 后台新建的各业务事件 Token。 |
| **c-8** | **内部路由 Scheme 校验白名单** | `msxpro` | `lib/msx_router/msx_route_scheme.dart`（第 1-15 行） | 与 iOS `Info.plist`、Android `AndroidManifest.xml` 保持一致，更新 Dart 侧允许接收的内部路由 Scheme 集合。 |
| **c-9** | **Web3 WalletConnect 配置（若开启 Web3 钱包）** | `reownProjectId = 'ff00a59f...'`<br>`name: 'Ju MSXWallet'` | `lib/msx_web3_wallet/msx_service/msx_wallet_connect_service.dart`（第 183-196 行） | 替换为自有的 Reown `projectId`、钱包名称、官网 URL、图标 URL 及 Redirect Scheme。 |
| **c-10** | **CI / 打包飞书通知脚本 Webhook（构建安全）** | 外包团队或原团队的飞书通知配置 | • `scripts/notify_lark_card.sh`<br>• `ios_build_jenkins.sh` | 移除或替换构建脚本中的飞书通知机器人 Webhook 与第三方下载页地址，避免本地打包时将构建消息发送到原团队群聊。 |

---

## 第三部分：双端商店提审特别注意事项（避坑指南）

> **注意**：金融、数字货币、跨境汇款/卡业务（XCard / Global Transfer）属于苹果 App Store 与谷歌 Google Play 的**高风险严审类目**，提审前务必核对以下合规项（详细审查项可参阅项目内 `docs/21-苹果与安卓应用商店审核风险清单.md`）：

1. **打包环境与 DevTool 开关（双端必查）**
   - 提审包必须指向**线上生产环境（`MSXEnv=prd`）**，且必须关闭调试工具（`ENABLE_DEVTOOL=false`、`MSX_PACKAGE_PURPOSE=store`），绝对不能在提审包中露出悬浮调试按钮或摇一摇切环境弹窗。
   - **版本号同步**：每次提审需同时修改 `pubspec.yaml` 的 `version`（iOS 读取）与 `android/config.gradle` 的 `versionName`（Android 读取）。

2. **iOS App Store 专属审核要点**
   - **账号删除功能**：App 内必须提供可正常访问的「注销/删除账号」入口（苹果强制要求）。
   - **测试审核账号**：必须在 App Store Connect 审核备注中提供**免真机短信验证码（或固定测试验证码）、已完成基础配置的测试账号密码**，并确保审核期间生产环境接口稳定。
   - **金融资质与地区限制**：涉及数字资产交易或预付卡（XCard）业务，需确保持有上架目标国家/地区的合规牌照；若无中国大陆、美国等严监管地区牌照，务必在 App Store Connect 销售范围中**取消勾选受限国家/地区**。
   - **隐私清单（`PrivacyInfo.xcprivacy`）**：项目已包含 `ios/MSX/PrivacyInfo.xcprivacy`，需要在 App Store Connect 后台如实填写对应的「App 隐私（数据收集）」问卷。

3. **Android Google Play 专属审核要点**
   - **新应用必须上传 `.aab`（Android App Bundle）**：Google Play 要求所有新上架应用使用 `.aab` 格式（`fvm flutter build appbundle --release --flavor JuPro ...`），而不是 `.apk`（`.apk` 仅用于官网直装或国内商店）。
   - **敏感权限清理**：`android/app/src/main/AndroidManifest.xml` 中目前声明了 `REQUEST_INSTALL_PACKAGES`（应用内安装 APK 权限）。**上架 Google Play 的包（`JuProGp`）必须移除该权限**，否则会被 Google Play 机器审核直接拒审（仅官网自更新渠道包可保留该权限）。
   - **数据安全表单与金融声明**：需在 Play Console 完成「数据安全（Data safety）」披露及「加密货币交易所/软件钱包」金融合规声明。
