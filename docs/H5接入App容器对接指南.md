# H5 接入 App 容器对接指南（H5 侧）

> 面向：需要在 App 内 WebView 中运行、并与原生交互的 H5 页面开发者。
> 原生侧的完整实现细节见 [WebView与H5互调使用说明](./WebView与H5互调使用说明.md)，本文只讲 H5 怎么接。
> 桥版本：`4.23.0`（可通过 `jsBridgeVersion` 获取，用于能力判断）。
>
> ⚠️ **前置依赖（必读）**：页面必须与 App 交互时，需自行引入 JS 桥接库 **`dsbridge.js`**（npm 包 `dsbridge@3.1.3`）。App 容器**不会**自动注入该库，未引入则本文档中所有 `dsBridge.*` 函数都无法使用，接入方式见 [1.2](#12-引入-dsbridgejs必须的前置依赖)。

## 1. 快速开始

### 1.1 判断页面是否在 App 内

```js
// 方式一：UA 判断（推荐）。App UA 形如 ex/1.2.3(com.xxx;ios 1.2.3;com.msx.app;Flutter)
function isInApp() {
  return /;Flutter\)/.test(navigator.userAgent);
}

// 方式二：能力探测。引入 dsbridge.js 后，真实询问原生是否注册了某函数
// 在纯浏览器中返回 falsy，在 App 内返回 true
var inApp = isInApp() || !!dsBridge.hasNativeMethod('userToken');
```

⚠️ **不要用 `typeof window.dsBridge !== 'undefined'` 判断**：页面只要引入了 dsbridge.js，`dsBridge` 对象在任何浏览器里都存在，无法区分是否在 App 内。

### 1.2 引入 dsbridge.js（必须的前置依赖）

**dsbridge.js 是 H5 侧唯一的桥接 SDK，凡是要调用 App 能力的页面都必须引入。** App 与 H5 的通信基于 DSBridge 协议，双方分工如下：

| 提供方 | 提供内容 |
|---|---|
| App 容器（已内置，无需 H5 处理） | 底层传输通道（`_dswk` channel + `prompt` 协议拦截）+ 原生函数注册表（`userToken`、`appRoute` 等） |
| **dsbridge.js（H5 自行引入）** | `window.dsBridge` 全局对象，把 `dsBridge.call()` / `dsBridge.register()` 等 API 封装到上述通道上 |

**不引入的后果**：页面中不存在 `dsBridge` 对象，本文档第 2～4 章所有原生函数（取 token、跳 App 页面、保存图片、扫码等）**全部无法调用**。只有 Cookie、URL 占位符这两种被动传值方式不受影响，仍可使用。

#### 安装与引入

建议锁定 `3.1.x` 版本（与 App 端 `dsbridge_flutter 1.2.0` 协议兼容）：

```bash
npm install dsbridge@3.1.3
```

```js
// 方式一：ESM（推荐，Vue/React 工程）
import dsBridge from 'dsbridge';

// 方式二：CommonJS
const dsBridge = require('dsbridge');

// 方式三：传统页面直接 CDN 引入
// <script src="https://cdn.jsdelivr.net/npm/dsbridge@3.1.3/dist/dsbridge.js"></script>
```

#### 引入后自检（建议页面初始化时执行一次）

```js
if (typeof dsBridge !== 'undefined' && dsBridge.hasNativeMethod('jsBridgeVersion')) {
  // 桥可用，打印版本号 4.23.0，可用于后续能力判断
  console.log('bridge ready, version:', dsBridge.call('jsBridgeVersion', ''));
} else {
  // 未在 App 内，或 dsbridge.js 未加载成功
  console.warn('bridge unavailable');
}
```

#### 调用约定

```js
// 同步函数：第二个参数传参数（无参传 '' 或 {}），返回值直接拿到
var token = dsBridge.call('userToken', '');

// 异步函数：第三个参数是回调，原生处理完后回调一次
dsBridge.call('downloadImg', { imageBase64: '...' }, function (ret) {
  console.log(ret);
});
```

⚠️ 在纯浏览器（非 App）环境中，`dsBridge.call` **不会报错，而是静默返回空值**（`undefined`）——所以「拿不到值」和「不在 App 内」表现一样，涉及登录态等关键判断时请先用 1.1 的方式确认环境，并对空值做好降级。

## 2. 获取 App 状态（token / 主题 / 语言）

三种获取途径，**推荐优先级：Cookie > dsBridge 同步函数 > URL 占位符**。

### 2.1 Cookie（页面加载前已写入，首屏即可用）

| Cookie 名 | 值 | 说明 |
|---|---|---|
| `token` | 登录 token | **未登录时该 Cookie 不存在**，读不到即为未登录 |
| `theme` | `light` / `dark` | 当前主题 |
| `lang` | 见 2.2 取值表 | 当前语言 |

```js
function getCookie(name) {
  var m = document.cookie.match(new RegExp('(?:^|; )' + name + '=([^;]*)'));
  return m ? decodeURIComponent(m[1]) : '';
}
var token = getCookie('token'); // '' 表示未登录
```

### 2.2 dsBridge 同步函数（运行中随时取最新值）

```js
var token   = dsBridge.call('userToken', '');   // token，未登录 ''
var userId  = dsBridge.call('userId', '');      // 用户 ID，未登录 ''
var theme   = dsBridge.call('appTheme', '');    // 'light' | 'dark'（不会返回 system）
var lang    = dsBridge.call('appLang', '');     // 语言，映射见下表
var version = dsBridge.call('appVersion', '');  // ⚠️ 构建号（如 "102"），不是 "1.2.3"
var platform= dsBridge.call('appPlatform', ''); // ⚠️ 'Android' 或 'ios'（大小写不一致）
var bridgeV = dsBridge.call('jsBridgeVersion', ''); // '4.23.0'
```

**`appLang` / Cookie `lang` 取值映射**：

| App 语言 | 返回值 |
|---|---|
| 简体中文 | `cn` |
| 繁体中文 | `zh-HK` |
| 其他语言 | 原样返回，如 `en`、`ja`、`ko` 等，兜底 `en` |

**`appTheme` 取值**：`light` / `dark`。用户设置「跟随系统」时返回解析后的实际值。

### 2.3 URL 占位符（入口链接配置时使用）

如果页面链接由 App 配置（banner、运营位等），链接里可以写占位符，App 打开前会替换：

| 占位符 | 替换为 | 占位符 | 替换为 |
|---|---|---|---|
| `__token__` | 用户 token（未登录空串） | `__theme__` | `light` / `dark` |
| `__userId__` | 用户 ID | `__lang__` | 语言（同 2.2 映射） |
| `__pathLang__` | 路径用语言（如 `zh-hans`） | `__env__` | 环境（如 `qa`） |
| `__platform__` | `ios` / `android` | `__from__` | 固定 `app` |
| `__version__` | `4.23.0` | `__msxHost__` / `__h5Host__` | API host / H5 host |

示例：`https://__h5Host__/activity?lang=__lang__&theme=__theme__`

### 2.4 ⚠️ 重要：没有「状态变更通知」

App **不会**在以下情况主动通知已打开的 H5 页面：

- 用户在 App 内切换账号 / 退出登录；
- 用户切换 App 主题、语言。

H5 侧应对策略：

- 发起涉及登录态的操作前，**重新调 `userToken` 取最新值**，不要缓存首次读取的结果；
- 页面可见时（`visibilitychange`）可重新拉取用户数据；
- 接口返回 401/未登录时，引导重新登录（见 4.3）。

## 3. 控制容器行为：URL 参数

H5 在自身 URL 上拼参数即可控制原生容器：

| 参数 | 效果 |
|---|---|
| `?hidNav=true/false` | 声明原生导航栏显隐（H5 自绘头部时用），见 3.1 |
| `?shouldFullScreen=true` | 横屏全屏（行情大图等场景） |
| `?externalBrowser=true` | 该链接改用系统浏览器打开（会弹一次确认框） |
| `?backToFinish=true` | App 导航栏返回和系统返回直接关闭整个 WebView，即使网页还有历史。H5 自绘返回如需直接关闭，调用 `webClose` |

示例：详情页自绘头部 → `https://h5.xxx.com/detail?id=1&hidNav=true`

### 3.1 导航栏显隐（hidNav）

- **参数位置**：参数名固定为 `hidNav`。支持常规 query（`?hidNav=true`）与 hash 路由（`#/detail?hidNav=true`）。两处同时声明时，常规 query 优先；
- **三态语义**：`true` 表示 H5 自绘头部，`false` 表示保留 App 导航栏。入口未声明默认使用 App 导航栏，容器内跳转未声明时继承当前状态；
- **SPA 场景**：容器已自动监听 `pushState`/`replaceState`/`hashchange` 路由变化并解析新 URL 的 hidNav 参数，**H5 只需在路由 URL 上带参数即可，无需主动上报**；
- **布局**：导航栏隐藏后，H5 自绘头部直接画在视口顶部即可，容器已处理状态栏避让，**不需要**自行垫状态栏高度；
- 不改 URL 的场景（组件切换、弹层）可用 `dsBridge.call('hidNav', true/false)` 直接声明，见 4.8。
- 对于 `hidNav=true`，加载和主文档失败时由 App 的左侧箭头负责退出。当前主文档成功完成后，移除原生箭头和遮罩，由 H5 头部负责返回，进度条独立淡出。浏览器提前上报 100% 时，进度条保持在 99% 等待完成回调。
- Pre-IPO 的宽屏和窄屏自绘布局都应提供返回入口。Duo 展开和折叠使用相同交接协议，H5 头部对齐容器处理安全区后的正文顶部。
- 对于 `hidNav=false` 或默认使用 App 导航栏的入口，App 左侧箭头持续可用。两种模式的失败、重试、图标对齐和验收标准见 [App 与 H5 共建开发规范](./App与H5共建开发规范.md#返回入口与加载状态)。
- 调试工具的通用 WebView 耗时看板分别显示主文档 `DOMContentLoaded` 和 `onPageFinished` 的耗时。两个值以同一次导航的计时起点为基准。DOM 就绪仅用于本地诊断，遮罩和返回箭头仍按原有文档完成条件交接。

## 4. 调用 App 功能（函数清单与示例）

### 4.1 关闭页面 / 返回

```js
// 关闭整个 WebView 页面
dsBridge.call('webClose', '');

// 页内后退（H5 有历史栈时退回上一页，无历史时不动作）
dsBridge.call('handleBack', '');
```

另有备用通道（效果同 `webClose`）：

```js
window.jc_h5 && window.jc_h5.postMessage(JSON.stringify({ type: 'webClose' }));
```

### 4.2 跳转 App 内部页面

```js
dsBridge.call('appRoute', {
  path: '/futures',              // 必填，App 内部路由路径
  params: 'symbol=BTC-USDT'      // 可选，query 字符串（a=1&b=2）
});
```

- `path` 必须是 App 已注册的路由（常用：`/trade/spot`、`/futures`、`/wallets`、`/finance`、`/market/spot` 等），完整清单找 App 侧索取（`lib/msx_uri_routers.dart`）；
- 传错路径没有任何反馈，跳转前请与 App 侧确认路径可用。

### 4.3 引导登录

无专用函数，通过 `appRoute` 跳登录页：

```js
dsBridge.call('appRoute', { path: '/account/login' });
```

登录完成后 App 会回到当前页，H5 需重新调用 `userToken` 获取新 token。

### 4.4 保存图片到相册

```js
// 推荐使用（结果语义明确）
dsBridge.call('OuterH5DownloadImg', { imageBase64: '<纯base64>' }, function (ret) {
  if (ret === 'success') { /* 提示保存成功 */ }
  else { /* ret === 'error'，提示失败 */ }
});

// 旧接口（成功失败回调都是空串，无法区分结果，新页面勿用）
dsBridge.call('downloadImg', { imageBase64: '<纯base64>' }, function (ret) {});
```

### 4.5 分享（推荐 shareV2）

#### shareV2（推荐）

通过 `hasNativeMethod('shareV2')` 探测能力；旧版本不支持时**不降级、不展示入口**。`kJsBridgeVersion` 保持 `4.23.0`，不能靠版本号判断。

```js
var canShareV2 = typeof dsBridge !== 'undefined'
  && typeof dsBridge.hasNativeMethod === 'function'
  && dsBridge.hasNativeMethod('shareV2');

if (canShareV2) {
  // 1. 分享文案
  dsBridge.call('shareV2', {
    type: 'text',
    content: '宣传语', // 留空则使用本地化默认宣传语
    url: 'https://example.com/page',
  }, function (ret) {
    // 'success' | 'error'（success 仅表示弹窗已展示）
  });

  // 2. 分享图片
  dsBridge.call('shareV2', {
    type: 'image',
    content: '宣传语',
    imageBase64: '<base64>', // 完整海报原图，不超过 8MiB / 8192px / 1200万像素
    url: 'https://example.com/page',
  }, function (ret) {});
}
```

#### share（旧接口，逐步废弃）

```js
dsBridge.call('share', { imageBase64: '<纯base64>' }, function (ret) {
  // ⚠️ 成功失败都回调空串，无法区分结果；新页面请优先使用 shareV2
});
```

### 4.6 调起扫码

```js
dsBridge.call('requestOuterH5ScanResult', '', function (ret) {
  if (ret === 'error') { /* 二维码内容不是合法 JSON */ return; }
  var result = JSON.parse(ret); // {"UID":"12345","amount":"100.5"}
});
```

约束与坑：

- 二维码内容**必须是含 `UID`、`amount` 字段的 JSON**，否则回调 `'error'`；其他字段不透传；
- ⚠️ **用户取消扫码时不触发任何回调**，页面需自行兜底（如按钮重置、超时提示）。

### 4.7 埋点

```js
dsBridge.call('track', { /* ... */ }); // ⚠️ 当前为空实现，不要依赖
```

### 4.8 导航栏显隐（hidNav）

适用于页面 URL 无法携带 `hidNav` 参数的场景（SPA 内部组件切换、弹层、不改变 URL 的状态变化）：

```js
dsBridge.call('hidNav', true);  // 隐藏原生导航栏（H5 自绘头部接管）
dsBridge.call('hidNav', false); // 恢复显示原生导航栏
```

- 参数兼容布尔与字符串（`true` / `'true'` / `'1'` 均视为隐藏）；
- 如果路由 URL 能带参数，**优先用 URL 带参**（见 3.1），容器会自动监听路由变化，无需手动调用；
- 该调用立即生效；页面返回上一页时容器会按 URL hidNav 重置，H5 在返回前应自行恢复显隐状态。

## 5. 常见场景速查

| 场景 | 做法 |
|---|---|
| 判断登录态 | `getCookie('token')` 或 `dsBridge.call('userToken','')`，空串即未登录 |
| 未登录去登录 | `appRoute` 跳 `/account/login`，回来重新取 token |
| 接口带登录态 | 自己从 Cookie/`userToken` 读取后放 header，**App 不会自动给 H5 请求加任何 header** |
| 适配深色模式 | 首屏读 Cookie `theme`；运行中变化无法感知，敏感页面可在 `visibilitychange` 时重读 |
| 隐藏原生导航栏 | 路由 URL 加 `hidNav=true`（SPA 也会自动生效）；不改 URL 的场景用 `dsBridge.call('hidNav', true)`，见 3.1/4.8 |
| 打开外部链接 | 链接加 `externalBrowser=true`，或引导用户复制（会弹确认框） |
| 跳回 App 首页/其他 Tab | `appRoute` 对应路径 |
| 保存海报图 | `OuterH5DownloadImg` |
| 扫码 | `requestOuterH5ScanResult`（注意取消无回调） |

## 6. 注意事项汇总（避坑清单）

1. **没有 `window.token` / `localStorage` 注入**：登录态只走 Cookie 或 `userToken`，不要假设 window 上有任何 App 注入的变量。
2. **没有状态变更事件**：切账号、切主题、切语言都不会通知 H5，见 2.4。
3. **`share`、`downloadImg` 回调无法区分成功失败**，新页面用 `OuterH5DownloadImg`。
4. **扫码取消无回调**，必须做兜底。
5. **`appVersion` 是构建号**（如 `102`）不是版本名；**`appPlatform` 大小写不一致**（`Android` / `ios`），判断时忽略大小写。
6. **`appRoute` 跳错路径无提示**，路由路径务必先与 App 侧确认。
7. **`userAssistCoin`（辅助币种）当前恒为空串**，原生未赋值，不要用。
8. **不在 App 内时桥调用静默返回空值（不报错）**，H5 需兼容纯浏览器环境（用 UA 判断隐藏相关入口或降级），关键逻辑不要只靠「调用没异常」来假设处于 App 内。
9. **Android 上 `<input type="file">` 只支持从相册选图**。
10. 页面销毁由 App 控制，**不要依赖 `beforeunload`** 做关键数据提交。

## 7. 联调自测清单

提测前建议逐项过一遍：

- [ ] 浏览器单独打开页面不报错（桥调用已判 `isInApp`）
- [ ] App 内未登录打开：token 为空，页面表现符合预期
- [ ] App 内登录后打开：能取到 token / userId
- [ ] 深色 / 浅色主题下页面样式正确
- [ ] 多语言下页面文案正确（至少 `cn` / `zh-HK` / `en`）
- [ ] 涉及跳转 App 页面的路径已与 App 侧确认
- [ ] 保存图片 / 扫码等异步功能的成功、失败、取消三种路径都有处理
- [ ] 自绘头部的页面：路由 URL 带 `hidNav=true` 后原生导航栏正确隐藏、返回入口正确恢复；未带参数的页面导航栏保持原状
