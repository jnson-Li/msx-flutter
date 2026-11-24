# iOS 隐私清单与商店申报

核对日期：2026-10-16。

## 当前状态

- 已新增主应用 `ios/MSX/PrivacyInfo.xcprivacy`，并加入 MSX target 的 Copy Bundle Resources。
- 用户已确认 Adjust／神策仅用于常规埋点统计。本次按仅限本产品的分析用途处理，不用于跨公司 App／网站广告追踪。
- 清单保留 Required Reason API，补充 `NSPrivacyTracking=false`、空追踪域列表及 12 类已识别数据的用途、身份关联和不追踪声明。
- 本文提供 App Store Connect 填写项及审核说明，可据此填写；尚未登录或提交商店，不能视为已经发布隐私标签。
- iOS 代码已关闭 Adjust IDFA、AdServices、SKAN 和广告成本归因，初始化前禁用合作伙伴共享并清除旧合作伙伴参数。保留第一方统计回调、设备／账户关联及产品事件。
- Firebase Analytics 已通过 FlutterFire Pod 配置切换为 `WithoutAdIdSupport`，并关闭默认个性化广告信号。没有升级 Firebase 版本。
- 没有新增神策初始化；现有 Flutter 启动代码中的神策初始化仍被注释。若后续启用，必须继续仅用于第一方分析，不添加广告追踪模块。

## 商店中如何填写（常规统计口径）

| 商店问题 | 本次填写口径 |
| --- | --- |
| App 是否收集数据 | 是。产品分析、账户业务、客服和诊断使用的数据不能填成“未收集数据” |
| 数据是否用于追踪用户 | 否。这里的追踪指 Apple 定义的跨公司 App／网站广告追踪或数据经纪共享，不是普通埋点事件 |
| 用户 ID、设备 ID、产品交互的用途 | 分析；用户 ID／设备 ID 还用于账户与 App 功能 |
| 统计是否关联用户 | 是。仍存在设备标识、账户标识及加密用户 ID 的统计回调；加密／哈希不等于不可关联 |
| 广告或营销用途 | 当前统计不选择“第三方广告”或“开发者广告／营销”，不选择“广告数据” |
| 仅因统计是否需要 ATT 弹窗 | 不需要新增。前提是实际运行及供应商后台继续遵守本次不追踪用途，不得以此绕过其他追踪的授权要求 |

### 可用于审核说明的文本

中文：MSX 使用 Adjust、神策相关统计能力及 Firebase 进行本产品使用情况分析和稳定性诊断。统计数据可能与本产品的账户或设备标识关联，仅用于产品分析和 App 功能，不用于跨公司 App 或网站的定向广告追踪，也不提供给数据经纪商。iOS 已关闭 Adjust 的 IDFA 读取和广告合作伙伴共享，并使用不含广告标识支持的 Firebase Analytics 变体。

English: MSX uses analytics and diagnostics services to understand usage of this product and improve reliability. Analytics data may be linked to an account or device within MSX. It is used for analytics and app functionality, not for targeted advertising across other companies' apps or websites or sharing with data brokers. On iOS, Adjust IDFA collection and advertising partner sharing are disabled, and Firebase Analytics uses the variant without advertising ID support.

上述文字基于用户确认的用途与本次客户端配置。发布前还须在供应商控制台落实相同限制：不连接广告受众／再营销功能，不把回调发给广告平台或数据经纪商，不让供应商将这些数据用于其他客户的广告；第一方回调应只到本产品受控服务。

## 清单中的数据收集声明

所有下列类型均声明“关联用户：是；用于追踪：否”。保守地保留身份关联，避免把可通过账户／设备重新关联的数据误填为匿名数据。

| 数据类型 | 用途 | 代码依据 |
| --- | --- | --- |
| 姓名／昵称、邮箱、手机号 | App 功能 | 账户登录、注册和客服资料 |
| 用户 ID、设备 ID | App 功能、分析 | 登录账户、Adjust ID／IDFV、神策 distinct ID、加密账户回调 |
| 产品交互 | 分析 | 页面和业务事件埋点 |
| 其他财务信息 | App 功能 | 资产、订单、仓位及充值提现 |
| 照片／视频、其他用户内容 | App 功能 | 身份验证、安全验证资料上传等功能 |
| 客户支持 | App 功能 | Intercom 客服会话 |
| 崩溃数据、性能数据 | App 功能、分析 | `main.dart` 正式环境 Crashlytics 收集及 Firebase Performance |

本次未依据权限名称臆测生物识别模板、精确位置或支付卡信息的采集。下面的业务核对表中，这些项目仍需按正式发行功能与实际数据处理补充，不能把本次“统计用途已确认”推广为所有供应商处理方式均已核验。

## 审核差异展示的修改

| 场景 | 修改前 | 修改后 |
| --- | --- | --- |
| 自定义首页入口 | iOS 审核状态下排除 NFT、ID 41 和 42，上线后可能恢复 | iOS 所有版本固定排除这些入口，保留原有最多 9 项逻辑；Android 不变 |
| 全部首页入口 | iOS 审核状态下过滤分组内相同入口 | iOS 所有版本固定执行相同过滤，保留分组结构；Android 不变 |
| 首次安装、更新、缓存或后端审核状态 | 可影响 Flutter 的审核状态结果 | Flutter 在 iOS 固定返回 true，Android 固定返回 false |
| 原生桥接 `appIsAuditing` | 读取原生审核状态 | iOS 原生 `isAuditing` 固定为 true，与 Flutter 一致 |
| 首页版本服务的审核过滤辅助方法 | 由动态审核状态决定是否执行过滤 | iOS 固定执行过滤（通用方法保留自定义回调优先级）；Android 返回原数据 |

后端 `version-stats` 请求和历史状态写入暂时保留，但不能切换上述客户端固定规则。不需要修改接口参数或后端协议。服务端本身是否按版本或审核状态下发不同列表，仍需要后端核对；客户端变更不能保证服务端数据一致。

按用户最终确认，本次停用的是动态切换，iOS 默认并始终按审核中处理。被过滤的入口不会在审核完成或升级后自动恢复。正常地区、资质、登录及权限规则继续由原业务链路负责；入口过滤不等于删除路由或禁止直接访问对应业务。

## 主应用 Required Reason API

| 类别 | 批准理由 | 项目用途及依据 |
| --- | --- | --- |
| `NSPrivacyAccessedAPICategoryUserDefaults` | `CA92.1` | `ios/MSX/XCXCXCMCommon/CVAppInfo.swift` 等读取、写入应用自身的设置；不据此声明跨 App 偏好访问 |
| `NSPrivacyAccessedAPICategoryFileTimestamp` | `C617.1` | `lib/msx_tracker/msx_log_file_store.dart` 读取本应用日志文件 `stat.modified` 和大小以清理归档；`msx_user_tracker.dart` 使用应用 Documents 目录 |

不根据库名猜测磁盘空间、开机时间或键盘 API 用途。第三方 SDK 必须携带自身有效的声明；本文件不是替代所有 SDK 清单的通用兜底。

参考：[Apple Required Reason API](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)、[TN3183](https://developer.apple.com/documentation/technotes/tn3183-adding-required-reason-api-entries-to-your-privacy-manifest)。

## App Store Connect 数据类型草稿

下表是按代码能力整理的核对表。是否构成 Apple 定义的“收集”，还需确认数据是否离开设备、保留时间及供应商实际处理方式；权限声明或读取能力本身不等于收集。最终标签须覆盖第一方和第三方。

| 数据类型候选 | 源码依据／场景 | 用途候选 | 关联身份 | 追踪及待确认事项 |
| --- | --- | --- | --- | --- |
| 邮箱、用户 ID、姓名／昵称 | `msx_untils/msx_intercom_profile.dart`、`msx_intercom_service.dart` 的用户资料与客服初始化 | App 功能 | 客服登录资料与账户关联 | 核对 Intercom 留存及共享；不能从客户端排除其他用途 |
| 手机号码 | 手机登录、注册和账号安全验证 | App 功能 | 通常与账户关联 | 后端确认采集、留存与营销用途 |
| 其他财务信息 | 资产余额、订单、仓位、充值提现 | App 功能 | 私有账户业务关联 | 后端确认保留的数据种类；金融服务不能直接套用可选披露豁免 |
| 支付信息 | 法币交易、收款方式、银行账户等可用业务 | App 功能 | 待核对发行版本的实际入口 | 仅由外部支付页处理且 App／运营方不可访问的数据，需要按实际链路判断 |
| 照片／视频、其他用户内容 | `msx_apis/msx_identity_verification/msx_identity_verification_repository.dart` 和安全验证文件上传 | App 功能、安全验证 | 通常与验证账户关联 | 核对证件、视频、实际留存和删除；不是只申报“相机权限” |
| 敏感信息 | 如 KYC 服务提取／保留生物识别特征 | App 功能、风控 | 待确认 | 仅有相机或 Face ID 权限不能证明收集生物识别信息；需 KYC／风控供应商确认 |
| 客户支持 | Intercom 会话、附件 | App 功能 | 登录客服可能关联账户 | 核对会话留存、附件内容和第三方处理 |
| 设备 ID、用户 ID | `msx_adjust/msx_AdjustManager.dart` 保留 IDFV／Adjust ID 和神策 distinct ID 第一方回调，iOS 不再读取 IDFA 或添加合作伙伴参数 | 分析、App 功能 | 按关联设备／账户申报 | 用户已确认常规统计、不追踪；后台必须保持相同用途 |
| 产品交互 | Adjust 事件、`msx_tracker` 埋点 | 分析 | 按关联用户申报 | 不用于广告；供应商及后端负责按隐私政策落实留存和删除 |
| 崩溃、性能及其他诊断 | Firebase Crashlytics／Performance，以及日志功能 | 分析、App 功能 | 崩溃／性能按关联用户保守申报 | `main.dart` 非 Debug 启用 Crashlytics；额外日志中的其他诊断类型仍按实际上传字段核对 |
| 粗略／精确位置 | KYC 定位权限、IP 地区及风控能力 | 安全、App 功能 | 待确认 | 区分本地定位读取、IP 推断与实际上传；不能仅按 Info.plist 勾选精确位置 |

正式填写前应逐项确认：是否收集、所有用途、是否关联用户、是否用于追踪。以上“候选”不能全部机械勾选，也不能全部机械选择否。

参考：[App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)、[ATT 与数据使用](https://developer.apple.com/app-store/user-privacy-and-data-use/)、[TN3184](https://developer.apple.com/documentation/technotes/tn3184-adding-data-collection-details-to-your-privacy-manifest)。

## 第三方 SDK 清单核查结果及限制

历史本机 `ios/Pods` 扫描中，Adjust、Intercom、SensorsAnalyticsSDK、MTPush 目录存在 `.xcprivacy`。当前客服依赖以仓库锁文件为准，正式包内的隐私清单仍需核对最终归档。

在 FirebaseAnalytics、FirebaseCrashlytics、GoogleAppMeasurement、MMKV、MMKVCore 各自目录未找到 `.xcprivacy`；当前锁定版本包括 Firebase 10.9.0、MMKV 1.3.17。需要检查最终归档及供应商要求，必要时升级相应 Flutter 插件与原生 SDK，不能伪造第三方声明或直接修改 Pods。此次未升级依赖。

### MMKV 锁定版本的打包清单

当前项目为 `MMKV 1.3.17`、`MMKVCore 1.3.17` 和 `mmkv_ios 1.0.10` 维护一份客户端集成清单。CocoaPods 安装时将清单加入这三个 framework 的资源阶段。更换 MMKV 版本时，按新版本的实现和随包清单重新核对。

这三个组件负责本地存储和 Flutter 桥接。锁定版本的 `stat` 和 `fstat` 调用位于 `#ifndef MMKV_APPLE`。Apple 分支使用 `NSFileManager` 创建目录、通过 `lseek` 获取文件大小，文件属性读取用于 `NSFileProtectionKey`。已对照 Apple 的必需理由 API 列表与腾讯 MMKV 2.4.3 的官方清单，当前组件保留空的必需理由 API 数组。应用存入或读取 MMKV 的业务数据按实际业务用途申报。[MMKV 1.3.17 源码](https://github.com/Tencent/MMKV/blob/v1.3.17/Core/MemoryFile.cpp) · [MMKV 2.4.3 官方清单](https://github.com/Tencent/MMKV/blob/v2.4.3/iOS/MMKV/MMKV/Resources/PrivacyInfo.xcprivacy) · [Apple 必需理由 API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)

`ios_store` 在导出后、打开产物或上传 TestFlight 前自动核验这三个 framework 根目录的 `PrivacyInfo.xcprivacy`。也可用 `python3 scripts/check_store_ipa_privacy.py <IPA路径>` 复查已有文件。正式提审前仍需生成 Xcode Privacy Report 核对主应用和第三方 SDK 的汇总结果。

## 验证与发布边界

- 已执行主应用清单及 Xcode 工程 `plutil -lint`、工程资源引用检查、受影响 Dart 文件静态分析和 Swift 语法解析；实际结果见下方记录。
- 尚未进行真机回归、Release 归档、Xcode Privacy Report 或 App Store Connect 上传校验。
- 本次未新增或执行单测；固定审核中入口展示及统计初始化的运行回归仍未覆盖。需覆盖首次安装、旧审核缓存、登录／未登录、入口编辑、版本切换、设备标识初始化失败及产品事件上报。
- 常规统计用途已由用户确认；SDK 控制台、其他业务的条件数据类型、数据留存和实际商店标签仍需在发布环节核对。

### 本次统计实现的前后变化

| 场景 | 修改前 | 修改后（iOS） |
| --- | --- | --- |
| Adjust 标识 | 主动读取 IDFA，SDK 未关闭 IDFA | 不再读取 IDFA，SDK 禁用 IDFA；保留统计设备标识 |
| 广告归因 | 成本归因开启，其他广告能力使用 SDK 默认值 | 成本、AdServices、SKAN 归因关闭 |
| 神策标识 | 同时添加 Adjust 第一方回调和合作伙伴参数 | 保留第一方回调；清除旧合作伙伴参数，禁用合作伙伴共享 |
| SDK 初始化 | 获取设备标识先于 SDK 初始化，异步异常未被正确等待捕获 | SDK 初始化后等待标识获取，失败只记录异常类型 |
| 排障事件 | 包含完整用户 ID、加密标识或完整密钥内容 | 只记录是否存在、长度和异常类型；正常加密用户标识回调继续保留 |
| Firebase | Analytics／AdIdSupport 变体 | Analytics／WithoutAdIdSupport 变体；默认禁用个性化广告信号 |

Android 广告标识读取和合作伙伴参数保持原配置；该平台的标签需独立核对。本次公共排障日志脱敏和设备标识初始化顺序调整也作用于 Android。常规统计回调字段名及后端请求参数未变；iOS 广告合作伙伴数据不再发送。

### 实际检查记录

- `plutil -lint ios/MSX/PrivacyInfo.xcprivacy ios/MSX.xcodeproj/project.pbxproj`：通过。
- 解析 Xcode 工程资源阶段：MSX target 引用 `PrivacyInfo.xcprivacy` 一次，文件位于 MSX group；未仅创建一个不参与打包的文件。
- `xcrun swiftc -frontend -parse ios/MSX/XCXCXCMCommon/CVAppInfo.swift`：通过；这只检查语法，不等于完整原生构建通过。
- `fvm dart analyze lib/msx_common/msx_app_version_manager.dart lib/msx_home/msx_home_vajra_edit_page.dart lib/msx_home/msx_new/msx_service/msx_home_version_service.dart`：没有 error，仍有入口编辑页原有的 1 个 warning、6 个 info（未引用方法、旧导航组件、空 catch 和其他保存流程的生命周期提示等），因此 analyzer 退出码为 2，不能写成“全量无问题”。
- `git diff --check`：通过。
- `pod install --no-repo-update`：成功；锁文件已切换 Firebase Analytics 和 GoogleAppMeasurement 的 WithoutAdIdSupport 变体，版本仍为 10.9.0。安装提示原项目使用自定义 xcconfig，以及 Crashlytics 插件找不到旧 Runner.xcodeproj 路径；不将依赖安装成功视为正式包构建成功。
- `fvm dart analyze lib/msx_adjust/msx_AdjustManager.dart`：无 error／warning，原有 14 个 info；未进行该文件全文件格式化。

统计配置依据：[Adjust 隐私功能](https://dev.adjust.com/en/sdk/flutter/features/privacy/)、[Firebase 数据收集与使用配置](https://firebase.google.com/docs/analytics/ios/configure-data-collection)、[Apple 追踪定义](https://developer.apple.com/app-store/user-privacy-and-data-use/)。

锁定的 MMKV Core 1.3.17 使用 stat / fstat 读取 App 沙盒内数据库文件的元数据和大小，组件清单声明 FileTimestamp（C617.1）。该路径未发现查询卷容量的 API 调用。
