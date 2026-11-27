# App 与 H5 共建开发规范

适用于 iOS 和 Android 通用 WebView 中的 H5 页面。入口在联调时明确选择 App 导航栏或 H5 自绘头部。两种模式都由 App 提供加载中和主文档失败时的左侧返回入口。业务全屏、游戏等独立容器需明确自己的返回和安全区规则。本文同时约定 H5 缓存、发布、灰度和回滚。

## 导航模式与 URL 参数

团队口头所说的 `hideNav` 对应通用容器的 URL 参数及桥方法 **`hidNav`**，参数名区分大小写。普通 query 和 hash 路由内的 query 都支持，两个位置同时声明时以普通 query 为准。入口、重定向和 SPA 子页都按如下规则选择导航。 [容器参数解析](../lib/msx_single_webview/msx_controller/msx_webview_controller.dart#L58)

| 声明 | 导航归属 | URL 示例 |
| --- | --- | --- |
| `hidNav=true` | H5 成功接管后显示自绘头部，App 在加载和失败时用覆盖层提供左侧返回 | `/zh-CN/preipo?hidNav=true` 或 `/app#/detail?hidNav=true` |
| `hidNav=false` | App 导航栏持续显示，H5 正文从原生导航栏下方开始 | `/zh-CN/help-center?hidNav=false` |
| 入口未声明 | 默认使用 App 导航栏。通过 `pushTo` 打开且 URL 包含 `preipo` 时，现有路由会补上 `hidNav=true`，以最终进入 WebView 的入口为准 | `/zh-CN/help-center` |
| 容器内跳转未声明 | 继承当前导航状态。子页需要切换导航时显式声明，原生网页回退另有按入口声明重置的兜底 | 从带 `hidNav=true` 的页面跳转到未声明参数的详情页，继续使用 H5 自绘模式 |

同一业务内优先使用 URL 声明。使用 `pushState`、`replaceState` 或 hash 路由切页时，容器监听 URL 变化并重新解析。页面状态改变且地址不变时，可通过 `dsBridge.call('hidNav', true)` 或 `dsBridge.call('hidNav', false)` 切换。入口和子页各自声明所需模式，回退时按实际页面验收。 [H5 对接指南](./H5接入App容器对接指南.md#31-导航栏显隐hidnav)

**Duo 展开和折叠的 Pre-IPO 均遵循 `hidNav`。** Pre-IPO 自绘入口在加载、失败和重试时只由 App 提供一个左侧返回覆盖箭头，主文档成功后由 H5 接管。H5 应在宽屏和窄屏布局都提供可点击的自绘返回入口。窗口变化仅重新布局，同一个 WebView 保持挂载。 [容器布局](../lib/msx_single_webview/msx_widget/msx_webview_scaffold.dart) · [Pre-IPO 导航测试](../test/msx_single_webview/msx_preipo_navigation_test.dart)

## 返回入口与加载状态

**验收标准是每个状态只有一个可操作的左侧返回入口。** 页面加载失败或重试时，用户仍可退出。保留原生导航栏的页面通过左侧箭头逐级返回，导航栏右侧可保留业务分享入口。H5 自绘头部接管后，由 H5 处理业务内返回和退出。

| 页面状态 | 自绘模式 `hidNav=true` | App 导航模式 `hidNav=false` 或入口默认 |
| --- | --- | --- |
| 准备导航、首次加载或新的主文档加载 | App 显示左上角返回覆盖层。点击关闭当前 WebView，回到打开它的 App 页面。覆盖层浮在正文上方 | App 导航栏从打开起显示左侧返回。存在可用的网页历史时返回上一页，入口页或无可回退历史时退出 |
| 当前主文档加载失败或超时 | App 保留左侧返回覆盖层，错误页提供重试。点击返回退出容器 | 只显示 App 导航栏的左侧返回，错误页提供重试。存在可回退的正常网页时返回上一页，否则退出 |
| 正在重试 | 继续显示可点击的 App 返回；当前文档成功后交给 H5 | App 导航栏继续负责左侧返回；成功后继续由 App 提供头部 |
| 主文档成功 | 当前主文档成功触发 `onPageFinished` 并通过导航校验后，App 移除返回覆盖层和遮罩。H5 左侧返回接手，进度条可独立淡出 | App 导航栏继续显示。H5 内容区从原生导航栏下方开始，正文不重复绘制页面级头部 |
| 主文档成功后的业务接口或子资源失败 | H5 保留自绘返回，展示业务错误态和重试 | App 保留左侧返回，H5 在内容区处理错误及重试 |

App 按当前导航及主文档识别成功、失败和重定向。旧文档的迟到回调与子资源错误不能触发当前页面切换。进度到 100%、`DOMContentLoaded` 和业务接口返回均不能代替主文档交接条件。`firstScreenReady` 目前没有接入通用容器，H5 的返回栏应在首屏布局中尽早渲染，避免等待数据、图片和图表。验收超时时以主文档是否收到失败事件为准，同时验证等待期间仍可返回。 [当前文档处理](../lib/msx_single_webview/msx_controller/msx_webview_controller.dart#L334) · [加载及失败层](../lib/msx_single_webview/msx_webview_page.dart#L191)

### 返回动作与桥接

- **App 导航栏左侧返回和系统返回**按 WebView 历史回退，无历史时退出容器。`backToFinish=true` 时，两种返回都直接关闭当前 WebView。网页回退期间，这两个入口只接受一次返回操作。仅确实需要直接退出的业务使用该参数。
- **H5 自绘箭头**先判断当前 WebView 内是否存在可返回的业务页。有则调用自身路由后退；由原生网页历史负责时可调用 `dsBridge.call('handleBack', '')`。到业务入口或无可返回的业务页时调用 `dsBridge.call('webClose', '')`，回到打开 WebView 的 App 页面。`handleBack` 在无历史时没有动作，业务侧需要明确入口退出条件。
- H5 在浏览器独立运行时走网站自己的返回或入口兜底。嵌入 App 时按对接指南引入 DSBridge 并探测所需能力。SPA 应维护业务路由历史，避免仅凭 `history.length` 判断能否在当前业务内回退。系统返回、手势返回和页面箭头都要覆盖入口与子页场景。

[App 导航栏行为](../lib/msx_single_webview/msx_widget/msx_webview_appbar.dart#L49) · [DSBridge 返回与关闭](./H5接入App容器对接指南.md#41-关闭页面--返回)

### 进入 H5 二级页面

本节的二级页指在**同一个 WebView** 内，从 H5 入口进入详情、列表子页等业务页面。App 先按目标 URL 决定导航归属。二级页显式传 `hidNav=true` 时由 H5 自绘头部，传 `hidNav=false` 时由 App 显示原生栏，省略时沿用进入前的状态。H5 调用 App 路由或显式打开外部浏览器时，由对应的新页面或外部容器负责导航。 [导航请求处理](../lib/msx_single_webview/msx_controller/msx_webview_controller.dart#L719)

| 二级页打开方式 | App 在进入二级页时的处理 | 返回到上一级 |
| --- | --- | --- |
| 同一 WebView 内整页跳转或重定向 | 新主文档重新进入加载流程。自绘模式先显示 App 临时返回箭头，主文档成功后交给二级页的 H5 头部，失败时保留 App 箭头和重试。原生导航模式继续保留 AppBar，主文档完成时按既有规则刷新标题 | 加载或失败时，临时 App 箭头会直接退出当前 WebView。加载成功后，AppBar 左箭头按网页历史回上一级；自绘模式由 H5 路由后退，或用 `handleBack` 走原生网页历史 |
| SPA `pushState`、`replaceState` 或 hash 切页 | 同一个主文档继续运行。App 根据上报的 URL 更新导航栏显隐，网页自身负责二级页的加载提示、业务重试和自绘头部。App 的临时主文档加载箭头不会因同文档切页重新出现 | H5 路由按实际业务历史退回。需要保留一层返回历史时使用新增路由记录的方式；`replaceState` 会替换当前记录，返回时可能跳过被替换的页面 |

页面返回顺序以 **二级页 → H5 入口 → 打开 WebView 的 App 页面** 为默认。自绘二级页有可返回的业务历史时先退回 H5 上一级；到入口或无业务历史时使用 `webClose`。AppBar 触发原生网页回退时会按入口 URL 的 `hidNav` 声明重置作为兜底，后续 URL 的显式声明仍可决定导航归属。入口配置 `backToFinish=true` 时，AppBar 左箭头和系统返回都会直接退出，用例应单独验收。 [主文档与 SPA 监听](../lib/msx_single_webview/msx_controller/msx_webview_controller.dart#L530) · [原生回退兜底](../lib/msx_single_webview/msx_controller/msx_webview_controller.dart#L826) · [二级页逐级返回测试](../test/msx_single_webview/msx_webview_hidden_navigation_test.dart#L709)

### 返回按钮的视觉基线

#### App Web 容器当前尺寸与位置

以下为普通左到右布局、默认安全区配置下的逻辑 dp。坐标均为左上角 `(x, y)`，以各行标明的区域为原点。SVG 外框和按钮点击区分别验收。

| App 返回入口 | 坐标原点 | SVG 外框与位置 | 点击区与位置 |
| --- | --- | --- | --- |
| 普通窗口的临时返回覆盖层 | 系统安全区内的左上角 | 24 × 24，`(16, 10)` | 56 × 44，`(0, 0)` |
| Duo 展开时的临时返回覆盖层 | 系统安全区内、叠加圆角留白之前的左上角 | 24 × 24，`(40, 26)` | 44 × 44，`(24, 16)` |
| 普通窗口的 WebView 原生导航栏 | 系统安全区内、原生导航栏左上角 | 24 × 24，`(16, 10)`，在 44 高的工具栏内居中 | 56 × 44，`(0, 0)`。图标左右各留 16 |
| Duo 展开时保留的 WebView 原生导航栏 | 消费系统安全区后、叠加圆角留白前的左上角 | 24 × 24，`(34, 26)`。由左侧圆角留白 24、按钮内边距 10、顶部圆角留白 16 和图标顶部间距 10 组成 | 44 × 44，`(24, 16)`。工具栏高 44，含顶部圆角留白的导航栏高 60 |

返回覆盖层用于 `hidNav=true` 的加载中、失败和重试。点击区与对应窗口的原生导航栏返回按钮对齐。Duo 展开的非全屏 Pre-IPO 自绘页面，容器在系统安全区内增加顶部 16 dp、左右各 24 dp 的圆角留白。按处理后的 WebView 内容左上角量，App 覆盖箭头和 H5 自绘箭头的 SVG 左上角均为 `(16, 10)`。使用 `safeArea=false` 时，AppBar 和临时返回的点击区都额外留出 20 dp 水平间距。 [加载覆盖层](../lib/msx_single_webview/msx_webview_page.dart) · [外层导航边距](../lib/msx_single_webview/msx_widget/msx_webview_appbar.dart) · [AppBar 热区](../lib/msx_widgets/msx_app_bar.dart#L176) · [圆角安全区](../lib/msx_widgets/msx_navigation_safe_area.dart#L12)

#### H5 自绘头部的验收尺寸

采用设备宽度 viewport，以系统安全区处理后的 WebView 内容左上角为原点。头部高 **44 CSS px**，返回 SVG 外框 **24 × 24 CSS px**，左上角 **`(16, 10)`**，中心 **`(28, 22)`**。点击区至少 **44 × 44 CSS px**，以 `(6, 0)` 为基准，扩大点击区时保持图标中心并避开相邻控件。H5 头部直接从正文顶部对齐，避免重复加状态栏高度。

App 使用共用 SVG，`viewBox` 为 `0 0 24 24`，实际绘制的箭头轮廓约 **7.78 × 12.73 dp**。H5 同时对齐图形路径和外框位置，提供本地化的无障碍「返回」名称，并用 `appTheme` 初始化主题。浅色箭头用 `#0D0E0F`，深色箭头用 `#F2F4F6`。固定深色业务在接入前声明，App 加载、失败和 H5 头部一起验收。当前资产已与 QA Pre-IPO 网页的 SVG 路径核对，窄屏交接以真机录屏为准。 [App SVG](../assets/msxImage/msx_icons_icon_back.svg) · [覆盖层坐标断言](../test/msx_single_webview/msx_webview_hidden_navigation_test.dart#L680) · [展开导航高度断言](../test/msx_single_webview/msx_webview_scaffold_test.dart#L209) · [QA Pre-IPO 网页](https://qa.msxzcun.click/zh-CN/preipo/subscribing?hidNav=true) · [主题桥接](./H5接入App容器对接指南.md#22-dsbridge-同步函数运行中随时取最新值)

### 当前实现的验收边界

- **Duo 展开的 Pre-IPO。** App 组件测试验证自绘模式在加载、失败和重试时各有一个 App 箭头，成功时 App 箭头撤除，H5 可通过桥退出。宽屏 H5 实际显示的返回按钮与交接效果需要双端联调和真机录屏确认。 [页面级回归](../test/msx_single_webview/msx_webview_hidden_navigation_test.dart#L747)

## WebView 缓存与 H5 更新

App 保留 WebView 默认 HTTP 缓存，重复打开和普通重试沿用服务端缓存策略。H5、网关和 CDN 按资源类型配置实际响应头，覆盖生产入口及 SPA 深链接返回的 HTML。

| 资源 | 推荐响应头或策略 | 更新方式 |
| --- | --- | --- |
| 主文档 HTML，包括 `index.html`、SSR 页面和 SPA 回退 HTML | `Cache-Control: no-cache`，配合正确的 `ETag` 或 `Last-Modified` | 再次导航时重新验证。文档内容未变化时，条件请求可返回 `304`，变化时返回新的 `200` 正文和资源引用 |
| 带内容哈希的公共 JS、CSS、字体和静态图片 | 使用 `app.a1b2c3.js` 等带内容哈希的 URL，并配置 `Cache-Control: public, max-age=31536000, immutable` | 文件内容变更时生成新 URL，同一哈希 URL 始终对应同一份文件 |
| 业务 GET 接口 | 用户私有、敏感和实时数据由接口返回 `Cache-Control: no-store`。H5 的 Fetch 请求可按需设置 `cache: 'no-store'` | 每次按业务刷新。公开且允许短时缓存的数据按接口约定设置有效期，公共静态 CDN 数据单独配置 |
| 版本探测接口或版本文件 | `Cache-Control: no-store` | 返回当前环境或灰度分组的发布版本。版本检测使用独立请求，不阻塞首屏 |

`no-cache` 允许保存响应并在再次使用前重新验证。`no-store` 要求缓存不保存该响应。全站统一加时间戳会让本可复用的资源失效，请把绕过缓存的行为限定在明确要求实时的请求。带用户数据的 HTML 若含敏感内容，也按私有接口要求使用 `no-store`。 [RFC 9111 HTTP 缓存](https://www.rfc-editor.org/rfc/rfc9111.html#section-5.2.2) · [RFC 8246 immutable](https://www.rfc-editor.org/rfc/rfc8246.html#section-2) · [Fetch 请求缓存模式](https://fetch.spec.whatwg.org/#concept-request-cache-mode)

### H5 侧标准版本刷新方案（WebView 和浏览器通用）

**（推荐方案）** 使用带内容哈希的静态资源，并让 `index.html` 在每次新的主文档导航时重新验证。

旧版打包产物示例。

```text
index.html
app.abc123.js
vendor.def456.js
```

新版打包产物示例。以下假设业务脚本和依赖包内容都变了。只有内容变化的文件才生成新哈希。

```text
index.html
app.987xyz.js
vendor.a1b2c3.js
```

`index.html` 的 HTTP 响应头示例。

```http
Cache-Control: no-cache
ETag: "xxxx"
```

1. WebView 或浏览器打开页面，请求 `index.html`。已有缓存时，客户端可带上 `If-None-Match` 发起条件请求。
2. HTML 内容未变时，服务端可返回 `304`，客户端复用缓存的 HTML。版本更新后，新的 `ETag` 与旧值不同，条件请求返回 `200` 和包含新版资源引用的 HTML。
3. 客户端按新 URL 下载改动后的 JS，执行新版脚本。内容未变且缓存仍有效的资源继续复用。

这套方式可随 H5 独立发版，无需等待 App 发版或清理 WebView 缓存。灰度和回滚通过切换入口 HTML 引用的版本完成。如果 CDN 或网关把 `index.html` 强制设为长缓存，客户端可能继续拿到旧资源引用。验收时以实际访问入口的响应头为准。 [RFC 9111 缓存验证](https://www.rfc-editor.org/rfc/rfc9111.html#section-4.3)

### 发布、灰度与回滚

1. **先上传资源，再切换入口。** 先确认新版全部哈希资源可访问，再发布引用这些资源的 HTML，同时更新对应灰度分组的版本信息。旧的哈希资源保留至回滚窗口结束，并覆盖仍打开旧页面的访问。
2. **常驻页面按版本更新。** 页面回到前台或到达业务约定的检测时机时，可异步查询发布版本。检测到版本变化且当前可以安全刷新时，当前页面对同一目标版本最多自动 reload 一次。未提交表单、交易确认等操作期间延后刷新。查询失败保持当前页面，等待下次检测。
3. **回滚切回上一版入口和版本信息。** 校验上一版 HTML 引用的哈希资源仍可访问。必要时刷新 CDN 上的 HTML 或版本入口。灰度分组的 HTML、资源引用和版本探测须指向同一版本。使用 Service Worker 的业务也需联调其更新策略，确保主文档能重新验证。

### 用户发版后仍看到旧页面

1. 确认是否发生了新的主文档导航。常驻 WebView 和 SPA 内部跳转可能继续使用内存里的旧文档，此时检查版本探测和 reload 条件。
2. 查看实际访问入口的最终 URL、HTML 响应头和验证结果。核对各入口是否都返回 `no-cache`，遇到 `304` 时确认 CDN 和源站使用的是该版本的验证标识。
3. 对比 HTML 引用的 JS 和 CSS URL。内容已变的文件应有新哈希，未改动的文件可以继续沿用原哈希。
4. 如果代码版本已更新、数据仍旧，检查对应业务接口及应用内数据缓存。使用 Service Worker 的页面额外确认响应来自网络、HTTP 缓存还是 Service Worker。

## 联调分工与验收

| 负责方 | 联调交付 |
| --- | --- |
| App | 提供可覆盖首次加载、失败和重试的 QA 包。核对原生返回位置、点击区、主题和导航交接，确认普通打开和重试沿用缓存策略 |
| H5 | 提供实际入口和重定向后的 QA URL、各子页的导航声明、页面返回规则、浅色及深色截图、发布版本标识和资源缓存配置。自绘模式首屏优先渲染返回栏 |
| 网关、CDN 与发布 | 核对线上入口、深链接及静态资源的实际响应头，验证灰度版本一致与回滚 |
| QA | 在 iOS、Android 的 App WebView 中对照下表验证，保留脱敏录屏及相关响应头 |

| 场景 | 通过标准 |
| --- | --- |
| `hidNav=true` 首开、弱网、快速二次打开 | 加载中由 App 显示左侧返回，当前文档成功后由 H5 接手。切换时图形、位置、尺寸和颜色一致，录屏无跳动、重影或空档 |
| `hidNav=false` 和未声明入口 | 首开、加载、成功、失败及重试均有 App 左侧返回。网页头部和错误页各按模式分工，任何状态下合计只有一个返回入口 |
| 断网、主文档 HTTP 失败、超时、再次失败及重试成功 | 主文档未就绪时 App 返回可用。错误页可重试，重试时可以返回。成功后按各自导航模式恢复 |
| 子资源或业务接口失败、旧文档回调迟到 | 当前页面保留既有导航归属。图片或接口失败由 H5 局部处理，迟到回调不切走当前页面 |
| 重定向、SPA 切页及网页回退 | 分别验证显式 `true`、显式 `false` 和丢参继承，确认模式切换不会显示双头部，返回打开页面正确 |
| 浅色、深色和固定深色业务 | 白底深色箭头，深底浅色箭头。状态栏、安全区及页面顶栏之间无异常色块 |
| H5 二级页进入、逐级回退、入口退出 | 分别验证整页跳转和 SPA 切页，覆盖二级页参数为 `true`、`false` 和省略，核对加载态、头部归属和两次返回的落点。自绘模式下整页加载或失败时的 App 临时箭头，以及配置 `backToFinish=true` 时的 AppBar 与系统返回，按直接退出单独验收 |
| 系统或手势返回 | 分别从 H5 二级页和入口操作，核对实际退回的网页或 App 页面 |
| Duo 展开、折叠和显式全屏 | Pre-IPO 自绘模式在两种尺寸都由 App 提供加载、失败和重试时的单个左箭头，成功后 H5 自绘返回可点击。核对切换尺寸后的正文与头部位置、系统安全区及圆角。显式全屏场景单独验收 |
| 同一版本重复打开 | 主文档遵循重新验证策略，仍新鲜的哈希静态资源可以复用，私有和实时数据按接口约定刷新 |
| 发版、灰度和回滚 | 同一安装重新进入即可加载目标版本。已有页面在安全时机完成更新，发布期间没有因提前删除旧资源导致的资源 404 |
