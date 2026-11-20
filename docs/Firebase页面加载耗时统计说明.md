# Firebase 页面加载耗时统计

## 范围与口径

按确认的口径统计 Flutter 首帧和 WebView 主文档加载。此前只有原生自动性能监控，不能在 Firebase 中按 Flutter 业务页面查看加载时间；现在通过自定义 Trace 上报。最初接入未升级 SDK，后续依赖升级见文末记录。

| 类型 | 开始 | 结束 | 示例 Trace |
| --- | --- | --- | --- |
| GoRouter 页面 | observer 收到 push/replace | 当前页面第一个 Flutter 绘制帧结束 | `page_frame_home` |
| 主底部 Tab | 实际激活后创建/更新计时组件 | 激活后的首个绘制帧结束 | `page_frame_main_trade` |
| 直接 Material 导航 | 构建页面中的计时组件 | 首个绘制帧结束 | `page_frame_widget_MSXAboutJCPage` |
| 通用 WebView | 发起实际主文档导航/收到开始回调 | 收到该主文档完成回调 | `page_web_preipo` |
| WebGame | WebView 开始主文档导航 | 主文档完成回调 | `page_web_game`（路径 `/game`） |

首帧不等待业务接口、图片或行情完成，也不代表转场动画结束。WebView 完成不代表 React/Vue 的核心数据可用；SPA 内部切页、iframe、验证码弹层以及外部浏览器不作为新的业务页面加载。页面 Trace 本身不包含接口耗时；启动 config.json 的独立网络监控见文末。

自动路由计时只覆盖实际 push/replace，不将 pop 返回旧页面算作重新加载。主 Tab 预建、同一激活状态下重建不重复采集；重新激活会生成新样本。Tab 内部切换若没有单独导航，不生成独立 Trace。

现有直接 `MaterialPageRoute` 入口统一使用子类封装，保留 builder 调用、返回结果、转场和缓存参数。Widget 类名仅用于这些未注册路由的页面；若未来启用 Dart 混淆，这些类名可能随构建变化，固定 GoRouter 路径和主 Tab 名不受影响。

## 页面标识与数据边界

- GoRouter 使用路由表中的静态路径模板，例如 `/orders/:id`，不使用实际 ID、query、extra 或页面标题。
- 通用 WebView 与 WebGame 统一按脱敏后的 URL 路径分组。语言前缀和 hash 路由的静态结构参与区分；不再将所有详情归入单个 Pre-IPO 分类或把全部 WebGame 合并为一个容器标识。
- WebView 使用完整路由模板及容器入口业务名兜底。名人持仓、社区帖子、Pre-IPO 和麦点文章保留模板内已知位置的公开数字编号。其他动态位置使用 `:id`，未知路由使用固定分类。详细规则及历史数据边界见下文。
- 不上传完整 URL、host、查询参数、fragment 参数、Cookie、Token、用户 ID、账户、订单数据或远程 document.title。URL 只在容器内用于匹配当前导航回调。
- SDK 异常只记录异常类型，不能影响页面导航或加载行为。

## 结果与释放

每次加载独立计时，Trace 最多完成一次。重定向保持同一计时；显式重新加载结束旧计时后重新开始。旧 URL 的完成/错误回调不结束当前文档；同一 URL 的旧回调无法仅凭 URL 绝对区分，这是平台回调信息的限制。

每条 Trace 包含以下属性：

| 属性 | 内容 |
| --- | --- |
| `page` | 自定义属性，非后台列表的点位名称。Flutter 为静态路由；WebView 为不超过 100 字符的脱敏路径，当前代码仍保留语言信息 |
| `kind` | `frame` 或 `web` |
| `outcome` | `success`、`error`、`cancelled`、`timeout`、`background` |
| `build_mode` | `debug`、`profile`、`release` |
| `app_env` | Trace 开始时实际生效的 `develop`、`test`、`pre`、`prd` |

自定义耗时指标统一以毫秒（ms）上报，名称使用 `_ms` 后缀。小于 1ms 的部分舍去，因此不足 1ms 记为 0；Firebase 原生 Duration 仍为 SDK 的起止时间，由控制台显示单位。另有 `load_time_ms` 指标，记录客户端同步起止点的整数毫秒数，避免异步 SDK 通道等待影响实际加载口径。

主文档网络/HTTP 失败标记为 error，子资源错误不结束页面计时。通用 WebView 的 HTTP 回调没有主框架标记，只匹配当前主文档 URL。iOS 通用 WebView 的 -999 导航取消不按加载失败统计。页面提前退出、替换、重试、进入后台或超过 60 秒时结束相应在途 Trace，释放 Timer 和原生 Trace；迟到回调不会改写已完成结果。

Debug 允许采集，iOS Profile 不采集，Release/Release-Store 允许采集；继续服从 SDK 原生采集开关，不调用强制开启。环境标记只添加到本模块创建的页面/WebView 自定义 Trace，不修改 Firebase SDK 自动生成的 Trace。测试使用注入实现，不连接 Firebase 或外部网络。

## 后台查看与验收

1. 安装包含此次改动的 Debug 或 Release 包。FIR 是分发渠道，应确认包来自 Release 路径；普通 iOS Profile 打包不会产生数据。
2. 冷启动，打开几个 Flutter 页面，切换主 Tab，再打开福利中心或 Pre-IPO 等 WebView。
3. Firebase 中选择正确应用，进入「性能 → 自定义跟踪记录」，搜索 `page_frame_` 或 `page_web_`。
4. 选择一条 Trace 查看耗时分布；按 `outcome=success` 过滤后比较正常加载时间，避免取消、后台和超时样本影响判断。需要精确客户端边界时查看 `load_time_ms`，数值直接表示毫秒。
5. 按 `build_mode` 和 `app_env` 区分调试构建与业务接口环境。环境切换前已经开始的 Trace 保留原环境，之后的新 Trace 使用新环境；标记不改变已配置的开发/正式 Firebase 项目选择。
6. 分别验证失败、重试、退出、前后台切换，再按 App 版本、系统和设备分析。

SDK 会批量上报并受采样与限流影响，不能把样本数当作全部访问次数。本次已完成本地隔离验证，未进行真机 Firebase 上传或控制台验收，不能据此声称线上数据已到达。

## 实现与本地验证

- `lib/msx_performance/`：SDK 适配、独立计时与结果收敛、路由 observer、主 Tab 首帧组件、直接导航封装、WebView 静态路径段脱敏及导航计时。
- `main.dart` 在 Firebase 初始化后注册应用生命周期观察者。
- 全局 GoRouter 注册静态页面标识及 observer；主 Tab 按实际激活状态接入；两个 WebView 容器在各自回调及释放位置接入。

已运行：

```bash
fvm flutter test --no-pub --reporter expanded test/msx_performance test/msx_biz/msx_web_game/web_game_page_controller_test.dart test/msx_single_webview/msx_webview_session_boundary_test.dart test/msx_single_webview/msx_webview_login_lifecycle_test.dart test/msx_router/msx_initial_route_regression_test.dart
```

上述综合定向回归 54 项通过；补充主文档 HTTP 回调测试后，又定向运行 `test/msx_performance/msx_webview_performance_integration_test.dart`，3 项通过（其中 1 项新增、2 项复验），合计 55 项不同测试通过。覆盖实际 GoRouter 导航、直接导航返回值与构造次数、Tab 激活/重建、真实通用 WebView 控制器回调、WebGame 控制器生命周期，以及 SDK 异常、异步 start/stop、失败、超时、前后台、退出、重试、重定向和命名数据边界。既有 WebView 登录/退出和会话边界回归通过。

所有修改及新增 Dart 文件均执行定向 `fvm dart analyze`：无 error；既有文件仍有 98 条 warning/info，命令退出码为 2。与 HEAD 同目录临时副本的诊断对照没有发现新增告警；新增性能模块和测试单独分析无问题。未为此运行全量单测，未生成或上传新的 IPA/AAB。


## Debug 采集策略调整

按要求移除 Debug 包的 Performance 停用限制：Dart 页面 Trace 不再按 kDebugMode 拦截；Android Debug Manifest 删除全局停用项；iOS Debug 的 MSX_FIREBASE_PERFORMANCE_DEACTIVATED 改为 NO。iOS Profile 仍保持原有停用配置。Crashlytics 保持 Debug 默认关闭，并补充 Android Debug Manifest 与 iOS Debug plist 的原生启动默认配置；Dart 初始化后继续显式设置关闭，Debug 的框架/异步错误上报拦截保持原逻辑。

原生 Manifest/plist 的配置需要重新构建并启动 App，热重载不能更新。修改后 Debug 包可产生自动性能指标及页面加载 Trace，但后台实际显示仍取决于运行、网络和 SDK 上报结果。

本次策略调整验证：`RUN_IOS_NATIVE_PERFORMANCE_TESTS=1 fvm flutter test --no-pub --reporter expanded test/tool/android_firebase_performance_test.dart test/tool/ios_firebase_performance_test.dart test/msx_performance`，35 项通过（包含 4 项显式启用的 Foundation 原生配置读取验证，无跳过）。本次修改的 Dart 文件分析无问题；Android XML、iOS plist/工程语法和 diff 检查通过。尚未进行真机上传验收。


## 环境标记与 Crashlytics 默认策略验证

新增 `MSXFirebaseTraceContext`，从当前构建模式与实际 `jcEnv` 创建快照。每条页面/WebView Trace 使用五个属性（page、kind、outcome、build_mode、app_env），符合当前 Firebase Performance SDK 的五属性上限。Debug 保留 Performance；Crashlytics 在 Debug 的原生启动默认值与 Dart 初始化设置均为关闭，Profile/Release 保留原有 Crashlytics 开启策略。

已运行 `RUN_IOS_NATIVE_PERFORMANCE_TESTS=1 fvm flutter test --no-pub --reporter expanded test/tool/android_firebase_performance_test.dart test/tool/ios_firebase_performance_test.dart test/msx_performance`：53 项通过，无跳过。覆盖三种构建模式×四种业务环境的标签、Flutter/WebView、加载中切环境、Debug 性能可采集、各模式 Crashlytics 设置及 iOS Foundation 对四种配置的原生读取。实际测试使用假 Trace 和采集设置回调，不访问 Firebase 服务。相关 Dart 分析、Android XML、iOS plist/工程语法和 diff 检查通过；新增测试文件 75 行。尚未进行真机上传验收。


## 自定义耗时单位统一为毫秒

Flutter、主 Tab、直接导航及两类 WebView 共用的客户端耗时统一使用 `load_time_ms`；实际读取 Stopwatch.elapsedMilliseconds，不仅修改指标名。旧包产生的 `load_time_us` 历史数据不会改写，新包停止发送旧指标；看板应选择新指标，并按版本区分迁移前后的数据。环境标记和采集开关不因单位调整变化。

单位调整验证：`fvm flutter test --no-pub --reporter expanded test/msx_performance`，44 项通过；固定时钟验证 0、999、1000、1234567 微秒分别上报 0、0、1、1234 毫秒，且仅发送 `load_time_ms`。`fvm dart analyze lib/msx_performance test/msx_performance` 无问题，diff 检查通过。

## Firebase 依赖升级（2026-11-18）

保持 Flutter 3.38.10 / Dart 3.10.9，不改变页面计时口径、白名单、生命周期或上报字段。FlutterFire 固定为 Core 4.15.2、Analytics 12.6.1、Crashlytics 5.4.1、Performance 0.11.7；同步提交 pubspec.lock、Podfile.lock，以及 Flutter 自动生成的插件注册文件。

iOS 原生入口从 10.9.0 升为 12.19.3，实际安装 FirebaseCore 12.19.3、FirebaseAnalytics/Core 12.19.0、FirebaseCrashlytics 12.19.0、FirebasePerformance 12.19.0。保留 `$FirebaseAnalyticsWithoutAdIdSupport = true`，新版依赖使用 GoogleAppMeasurement/Core，不引入广告标识支持。12.19.3 是部分模块补丁，其他模块使用实际发布的 12.19.0，并非漏升级。

Android 最终 Play Release 依赖为 BoM 34.19.0、Analytics 23.2.0、Performance 22.0.6、Crashlytics 20.1.1；现有 FCM 直接依赖受 BoM 约束统一解析到 25.1.3。此 SDK 升级阶段未调整 Flutter、AGP、Kotlin 或 Firebase Gradle 插件版本；后续构建插件升级见文末。

保留 Debug Performance 采集和 Crashlytics 默认关闭；iOS Profile 继续停用 Performance，Release/Release-Store 继续允许采集。页面与 WebView 的 `load_time_ms`、`page`、`kind`、`outcome`、`build_mode`、`app_env` 保持不变。

实际验证：

- `fvm flutter pub get --no-example`：通过。CocoaPods 刷新 Specs 后定向更新 Firebase 及共享依赖，安装通过。
- `RUN_IOS_NATIVE_PERFORMANCE_TESTS=1 fvm flutter test --no-pub --reporter expanded test/msx_performance test/tool/android_firebase_performance_test.dart test/tool/ios_firebase_analytics_dependency_test.dart test/tool/ios_firebase_performance_test.dart test/tool/ios_firebase_config_test.dart`：73 项通过，无跳过。新增通道测试经过真实 SDK Trace 适配器和 Pigeon 编解码，在原生边界隔离上报，验证 Flutter/WebView 毫秒指标、五个属性、幂等结束、启动失败及 Debug Crashlytics 开关。
- `fvm dart analyze lib/msx_performance test/msx_performance test/tool/ios_firebase_analytics_dependency_test.dart test/tool/ios_firebase_performance_test.dart test/tool/android_firebase_performance_test.dart`：无问题。额外检查现有 Analytics 封装和 main.dart，无 API 错误；未修改的 Analytics 文件仍有 3 个既有 warning 和 8 个既有 info。
- `./gradlew :app:dependencies --configuration MSXProPlayReleaseRuntimeClasspath --console=plain`：通过，最终依赖版本如上。
- `fvm flutter build appbundle --flavor MSXProPlay --release --no-pub`：通过，生成 Play Release AAB。
- `fvm flutter build ios --release --flavor Store --no-codesign --no-pub`：通过，生成 iOS Store Release 真机架构 App；未签名，不是可直接分发的 IPA。

这些验证覆盖本地依赖、编译和隔离回归，不代表真机上报或 Firebase 控制台已验收。

### 升级后 Debug 模拟器的旧头文件冲突

Core 从 Objective-C 实现迁移为 Swift 后，旧构建目录可能残留 `firebase_core.framework/Headers/FLTFirebaseCorePlugin.h`。旧头文件中的父类为 `FLTFirebasePlugin`，新版 `firebase_core-Swift.h` 中同名类的父类为 `NSObject`，可能触发 different definitions / must be imported from module 错误。排查时已将残留头文件与缓存中的 Core 2.13.0 源文件逐字比对，确认一致。

不要直接修改 `GeneratedPluginRegistrant.m` 或插件缓存源码。关闭正在运行的编译，删除项目内可重新生成的 `build/ios/Debug-iphonesimulator/firebase_core` 目录，再针对实际模拟器执行 `fvm flutter run -d <模拟器ID> --debug`。这会重新生成新版框架，不修改依赖版本、无 IDFA 和采集策略。若需要清理整个 Flutter 构建缓存，可使用 `fvm flutter clean` 后重新执行 `fvm flutter pub get`。

本次单设备 Xcode 重编译未再次触发原模块错误，因此不将其记录为稳定复现。清理旧插件构建目录后，实际执行 `fvm flutter run -d 70570F81-AE96-4C6D-8CC7-B867A1B102F7 --debug --no-pub --no-resident --dart-define=MSXEnv=test --dart-define=ENABLE_DEVTOOL=true`：iPhone 17 Debug 构建通过（84.6 秒），启动并完成文件同步；产物中旧头文件不存在，新 Swift 头文件已重新生成。此项处理仅清理可再生构建缓存并补充说明，不改变业务行为，因此未新增 Dart 单测。

### CI 全项目分析与旧交易测试夹具兼容

MR !422 的任务 #26630 在 `flutter-analyze` 阶段失败：现货下单失败测试和交易面板夹具从旧入口导入 `setupFirebaseCoreMocks`，升级后的 SDK 已将其移到 `firebase_core_platform_interface/test.dart`。本次改用官方测试入口，并将这两处 Analytics 原生 mock 从旧 MethodChannel 更新为新版 Pigeon `logEvent` 通道，避免分析修复后测试继续因通道未连接而失败。未改动交易逻辑或交易测试断言。

实际验证：与 CI 相同的 `fvm flutter analyze --no-fatal-warnings --no-fatal-infos` 已无 error（既有 warning/info 仍保留）；现货下单失败与面板滑杆、输入、结果、提交、确认及生命周期共 7 个测试文件、70 项测试通过。该验证聚焦直接依赖这两个初始化入口的调用方，未因准备提交而追加本地全量测试。


## 启动 config.json 网络耗时

此前线路配置使用独立的 `http.get`，且在 Firebase 初始化前发出，页面 Trace 没有覆盖这条请求。现在在环境恢复完成后、加载线路列表前初始化 Firebase 并应用 Crashlytics 构建策略，每个 `/public/app/config.json` 请求使用独立的 Firebase HTTP Metric。

在 Firebase「性能 → 网络请求」中搜索 `config.json` 或对应域名，查看响应时间、HTTP 状态与响应大小。计时从网络请求前开始，到完整响应体接收后结束，不包含配置解析、线路选择和诊断日志；HTTP 200 即使配置内容无效，也仍按实际 HTTP 状态统计，业务解析错误由原有诊断负责。这里使用 SDK 原生响应时间，不新增整数秒自定义指标，单位仍由 Firebase 控制台自动展示。

- 保留 Debug 性能采集、iOS Profile 停用及 Crashlytics 原有构建策略；未初始化 Firebase 或策略停用时仍正常请求配置。
- 网络指标包含 `request_type=config`、`trigger`、`build_mode`、`app_env`。仅保留固定触发类型，不发送请求 ID、配置内容或用户身份；上报 URL 去除账号信息、query 和 fragment，实际请求 URL 不变。
- 多个地址并行请求分别统计，先成功的请求不会停止其他请求的指标。SDK 创建、启动、记录或停止异常只记录异常类型，不替换网络响应或异常。
- 原有 15 秒线路加载超时与默认线路回退保持不变，它不取消底层 HTTP 请求；尚未结束的底层请求在实际完成或抛错时才结束该网络指标，因此指标可能晚于线路回退出现。这不是整个线路选择流程的耗时。

验证：`fvm flutter test --no-pub --reporter expanded test/msx_performance test/msx_preferences_setting/msx_line_config_diagnostics_test.dart test/msx_preferences_setting/msx_line_config_console_test.dart test/web_socket/futures_ws_url_test.dart`，92 项通过。覆盖成功、HTTP 错误、网络异常、超时异常、并发、SDK 各阶段异常、URL 去敏、完整响应体计时边界及启动顺序源码约束；SDK 适配测试通过真实 Pigeon 编解码验证 GET、状态码、响应字节和属性，在 HTTP 与原生边界 mock，不访问真实服务。

相关 5 个 Dart 文件执行 `fvm dart analyze` 无问题；新增文件已格式化，新增单测文件均小于 1000 行。未进行真机 Firebase 上传或控制台验收，后台数据需安装包含改动的安装包后确认。


## Android Firebase 构建插件与 BoM 对齐

保持 Flutter 3.38.10、AGP 8.11.1、Kotlin 2.2.20、Gradle 8.14 和 FlutterFire 版本不变。宿主 FCM 声明移除独立版本，统一由已有 BoM 34.19.0 约束，实际解析仍为 25.1.3；第三方推送 SDK 自带的较低版本请求仍由同一 BoM 解析，不代表宿主又固定了旧版本。

| 构建插件 | 修改前 | 修改后 |
| --- | --- | --- |
| Google Services | 4.3.15 | 4.6.0 |
| Crashlytics | 2.9.9 | 3.0.8 |
| Performance | 1.4.2 | 2.0.2 |

Crashlytics v3 不再支持 `isMappingFileUploadEnabled`，改用 `mappingFileUploadEnabled`。继续读取原有 `fireBaseUpload`，默认 false；未自动开启上传。有混淆的 Release 构建传入 `-PfireBaseUpload=true` 时，Gradle 配置为 true 并注册对应 mapping 上传任务。验证仅检查真实配置和 dry-run 任务图，不实际向 Firebase 上传符号。

Performance 插桩保持开启，Debug 的 Crashlytics Manifest 开关仍为 false，Debug 性能采集保留。已通过临时 Java URLConnection 探针验证实际 `transformMSXTestDebugClassesWithAsm`：原始字节码没有 Firebase wrapper，转换后调用 `FirebasePerfUrlConnection.instrument()`。该探针未进入产品源码，验证后已撤去临时源集并重新执行普通 Debug transform，产物中的探针已清除。此验证证明原生字节码插桩工作，不表示可以自动拦截所有 Dart HTTP 或 WebView 请求；现有 Dart 显式 HTTP Metric 保留。

验证记录：

- `fvm flutter test --no-pub --reporter expanded test/tool/android_firebase_gradle_plugins_test.dart test/tool/android_firebase_performance_test.dart test/msx_performance/msx_firebase_trace_context_test.dart`：23 项通过；相关测试文件静态分析无问题，新文件格式化完成。
- Gradle 配置加载、默认/开启 mapping 的配置审计、上传开关开启的 Play Release dry-run 及 FCM dependencyInsight 均通过；四种 buildType 的有效插桩开关均为 true。
- `fvm flutter build apk --flavor MSXTest --debug --no-pub`：Debug APK 构建通过；合并 Manifest 中 Crashlytics 默认关闭，未声明 Performance 停用。
- `fvm flutter build appbundle --flavor MSXProPlay --release --no-pub`：Play Release AAB 构建通过。R8 mapping 已生成，Crashlytics mapping 资源与上传任务使用的 ID 一致；AAB 内的 mapping 与实际生成文件一致。
- 根项目 `buildEnvironment` 验证实际加载 Google Services 4.6.0、Crashlytics 3.0.8、Performance 2.0.2。以上只验证构建、配置与插桩，不代表 mapping 上传或 Firebase 后台数据验收。

## 主业务网络请求覆盖与采集预算

主业务 `MSXRequest` 的主 Dio 和公共 `createStandaloneDio` 工厂接入 Firebase 网络指标，既有鉴权、代理、请求参数、响应解码和错误处理继续沿用。SDK 采集策略复用页面统计入口：Debug 保留性能采集、iOS Profile 不采集，不强制开启原生 SDK 开关；Crashlytics 策略与无 IDFA 配置不变。

- 两个 Dio 入口共享统计预算：同一方法及归一化 URL 每 5 秒最多一条、每个单调时钟分钟窗口最多 60 条、同时最多 16 条。预算不足仍发送全部业务请求，采样发生在创建 SDK 指标前。端点记录最多 256 项，满后淘汰最早项。
- `config.json` 继续使用独立 HTTP 监控，不占上述预算，也不会重复计数。新增 HTTP 包装客户端只作为显式接入能力提供，不替换全局 `http.Client` 或 Zone；当前明确排除的直接 HTTP 线路测速不使用它。
- 按要求排除 RPC、WebGame、图片/分享下载、诊断上传、线路测速，各入口保留原客户端。本次不扩展 WebView 内部资源、JavaScript 请求或 WebSocket 消息采集。
- 指标属性为 `build_mode`、`app_env`、`request_source`、`outcome`。采样到的 `MSXRequest` 业务错误还会带上 `business_error_code`，从协议约定的 `mc`、合约 `msgInfo.code`、`rc`、`code`、`error.code` 或 `returnCode` 中提取一个符合格式的稳定错误码。成功响应、仅有 HTTP 状态的错误及无响应的网络异常均省略该属性。不上传业务请求头、完整响应、错误文案或参数。统计 URL 去除 userinfo、query、fragment，数字 ID、长串和地址类路径段归一化；实际业务 URL 保持不变。
- 普通 Dio 响应计时包含其响应接收与 Dio 解码阶段；大小仅使用已知 Content-Length，不重新序列化业务对象。流式响应逐块计数，不复制或缓冲正文，并透传暂停、继续、错误与取消。
- SDK start 是本地跨平台调用，采样请求开始前等待完成以保证计时顺序。为补业务错误码，采样的 `MSXRequest` 在原有业务解包后结束指标，普通 JSON 或 gzip 解包耗时计入该请求指标。SDK stop 异步执行，不等待服务器上传。SDK 异常仅记录错误类型，不覆盖业务成功或原始异常。
- 统计最多保留 60 秒，超时标记 `outcome=timeout` 并释放统计资源；它不取消业务请求，该样本不能视为完整长请求耗时。完成、错误和取消分别标记 `complete`、`error`、`cancelled`，重复回调不会重复停止。

业务错误码与 HTTP 状态码分开记录。例如 HTTP `200` 携带业务错误 `1001` 时，网络指标的 HTTP 状态仍为 `200`，并附带 `business_error_code=1001`。Firebase 的内置网络成功率仍按 HTTP 状态计算。业务失败样本可按 `business_error_code` 属性筛选，统计范围受原有采样预算限制。

接入业务错误码时运行了 8 个 Firebase 和 HTTP 请求相关测试文件，68 项通过。SDK 通道测试覆盖普通 JSON、gzip、文件接口、HTTP 失败及成功响应，并确认 HTTP 状态和业务错误码独立上报。Firebase 后台实际入库待真机验证。

### config.json 后台定位

配置请求使用 `HttpMetric`，应查看“性能 → 网络请求”，而非“自定义跟踪记录”。Firebase 按 URL 模式聚合，完整文件名可能被自动归入域名下的 `/**` 等模式，搜索 `config.json` 为空不能单独证明漏采。

测试环境实际地址为 `https://qa.msxzcun.click/public/app/config.json`。需要单独查看时，在对应 Firebase App 的“网络请求”中添加自定义 URL 模式 `qa.msxzcun.click/public/app/config.json`（不带协议），然后完整重启 App 产生新请求；新模式不回溯重新聚合历史数据。开发环境使用 `dev` 主机，预发及当前生产线路配置暂时使用 `pre` 主机，不能混用主机筛选。

最终定位须对照当前安装包、Firebase 项目、版本筛选与设备 SDK 日志。`app_env` 属性只标记业务环境，不负责选择 Firebase 项目。无网络时启动流程会直接回退默认线路，没有实际 HTTP 请求便没有对应网络样本；15 秒外层线路回退也不等于底层 HTTP 已结束。SDK 通道 mock 测试通过只证明埋点参数交付正确，不证明已上传或后台已收到。

参考：[Firebase URL 聚合规则](https://firebase.google.com/docs/perf-mon/network-traces?platform=flutter)、[自定义 URL 模式](https://firebase.google.com/docs/perf-mon/custom-url-patterns)。

本次定向验证：`fvm flutter test --no-pub --reporter expanded test/msx_performance test/msx_common/msx_http_request_device_header_test.dart test/msx_common/msx_http_request_external_get_test.dart test/msx_common/msx_http_request_get_bytes_test.dart test/msx_common/msx_http_request_get_error_log_test.dart test/msx_common/msx_http_request_gzip_json_test.dart test/msx_common/msx_http_request_gzip_protocol_test.dart test/msx_biz/msx_web_game/open_platform_repository_test.dart test/msx_biz/msx_web_game/web_game_domain_selector_test.dart`，147 项通过。覆盖采样预算、正常/错误响应、SDK 故障隔离、流取消及超时、主请求头/下载/错误/gzip 协议、WebGame 既有行为；SDK 通道测试明确校验 QA config 的完整 URL、GET、状态码和字节数，所有接口测试均隔离真实外部网络。


## WebView 按脱敏 URL 路径分组

此前主文档加载只按预设页面分类，诸如 `/preipo/list` 和 `/preipo/detail/123` 会合并到 `page_web_preipo`，未知页面归入 `page_web_other`，WebGame 则归入 `page_web_web_game`。现在使用导航首次开始时的脱敏路径作为 `page`，保持主文档开始至完成的原计时口径；重定向仍只产生一条样本，并归于首次开始的路径。SPA 内部切页仍不产生新的主文档加载统计。

后台“自定义跟踪记录”列表展示的是点位名称（Trace name），不是 `page` 属性。下表以去掉语言后的业务路径解释点位，直接按最后一列在后台搜索；其中 `:id` 是固定脱敏占位符，不是实际 ID。

| 地址示例 | 去掉语言后的业务路径 | Firebase 后台点位名称 |
| --- | --- | --- |
| `https://h5.example/zh-CN/community` | `/community` | `page_web_community` |
| `https://h5.example/zh-HK/community/post/123` | `/community/post/123` | `page_web_community_post_123` |
| `https://h5.example/zh-CN/help-center` | `/help-center` | `page_web_help_center` |
| `https://h5.example/zh-CN/preipo/list?source=app` | `/preipo/list` | `page_web_preipo_list` |
| `https://h5.example/zh-CN/preipo/detail/123?token=...` | `/preipo/detail/123` | `page_web_preipo_detail_123` |
| `https://h5.example/app/#/activity/coupon?uid=...` | `/app/_hash/activity/coupon` | `page_web_app_hash_activity_coupon` |
| `https://h5.example/game?signature=...`（WebGame） | `/game` | `page_web_game` |
| `https://h5.example/zh-CN/accounts/equity/open-account` | `/accounts/equity/open-account` | `page_web_accounts_equity_open_account` |
| `https://h5.example/en/market/chance-details/42` | `/market/chance-details/42` | `page_web_market_chance_details_42` |
| 未命中模板且 URL 兜底不适用、无已知入口的通用 WebView | `/unknown` | `page_web_unknown` |
| `https://h5.example/zh-CN/new-page`（配置中的受信任站点） | `/new-page` | `page_web_new_page` |
| `https://h5.example/zh-CN/new-page/123`（受信任站点） | `/new-page/unknown` | `page_web_new_page_unknown` |
| 已知入口后新发起的跨域导航 | `/external` | `page_web_external` |

语言不同但业务路径相同的页面共用点位。上述“去掉语言后的业务路径”是命名口径，不等同于代码内部 `page` 属性的原始值：例如 `/zh-CN/community` 的 `page` 当前仍是 `/zh-CN/community`，点位则为 `page_web_community`。

规则及边界：

- 域名、端口、userinfo、query、普通锚点和 hash 路由的 query 均不上传；`#/...` 与 `#!/...` 用 `/_hash/` 标记路由边界。不同域名、不同参数或不同动态 ID 但脱敏路径相同的请求会聚合，不能用它还原完整 URL。
- 按完整路由模板匹配。名人持仓、社区帖子和 Pre-IPO 详情保留纯数字编号。麦点文章的编号带标题时只取数字部分。公告剩余段、编号以外的动态段和未知结构沿用脱敏规则。未命中模板后先尝试受限 URL 兜底，不适用时再用入口业务名或 `/unknown`。矩阵参数、畸形编码、userinfo、query 和普通锚点仍按原安全边界处理。
- 模板依据 App 固定 H5 入口集中维护，包含社区、合伙人、权益页、开户、名人持仓、帮助中心、Web3、协议及公共 H5 常量。新增公开详情按完整路由登记编号位置。当前没有接入 Web 项目路由生成。
- 通用 WebView 将构造时的 sourceUrl 传入 Tracker；WebGame 使用当前解析及镜像改写后的 H5 入口。入口业务名只能从已知模板取得，不能使用标题、用户输入或服务端任意字符串作为 Trace 名。后续同源已知页面优先使用自己的模板；同源未知路径先尝试受限 URL 兜底，不适用时回退入口业务名，表示入口业务下的加载，不能据此认定未知路径本身的页面类型。入口上下文在重试时保留，容器间不共享。
- URL 兜底只对 HTTPS 受信任 origin 开启：读取当前线路的 H5、主站、钱包地址，以及固定 `https://msx.tech` 和当前环境的 XCard 代理站点。精确比较协议、主机与端口，不用后缀匹配；第三方入口及 WebGame 服务端任意地址不会自行获得信任。每次未知路由按当前配置判断，配置读取失败降级到原入口/固定分类，不影响页面回调。
- URL 兜底仅尝试保留去语言后的首段：最多 32 字符、由 2～4 个纯小写字母词组成的连字符名称（例如 `new-page`）。数字、UUID、邮箱、地址、编码残留、混合大小写、过长值以及敏感字段/关键词不放行；后续未知层级全部固定为 `unknown`，不推断其是否为 ID；只有已知路由模板中的动态参数位置使用 `:id`。单词式新路径仍走入口/固定分类，需登记模板才能准确命名。hash 路由仍要求已知容器壳，保留深度和长度上限。
- 此兜底属于启发式规则：受信任站点的首段仍可能恰好是同样形态的动态值，不能保证与完整路由模板同等的脱敏确定性。敏感业务路径应提供明确模板，后续可由 Web 路由生成，不能以本规则开放任意 URL 原文。
- 与入口的协议、主机或端口不同的导航固定归为 `/external`，不借用入口业务名。仍无法识别且没有已知业务入口时归为 `/unknown`；WebGame 的未知路由兜底为 `/web-game`。原始入口仅在容器内存中用于同源判断，不上报 host 或 URL。初次重定向保持原来首次开始的名称和单次计时。
- 路径最多保留八段，长度预算控制在 100 字符以内，超出的尾部用 `/_more` 固定归并；不对敏感原文做 hash。因此超长模板路径仍可能合并；未知页面也会按入口或固定分类聚合，这是明确的数据边界。
- Web Trace 名为 `page_web_<业务路径slug>`：移除主路径和 hash 路由起始处的语言前缀，短名称不追加 hash 后缀。`/zh-CN/help-center` 与 `/en/help-center` 均显示为 `page_web_help_center`，但 `page` 属性分别保留原脱敏路径；`/preipo` 对应 `page_web_preipo`，`/game` 对应 `page_web_game`。`-`、`_`、`/` 会归一化为下划线，同名路径可通过 `page` 筛选区分。仅超过 SDK 100 字符上限时截短并保留稳定后缀，Flutter Trace 名保持原规则。
- 五个属性仍为 `page`、`kind=web`、`outcome`、`build_mode`、`app_env`；继续使用整数毫秒指标 `load_time_ms`、原有采集开关、Debug 策略、iOS Profile 停采、生命周期结束及 SDK 异常隔离方式。

Firebase 中进入“性能 → 自定义跟踪记录”，搜索上表的点位名称或 `page_web_`；查看页面耗时不依赖列表显示 `page` 字段。自定义属性不作为该列表的独立列，需点击点位进入详情后，在“添加过滤条件 / Filter”中查看可用的属性及取值；正常加载耗时筛选 `outcome=success`。`page` 是本项目的自定义属性，不是 Web SDK 自动采集的 Page URL。属性查看方式参见 [Firebase 官方属性筛选说明](https://firebase.google.com/docs/perf-mon/attributes)。部分点位沿用历史名称，旧样本不能回溯改名或拆分，升级前后优先按 App 版本区分。

本次模板与入口兜底验证：性能模块及 WebGame、WebView 登录/会话生命周期共 169 项定向测试通过。覆盖 community 名称保持、模板动态位与业务词重名、公共 H5 常量、语言/hash 路由、同源入口兜底、跨域隔离、重试/销毁、SDK 通道与五个属性及毫秒指标。性能源码和相关测试静态分析无新增问题；通用 WebView 控制器的四条既有 info 位于未修改的逻辑。新增测试已格式化。测试隔离 Firebase 与外部网络，不代表线上所有动态 URL 已完成枚举或后台上报验收。


此前按路径分组改造的验证分两次执行，合计 137 项通过：

- `fvm flutter test --no-pub --reporter expanded test/msx_performance`：108 项通过，覆盖路径分组、身份/凭证/动态段及编码脱敏、hash 路由、长度约束、十一种语言前缀归一化、超长名称及 Flutter 名称回归，并通过真实 NavigationDelegate 和 FlutterFire Pigeon 校验五个属性及 `load_time_ms`。帮助中心明确断言显示为 `page_web_help_center`，`page` 仍分别保留 `/zh-CN/help-center` 与 `/en/help-center`。
- `fvm flutter test --no-pub --reporter expanded test/msx_biz/msx_web_game/web_game_page_controller_test.dart test/msx_single_webview/msx_webview_session_boundary_test.dart test/msx_single_webview/msx_webview_login_lifecycle_test.dart`：29 项通过，覆盖主文档控制器与既有登录/退出/重载/销毁生命周期。
- 八个修改或新增 Dart 文件定向 `fvm dart analyze` 无问题；新增测试文件 137 行，新文件格式化及 diff 检查通过。SDK 和外部网络在测试边界隔离；这些结果不代表设备样本已上传到 Firebase 后台。


### 受信任站点的受限 URL 兜底验证

`fvm flutter test --no-pub --reporter expanded test/msx_performance test/msx_single_webview/msx_webview_session_boundary_test.dart test/msx_single_webview/msx_webview_login_lifecycle_test.dart test/msx_biz/msx_web_game/web_game_page_controller_test.dart`：179 项通过，其中新增 10 项覆盖模板优先、无模板入口、URL 首段规则、后续动态段、语言/hash、精确 HTTPS origin、信任配置变化及读取异常降级。新增测试 140 行并已格式化。相关性能源码、两类容器及性能测试分析无新增问题；通用 WebView 保留四条主干既有 info。测试隔离 SDK 上报及外部网络，不表示 Firebase 后台已经收到新版本数据。

URL 兜底未知段命名调整：只有模板明确的动态参数使用 `:id`；未知后续段统一记为 `unknown`。例如 `/new-page/42` 与 `/new-page/anything` 均显示为 `page_web_new_page_unknown`；整页未识别且无入口兜底仍为 `page_web_unknown`。路径、URL 兜底、Tracker、真实导航回调及 Firebase SDK 通道的 5 个相关测试文件共 46 项通过；修改源码与测试定向分析无问题。采集策略、站点信任判断与计时口径不变。
