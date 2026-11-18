# Firebase 页面加载耗时统计

## 范围与口径

本次按确认的口径统计 Flutter 首帧和 WebView 主文档加载。此前只有原生自动性能监控，不能在 Firebase 中按 Flutter 业务页面查看加载时间；现在通过自定义 Trace 上报，无需升级 SDK。

| 类型 | 开始 | 结束 | 示例 Trace |
| --- | --- | --- | --- |
| GoRouter 页面 | observer 收到 push/replace | 当前页面第一个 Flutter 绘制帧结束 | `page_frame_home` |
| 主底部 Tab | 实际激活后创建/更新计时组件 | 激活后的首个绘制帧结束 | `page_frame_main_trade` |
| 直接 Material 导航 | 构建页面中的计时组件 | 首个绘制帧结束 | `page_frame_widget_MSXAboutJCPage` |
| 通用 WebView | 发起实际主文档导航/收到开始回调 | 收到该主文档完成回调 | `page_web_preipo` |
| WebGame | WebView 开始主文档导航 | 主文档完成回调 | `page_web_web_game` |

首帧不等待业务接口、图片或行情完成，也不代表转场动画结束。WebView 完成不代表 React/Vue 的核心数据可用；SPA 内部切页、iframe、验证码弹层以及外部浏览器不作为新的业务页面加载。本次不新增接口耗时采集。

自动路由计时只覆盖实际 push/replace，不将 pop 返回旧页面算作重新加载。主 Tab 预建、同一激活状态下重建不重复采集；重新激活会生成新样本。Tab 内部切换若没有单独导航，不生成独立 Trace。

现有直接 `MaterialPageRoute` 入口统一使用子类封装，保留 builder 调用、返回结果、转场和缓存参数。Widget 类名仅用于这些未注册路由的页面；若未来启用 Dart 混淆，这些类名可能随构建变化，固定 GoRouter 路径和主 Tab 名不受影响。

## 页面标识与数据边界

- GoRouter 使用路由表中的静态路径模板，例如 `/orders/:id`，不使用实际 ID、query、extra 或页面标题。
- 通用 WebView 仅按代码白名单归类：福利中心、Pre-IPO、优惠券、算力补贴、费率折扣、充值引导、关于、3DS、绑卡、卡订单、帮助中心、XCard 代理商页面。
- 白名单支持语言路径前缀和 hash 路由。未知网页合并到 `page_web_other`，WebGame 合并到 `page_web_web_game`；任意远程路径不作为 Trace 名或属性上传。新增业务网页时应同步补充白名单及测试。
- 不上传完整 URL、host、查询参数、fragment 参数、Cookie、Token、用户 ID、账户、订单数据或远程 document.title。URL 只在容器内用于匹配当前导航回调。
- SDK 异常只记录异常类型，不能影响页面导航或加载行为。

## 结果与释放

每次加载独立计时，Trace 最多完成一次。重定向保持同一计时；显式重新加载结束旧计时后重新开始。旧 URL 的完成/错误回调不结束当前文档；同一 URL 的旧回调无法仅凭 URL 绝对区分，这是平台回调信息的限制。

每条 Trace 包含以下属性：

| 属性 | 内容 |
| --- | --- |
| `page` | 固定页面标识，过长时使用稳定的缩短名称 |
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

- `lib/msx_performance/`：SDK 适配、独立计时与结果收敛、路由 observer、主 Tab 首帧组件、直接导航封装、WebView 白名单及导航计时。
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
