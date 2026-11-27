# WebView 与 H5 互调使用说明

> 适用范围：App 主 H5 容器（`lib/msx_single_webview/`，DSBridge 实现）加载的所有业务 H5 页面，例如福利中心、费率折扣、JuPay、客服中心等。
> H5 开发者请直接阅读 [H5接入App容器对接指南](./H5接入App容器对接指南.md)，本文为原生侧实现细节。
> 不适用：Web3 DApp 浏览器（`lib/msx_web3_wallet/webview/`，flutter_inappwebview 独立实现，注入 `window.ethereum`，仅服务 Web3 场景），本文不覆盖。
> 读者：需要接入 App 容器的 H5 开发者、维护容器的原生/Flutter 开发者。

## 1. 容器架构概览

| 组件 | 文件 | 职责 |
|---|---|---|
| 宿主页面 | `lib/msx_single_webview/msx_webview_page.dart` | `MSXWebViewPage`，注册桥对象与 Channel，加载 URL |
| 控制器 | `lib/msx_single_webview/msx_controller/msx_webview_controller.dart` | WebView 创建、Cookie 注入、导航拦截、URL 参数协议、错误页 |
| JS 桥 | `lib/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart` | `MSXWebViewBridge`，全部 H5→App 函数定义 |
| 导航栏 | `lib/msx_single_webview/msx_widget/msx_webview_appbar.dart` | 返回/关闭/分享 |
| 失败页 | `lib/msx_single_webview/msx_widget/msx_webview_fail.dart` | 加载失败遮盖 |
| 打开入口 | `lib/msx_routers_host.dart` | `pushToWebView`、`handleWebViewUrl`（URL 占位符） |

底层为 `dsbridge_flutter: ^1.2.0`（基于 `webview_flutter: 4.x`）。

## 2. 打开 H5 页面

### 2.1 原生侧调用

```dart
pushToWebView(url: 'https://xxx.msx.tech/activity?from=__from__', title: '活动页');
```

- 实现：`lib/msx_routers_host.dart:579-602`。
- 打开前会先执行 `handleWebViewUrl` 做占位符替换（见 3.2）。
- **PDF 特判**：URL 以 `.pdf` 结尾且为 Android 时，不打开 WebView，改用原生 PDF 阅读器 `MSXPdfScreen`。
- ⚠️ **title 参数说明**：`pushToWebView` 会把 `title` 写入 `MSXInitRequest`，页面加载完成后由 `MSXWebViewController` 刷新到原生导航栏展示。标题规则：入口配置了 title 且当前页 host 与入口 host 一致时显示配置标题（host 校验防止 H5 跳转第三方站点后误导），否则显示 H5 的 `document.title`。不传 title 时显示 H5 的 `document.title`；H5 也可加 `hidNav=true` 自绘标题栏。Android PDF 分支的 `title` 传给 `MSXPdfScreen`。

### 2.2 路由

- 路由路径：`MSXRouterManifest.webViewPage`（`/webview`，注册于 `lib/msx_Routers.dart`）。
- 参数对象：`MSXInitRequest(url, {title})`（`msx_webview_page.dart:11-15`），经 go_router `extra` 传递。

## 3. App → H5：传值方式

### 3.1 Cookie 注入（推荐 H5 读取方式）

加载 URL **之前**写入（`msx_webview_controller.dart:499` `initCookie`），H5 启动即可从 Cookie 读取：

| Cookie 名 | 值 | 说明 |
|---|---|---|
| `token` | 用户登录 token | **未登录时不写该 Cookie**（读不到即为未登录） |
| `theme` | `light` / `dark` | 当前主题 |
| `lang` | 如 `zh_CN`、`en` | 当前语言（取自 `MSXAppInfoManager().getJCLang()`） |

域名规则（`getDomain`，L329-345）：取 host 末两级，如 `x.msx.tech` → `.msx.tech`，子域名共享。

退出登录时会清空 WebView Cookie 与 WebStorage（`lib/msx_manager/msx_user_info_manager.dart:47-74`），但**不会通知已打开的 H5 页面**（无运行时事件），H5 在敏感操作时应重新校验 token。

### 3.2 URL 占位符替换

打开 URL 前由 `handleWebViewUrl`（`msx_routers_host.dart:35-88`）做字符串替换，适合首屏必填参数：

| 占位符 | 替换为 | 说明 |
|---|---|---|
| `__msxHost__` | `MSXLineSwitchManager().appHost` | API host（随线路切换） |
| `__h5Host__` | `MSXLineSwitchManager().h5Host` | H5 host |
| `__financeHost__` | `appHost` | 同 `__msxHost__` |
| `__token__` | 用户 token，未登录为空串 | |
| `__userId__` | 用户 ID | |
| `__lang__` | `getJCLang()` | 语言 |
| `__pathLang__` | `getWebLang()` | URL 路径用语言的另一种格式 |
| `__theme__` | `light` / `dark` | |
| `__env__` | `envMode`（如 `qa`/`production`） | |
| `__version__` | `4.23.0` | JS 桥版本号（同 `jsBridgeVersion`） |
| `__platform__` | `Platform.operatingSystem`（`ios`/`android`） | |
| `__from__` | 固定 `app` | |
| `__currency__` | ⚠️ 当前实现替换为 `appHost`（疑似问题，不要使用） | |

示例：`https://__h5Host__/welfare?token=__token__&lang=__lang__&theme=__theme__`

帮助文档使用当前线路的站内帮助中心。客服链接由原生路由打开 Intercom。

### 3.3 UserAgent

WebView UA 使用原生侧提供的值（`msx_webview_controller.dart:161-166`），H5 可通过 UA 识别 App 环境。

### 3.4 runJavaScript（原生主动执行 JS）

当前仅用于加载失败时遮盖 H5 错误页（`overrideErrorUI`，`msx_webview_controller.dart:534`）。**容器暂无对业务开放的运行时 JS 调用能力**（无 token/theme 切换的热更新事件，H5 需要时应引导用户重进页面或自行轮询 Cookie）。

## 4. H5 → 容器：URL 参数协议

H5 在自身 URL 上拼接参数，原生在导航回调中解析并执行（`msx_webview_controller.dart` 的 `onNavigationRequest` L215-259、`onPageStarted` L180-193，决策入口 `applyHidNavDecision`）：

| 参数 | 取值 | 行为 |
|---|---|---|
| `hidNav` | `true` / `false` | 声明原生导航栏显隐（H5 自绘头部时声明 `true`），见 4.1 |
| `shouldFullScreen` | `true` | 进入横屏全屏（如视频、行情大图），同时关闭 SafeArea 适配 |
| `externalBrowser` | `true` | 该链接改由系统浏览器打开（弹确认框），WebView 不加载 |
| `backToFinish` | `true` | App 导航栏返回和系统返回直接关闭 WebView（用于流程终点页）。H5 自绘返回可调用 `webClose` |

示例：`https://xxx.com/page?hidNav=true&shouldFullScreen=true`

### 4.1 导航栏显隐机制（hidNav 三态决策）

`hidNav` 的解析与决策（`msx_webview_controller.dart` 的 `parseHidNavFromUrl` / `resolveHidNavDecision`）：

- **参数位置**：同时支持常规 query（`?hidNav=true`）与 hash 路由内参数（`#/detail?hidNav=true`），大小写不敏感；
- **三态语义**：URL **显式**声明 `true`/`false` 时立即生效；**未声明**时保持当前状态（sticky 继承），保证入口页与自绘头部子页之间的平稳过渡，也避免重定向丢参导致导航栏闪现；
- **SPA 场景自动支持**：容器在每个 document 加载完成后注入路由监听脚本（`routeChangeObserverJs`，包装 `history.pushState`/`replaceState` 并监听 `hashchange`/`popstate`）。H5 使用 SPA 路由切换时，只要路由 URL 上带 `hidNav` 参数即可自动生效，**无需 H5 主动上报**；
- **WebView 布局**：导航栏隐藏时容器整行移除 AppBar（不留空白带），内容由 `SafeArea(top)` 避让到状态栏下沿，H5 自绘头部直接画在视口顶部即可，**不需要**自行垫状态栏高度；
- **运行时切换**：H5 也可通过桥函数 `hidNav`（见 5.2）在不改 URL 的场景下声明显隐；goBack 返回上一页时容器会按入口 URL 的 hidNav 重置状态。

## 5. H5 → App：DSBridge 函数（主通道）

### 5.1 JS 侧接入

1. 引入 dsbridge.js（npm 包名 `dsbridge`，或 CDN 脚本），容器已注入原生端对象，无需页面传参初始化。
2. 调用约定（`dsbridge_flutter` 标准协议）：

```js
// 同步函数：直接拿返回值
var token = dsBridge.call('userToken', '');

// 异步函数：第三个参数为回调
dsBridge.call('downloadImg', { imageBase64: 'data:image/png;base64,...' }, function (ret) {
  // ret 为原生回调值
});
```

桥对象注册时**无命名空间**（`msx_webview_page.dart:39`），函数名即方法名，直接 `dsBridge.call('函数名', 参数)`。

### 5.2 函数总表

实现文件：`lib/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart`，桥版本号 `4.23.0`。

| 函数 | 参数 | 返回（同步直返 / 异步回调） | 说明 |
|---|---|---|---|
| `userToken` | 无 | String | 用户 token，未登录为 `""` |
| `appToken` | 无 | String | 同 `userToken` |
| `userId` | 无 | String | 用户 ID |
| `userAssistCoin` | 无 | String | 辅助币种（当前恒为 `""`，见 5.4） |
| `appVersion` | 无 | String | App **构建号**（buildNumber，非版本名） |
| `appPlatform` | 无 | String | `Android` / `ios`（注意大小写不一致） |
| `appLang` | 无 | String | 当前语言（取值映射见 5.4） |
| `appTheme` | 无 | String | `light` / `dark`（不会返回 `system`） |
| `jsBridgeVersion` | 无 | String | 桥版本号 `4.23.0` |
| `webClose` | 无 | void | 关闭当前 WebView 页面 |
| `handleBack` | 无 | void | WebView 可后退则页内后退，否则不动作 |
| `hidNav` | `true`/`false`（兼容 `'true'`/`'1'`） | void | 声明原生导航栏显隐，见 5.3.6 |
| `refreshNavState` | `url`（String） | void | SPA 路由变化上报，由容器注入脚本自动调用，**H5 一般无需使用** |
| `appRoute` | `{path, params}` | void | 跳 App 内部页面，见 5.3.1 |
| `share` | `{imageBase64}` | 异步回调 `""`（成功失败同值） | 调系统分享图片（旧接口，见 5.3.2） |
| `shareV2` | `{type, content?, url, imageBase64?}` | 异步：成功 `"success"`，失败 `"error"` | 原生风格分享文案或图片弹窗，见 5.3.2.1 |
| `downloadImg` | `{imageBase64}` | 异步回调 `""`（成功失败同值） | 保存图片到相册，见 5.3.3 |
| `OuterH5DownloadImg` | `{imageBase64}` | 异步：成功 `"success"`，失败 `"error"` | 外部 H5 专用保存图片 |
| `requestOuterH5ScanResult` | 无 | 异步：JSON 字符串 | 调起扫码，见 5.3.4 |
| `msxPayFunction` | 旧调用参数 | 异步：`"error"` | JuPay 下线后的兼容回调，见 5.3.5 |
| `track` | 任意 | void | 埋点占位（当前空实现） |
| `deniedRestrictedAlert` | 任意 | void | 占位（当前空实现） |

### 5.2.1 异步回调机制（complete 与 setProgressData）

DSBridge 异步函数的 Dart 侧通过 `CompletionHandler` 回传数据，有两种调用（`dsbridge_flutter` 源码 `dsbridge_webview_controller.dart:459-466`）：

| Dart 调用 | JS 侧表现 | 语义 |
|---|---|---|
| `handler.complete(value)` | 回调收到 `value`，调用关闭 | 最终结果 |
| `handler.setProgressData(value)` | 回调同样收到 `value`，但调用**不关闭**（设计上是进度回调） | 进度数据 |

对 H5 的实际影响：**两种方式的回调参数都能收到值**，但用 `setProgressData` 回传错误（如 `share`、`downloadImg` 的失败分支）时调用未正常关闭，H5 无法依赖「调用已结束」的语义，只能按值判断。新开发的功能建议统一用 `complete` 并返回明确的 success/error 值（参照 `OuterH5DownloadImg`）。

### 5.3 重点函数说明

#### 5.3.1 `appRoute` — 跳 App 内部页面

```js
dsBridge.call('appRoute', { path: '/futures', params: 'symbol=BTC-USDT' });
```

- 原生拼接为内部 URI `msxpro://app.com{path}?{params}` 后走 `MSXRouteNavigator.pushWithUri`（`msx_webview_bridge.dart:137-148`）。
- `path` 必须是 `lib/msx_uri_routers.dart` 已注册的内部路径（如 `/trade/spot`、`/futures`、`/wallets`、`/finance` 等），未注册路径无响应。
- `params` 为 query 字符串（`a=1&b=2` 形式），可选。

#### 5.3.2 `share` — 分享图片

```js
dsBridge.call('share', { imageBase64: '<base64>' }, function (ret) {});
```

- 字段 `imageBase64`：图片 base64（不含 dataURL 前缀与否由原生兼容处理，建议传纯 base64）。
- 经 Pigeon 调原生分享面板（`shareSocial(2, null, img, 1)`）。
- **回调值**：成功 `complete("")`；失败 `setProgressData("")`——成功与失败回调**都是空串，H5 无法区分结果**。
- **迁移建议**：旧 `share` 保持原行为，不推荐继续在新业务中使用；推荐迁移至 `shareV2`。由于 `kJsBridgeVersion` 维持 `4.23.0`，请勿仅用版本号判断是否支持，应按 `hasNativeMethod('shareV2')` 探测。

#### 5.3.2.1 `shareV2` — 分享文案与图片（App 内弹窗）

支持分享**文案**或**图片**，调起与 App 原生一致的底部分享弹窗（文案参考麦点分享，图片参考 K 线分享）。

能力探测与旧版本不降级策略：

```js
var canShareV2 = typeof dsBridge !== 'undefined'
  && typeof dsBridge.hasNativeMethod === 'function'
  && dsBridge.hasNativeMethod('shareV2');

if (canShareV2) {
  // 调用 shareV2
} else {
  // 不支持 shareV2 时不展示入口，不调用旧 share 或替代方案，也不等待不存在的回调
}
```

文案分享：

```js
dsBridge.call('shareV2', {
  type: 'text',
  content: '宣传语', // 可选，为空/仅空白使用本地化默认宣传语
  url: 'https://example.com/page?a=1#section', // 必填，合法绝对 HTTP/HTTPS 链接
}, function (ret) {
  // ret: 'success' | 'error'；success 仅表示弹窗已展示，不表示用户完成操作
});
```

图片分享：

```js
dsBridge.call('shareV2', {
  type: 'image',
  content: '宣传语', // 可选
  imageBase64: '<base64>', // 必填，支持纯 base64 或 data:image/png;base64, 等前缀
  url: 'https://example.com/page?a=1#section', // 必填
}, function (ret) {
  // ret: 'success' | 'error'
});
```

参数与限制：

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `type` | String | 是 | 严格为 `text` / `image`，其他值回 `error` |
| `content` | String | 否 | 缺失、`null`、空串或仅空白时使用 App 当前语言默认宣传语；非空时原样保留原文 |
| `url` | String | 是 | 绝对 HTTP/HTTPS 链接，拒绝未编码空白和控制字符；原样透传 |
| `imageBase64` | String | image 是 | PNG 或 JPEG 格式海报原图；解码后体积不超过 8 MiB，宽高分别不超过 8192 且总像素不超过 12,000,000；App 端原始字符串不超过 12,582,912 字符 |

回调与防重：

- 终态回调统一为 `handler.complete("success")` 或 `handler.complete("error")`，恰好一次回调。
- 所有 WebView 容器 shareV2 全局互斥，首个弹窗展示及动作收尾（含系统分享期间）新调用均回 `error`。

#### 5.3.3 `downloadImg` — 保存图片到相册

```js
dsBridge.call('downloadImg', { imageBase64: '<base64>' }, function (ret) {});
```

- **回调值**：成功 `complete("")`；失败 `setProgressData("")`——同样**无法区分成功失败**。
- `OuterH5DownloadImg` 回调 `"success"`（complete）/ `"error"`（setProgressData），语义更清晰，**新页面建议优先使用**。

#### 5.3.4 `requestOuterH5ScanResult` — 调起扫码

```js
dsBridge.call('requestOuterH5ScanResult', '', function (ret) {
  // ret 示例：{"UID":"12345","amount":"100.5"}
  var result = JSON.parse(ret);
});
```

- 打开 App 扫码页（路由 `/common/qr-page`），扫码页将**二维码原文**回传（`msx_qr_page.dart:509-514`），桥层按 JSON 解析后重组字段。
- **回调值**：
  - 扫码成功且内容为 JSON：`complete('{"UID":"...","amount":"..."}')`；
  - 字段取值：仅提取原文中的 `UID`、`amount` 两个字段，缺失时对应为 `""`，原文中的其他字段不透传；
  - 二维码内容**不是合法 JSON**：`setProgressData("error")`；
  - ⚠️ **用户取消扫码（未扫码直接返回）：H5 收不到任何回调**（桥层只在返回值是 String 时才回传，`msx_webview_bridge.dart:202-217`），H5 侧需有超时/重试兜底。

#### 5.3.5 `msxPayFunction` — JuPay 下线后的兼容回调

`lib/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart` 仍注册该方法，收到调用时直接回传 `complete("error")`。

#### 5.3.6 `hidNav` — 声明原生导航栏显隐

适用于 URL 无法携带 `hidNav` 参数的场景（SPA 内部组件切换、弹层、不改变 URL 的页面状态变化等）：

```js
dsBridge.call('hidNav', true);  // 隐藏原生导航栏（H5 自绘头部接管）
dsBridge.call('hidNav', false); // 恢复显示原生导航栏
```

- 参数兼容布尔与字符串：`true` / `'true'` / `'1'` 均视为隐藏，其余视为显示（`msx_webview_bridge.dart` 的 `hidNav`）；
- 注意：该调用是**立即生效**的直接声明，优先级高于 URL 三态决策；页面返回时容器会按 URL hidNav 重置，H5 在返回前应自行恢复显隐状态。

### 5.4 同步函数返回值明细（按源码核实）

以下为各同步 getter 的**真实取值来源与实际返回值**，H5 对接时以本表为准：

| 函数 | 取值来源 | 实际返回值 | 备注 |
|---|---|---|---|
| `userToken` / `appToken` | `MSXUserInfoModel.token`（`msx_manager/msx_model/msx_user_model.dart`） | token 字符串；**未登录 `""`** | 两者实现完全一致 |
| `userId` | `MSXUserInfoModel.userId`（int） `.toString()` | 用户 ID 字符串；未登录 `""` | |
| `userAssistCoin` | `MSXAppInfo.currency`（`msx_upgrade/msx_app_info_utils.dart:49`） | ⚠️ **当前恒为 `""`**：该字段在 `getAppInfo()` 中未赋值，全项目无写入点 | 依赖此字段前请先与原生确认 |
| `appVersion` | `PackageInfo.buildNumber` | **构建号**（如 `"102"`），**不是** versionName（如 `"1.2.3"`） | 名称有误导性，勿当版本名展示 |
| `appPlatform` | `Platform.isAndroid ? 'Android' : 'ios'`（`msx_app_info_utils.dart:169`） | `Android`（大写）/ `ios`（小写），异常兜底 `"Flutter"` | ⚠️ 两端大小写不一致，判断时需兼容 |
| `appLang` | `MSXAppInfoManager.getJCLang()`（`msx_app_info_manager.dart:71-80`） | 映射表：`zh_CN`→`"cn"`；`zh_TW`→`"zh-HK"`；其他语言原样返回（如 `"en"`）；兜底 `"en"` | 与 Cookie `lang` 取值一致 |
| `appTheme` | `MSXAppInfo.themeMode`（经 `resolveThemeMode` 解析） | `light` / `dark`；用户偏好为 `system` 时已解析为实际生效值，**不会返回 `system`**；兜底 `"light"` | |
| `jsBridgeVersion` | 桥内常量 | 固定 `"4.23.0"` | 与 URL 占位符 `__version__` 一致 |

## 6. H5 → App：`jc_h5` Channel（备用通道）

注册于 `msx_webview_page.dart:40-43`，分发逻辑 `msx_webview_bridge.dart`（`handleOldVersionJs`）。

```js
window.jc_h5.postMessage(JSON.stringify({ type: 'webClose' }));
```

消息格式：`{ "type": "<字符串>", ... }`（JSON），非法 JSON 静默忽略。支持的 type：

| type | 附加字段 | 行为 |
|---|---|---|
| `webClose` | 无 | 关闭页面 |
| `refreshNavState` | `url`（当前页面 URL） | SPA 路由变化上报，按 URL 的 hidNav 三态决策更新导航栏显隐（容器注入脚本即走此通道，H5 一般无需主动使用） |
| `hidNav` | `value`（true/false） | 直接声明原生导航栏显隐，效果同 `dsBridge.call('hidNav', ...)` |

其余 type 会被忽略。新增 type 需在 `handleOldVersionJs` 的 switch 中扩展。

## 7. 页面行为约定

| 行为 | 实现 | 说明 |
|---|---|---|
| 系统返回键 | `msx_webview_page.dart:96-105` | WebView 可后退时先页内后退；不可后退时退出页面并复位横屏/导航栏状态 |
| 加载进度 | 页面顶部 2px 进度条 | 进度 10% 起步，100% 后 400ms 淡出 |
| 加载失败 | `MSXWebViewFail` + `overrideErrorUI` | 主框架网络错误（超时/DNS/SSL 等）显示原生失败页，并用 JS 遮盖 H5 自带错误页 |
| Android 文件选择 | `setOnShowFileSelector`（L69-85） | H5 `<input type="file">` 唤起系统相册选图 |
| iOS 手势 | `setAllowsBackForwardNavigationGestures(true)` | 支持侧滑前进后退 |
| iOS 调试 | `setInspectable(true)` | Safari 可 inspect（含正式包，注意风险） |

## 8. 已知问题与注意事项

1. **无运行时热更新**：登录切换、主题/语言变更不会通知已打开的 H5 页面。H5 监听不到变化，需要最新状态时重新调 `userToken`/`appTheme` 等函数获取。
2. **无 `window.token` / `localStorage` 注入**：H5 读取登录态请用 Cookie（`token`）或 `dsBridge.call('userToken')`，不要假设存在 `window.token`。
3. **死代码**：`msx_webview_controller.dart` 的 `jsRefreshNavState`（iOS `history.pushState` 钩子向 `coinvex_bridge_` postMessage）无任何注入点，不生效，勿依赖。SPA 路由监听请使用 4.1 所述的 `routeChangeObserverJs`（功能覆盖 pushState/replaceState/hashchange/popstate，双端可用）。
4. **Cookie 域名**：多子域名站点共享末两级域名 Cookie；若 H5 与 API 域名不同，Cookie 注入对 API 域名不生效。
5. **WebView 多开冲突**：`MSXWebViewController` 按类型注册且无 tag，WebView 页之上再开 WebView 页会取到同一 Controller 实例，叠层场景需先改造。
6. **`__currency__` 占位符**当前替换值为 `appHost`（`msx_routers_host.dart:66-68`），与字段语义不符，使用前请确认。
7. **`externalBrowser` 会弹确认框**，体验上不适合高频跳转；`http/https/about` 以外的 scheme（如 `bank://`）默认静默忽略，仅白名单 scheme（`weixin`、`weixinULAPI`、`wemeet`、`tencent-meeting`）会尝试拉起。

## 附：文件索引

| 文件 | 说明 |
|---|---|
| `lib/msx_single_webview/msx_webview_page.dart` | 宿主页面、桥与 Channel 注册 |
| `lib/msx_single_webview/msx_controller/msx_webview_controller.dart` | WebView 配置、Cookie、URL 参数协议、错误页 |
| `lib/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart` | 全部 DSBridge 函数与 `jc_h5` 分发 |
| `lib/msx_routers_host.dart` | `pushToWebView`、URL 占位符替换 |
| `lib/msx_uri_routers.dart` | `appRoute` 可用的内部路由清单 |
| `lib/msx_single_webview/msx_common/msx_Constants.dart` | URL 参数常量 |
