# 麦点功能 Flutter 迁移技术方案

> **状态**：方案定稿（准备实施阶段，本文档不含业务代码修改）。  
> **依据**：RN 项目 `../mystks_react_native` 源码深入比对 + Flutter 项目工程现状核对 + 团队提交与质量规范（`docs/commit-message-convention.md`、`AGENTS.md`）。  
> **核心决策**：
> 1. 富文本渲染选型：确定选用最优方案 **`flutter_widget_from_html`**（开箱即用支持 HTML 复杂表格与超宽滚动，免去移植与自维护 300+ 行矩阵算法）；
> 2. 文件与类名规范：模块命名统一显式包含 **`NewsPoint`**（即 `msx_news_point_*` 系列）；
> 3. 提交与交付规范：严格落实团队 Commit 规范，将实施拆解为 **5 个独立原子步骤**，杜绝超大提交（每次改动 $\le 400$ 行且文件 $\le 6$ 个），每步配套对应单测。

---

## 1. 结论摘要

- **定位与命名**：“麦点”在 RN 中对应的是**投研资讯文章模块**，后端 API 命名空间为 `m_point`，RN 内部称作 `News`。本次 Flutter 迁移统一以 **`NewsPoint`**（`msx_news_point_*`）作为文件、类名与路由命名标识，多语言键维持 `news_m_point_title` / `personal_center_maipoint` / `search_tab_m_point` 语义。
- **业务精简范围**：真正在用的业务范围非常明确，为 **2 个页面 + 2 个核心接口**（列表置顶 `classify-position` + 文章详情 `detail`）。`src/api/news.js` 中其余 9 个接口在 RN 客户端内并无调用方，不在本次迁移范围。
- **富文本方案选型（方案 A: `flutter_widget_from_html`）**：
  - 相较于利用现有 `flutter_html 3.0.0` 并耗时 1~1.5 天移植 RN 的 310 行 `articleTableLayout.js` 占位矩阵算法，选用 **`flutter_widget_from_html`** 可以原生支持 HTML 表格（包括 `colspan`、`rowspan`、自动网格边框与横向滚动），同时原生支持图片自定义占位加载与超链接拦截，开发效率最高、可维护性最好。
- **端内入口补全**：
  1. 个人中心：在功能区补全“麦点”入口；
  2. 搜索模块：对现有 `msx_search_page.dart` 中 Insights（mpoint）分类结果补上 `onTap` 跳转文章详情页。
- **提交控制与工期**：通过 5 步分步开发，整体开发与测试验证工期优化为 **4–5 人天**，每次提交严格控制规模，满足 Code Hero 与团队提交规范。

---

## 2. 功能范围与业务入口

| 入口 | 触发行为 | 对应位置 | 登录要求 |
| :--- | :--- | :--- | :---: |
| **个人中心 → "麦点"** | `openNewsPointList()` | `msx_personal_center_page.dart` | 无（公开页面） |
| **首页/行情页搜索 → 麦点结果** | `openNewsPointDetail(id)` | `msx_search_page.dart` | 无（公开页面） |
| **搜索页 Tab "麦点/Insights"** | 点击条目展示标题、摘要、时间 | `msx_search_page.dart:240` | 无（公开页面） |

**页面清单**：
1. **麦点资讯列表页**：`MSXNewsPointPage`（路由 `/news_point`）；
2. **麦点文章详情页**：`MSXNewsPointDetailPage`（路由 `/news_point/detail?id=`）。

---

## 3. 架构与目录设计（贯彻 `NewsPoint` 命名规范）

遵循 Flutter 项目现有前缀与模块分层架构，所有文件统一携带 `news_point`，类名前缀为 `MSXNewsPoint`：

```text
lib/
├── msx_apis/msx_news_point/                              # 网络数据层
│   ├── msx_news_point_repository.dart                    # 麦点 API 仓库 (对接 /api/v1/m_point/...)
│   ├── msx_news_point_model.dart                         # 列表与分类分组实体
│   ├── msx_news_point_model.g.dart                       # JSON 序列化生成代码
│   ├── msx_news_point_detail_model.dart                  # 文章详情实体 (标题、摘要、HTML正文等)
│   └── msx_news_point_detail_model.g.dart
│
├── msx_news_point/                                       # 业务表现与逻辑层
│   ├── msx_news_point_routers.dart                       # 路由注册与 open() 静态导航工具
│   ├── controllers/
│   │   ├── msx_news_point_list_controller.dart           # 列表页 GetX 控制器 (下拉刷新、ticket防旧覆盖)
│   │   └── msx_news_point_detail_controller.dart         # 详情页 GetX 控制器 (tag以文章ID隔离实例)
│   ├── views/
│   │   ├── msx_news_point_page.dart                      # 麦点列表页
│   │   ├── msx_news_point_detail_page.dart               # 麦点文章详情页 (CustomScrollView 顺滑排版)
│   │   └── widgets/
│   │       ├── msx_news_point_item_widget.dart           # 文章条目卡片 (104x104封面+单行标题+双行摘要)
│   │       ├── msx_news_point_skeleton_widget.dart       # 列表与详情骨架屏
│   │       ├── msx_news_point_html_widget.dart           # 封装 flutter_widget_from_html
│   │       └── msx_news_point_related_widget.dart        # 底部相关文章流组件
│   └── utils/
│       ├── msx_news_point_helper.dart                    # HTML实体反转义、图片 CDN 域名替换
│       ├── msx_news_point_time_helper.dart               # 相对时间计算 (可注入时钟便于单测)
│       └── msx_news_point_url_interceptor.dart           # 站内行情链接与应用内 WebView 拦截器
```

---

## 4. 核心关键技术设计

### 4.1 富文本渲染选型：`flutter_widget_from_html`（方案 A）

#### 为什么是综合最优？
- **表格开箱即用**：内置对 HTML `<table>`、`<tr>`、`<td>`、`<th>`、`colspan`、`rowspan` 的完整支持，无需在 Flutter 端自建布局树或编写 300 多行矩阵算法。
- **宽表横向滚动**：天然支持水平滚动容器包裹，保证超宽复杂表格在移动端体验顺畅。
- **无侵入图片缓存**：使用 `customWidgetBuilder` 拦截 `img` 标签，直接无缝对接项目现存的 `CachedNetworkImage`，可控占位图与高宽比。
- **精细的主题适配**：配合 `customStylesBuilder` 注入 `context.cvColors()`，实现浅色（`#111111`）与深色（`#fafafa`）文字、各级标题（`h1~h6`）、引用块（`blockquote`）与代码块（`code/pre`）的自适应。

### 4.2 HTML 预清洗与域名替换（`MSXNewsPointHelper`）
在富文本编译前，统一经过纯函数清洗：
1. **实体反转义**：将后端返回的 Unicode 转义字面量（`\u003c` $\rightarrow$ `<`，`\u003e` $\rightarrow$ `>`，`\u0026` $\rightarrow$ `&`）安全还原；
2. **静态域名规范化**：将可能存在的历史不可达域名 `https://mystonks.org` 和 `https://testv2.test9529.xyz` 替换为加速 CDN `https://app1.fdahuiugga2da9cc.com`。

### 4.3 站内深度链接与安全拦截（`MSXNewsPointUrlInterceptor`）
拦截富文本中的所有 `<a>` 标签点击，防止用户被误拉起到系统浏览器：
```mermaid
flowchart TD
    A["用户点击文章内链接"] --> B{"URL Scheme 是否为 http/https"}
    B -- 否: 非法/未知协议 (javascript/file等) --> C["安全丢弃，不予执行"]
    B -- 是 --> D{"是否匹配内部域名<br/>(msx.com / www.msx.com / x.msx.com)"}
    D -- 是: 深度行情内链 --> E{"提取 URL 路径并解析 Symbol"}
    E -- "现货: /trade/rwa/spot/:symbol 或 /stock-details/:symbol" --> F["跳转原生 RWA 现货 K 线行情页"]
    E -- "合约: /trade/rwa/contract/:symbol 或 /contract-trading/:symbol" --> G["跳转原生合约交易详情页"]
    D -- 否: 外部链接或活动页 --> H["调用 App 内通用 WebView 页面打开 (pushToWebView)"]
```

### 4.4 友好时间展示规范（`MSXNewsPointTimeHelper`）
针对 `ctime`（支持秒与毫秒时间戳）：
- `diff < 1 小时`：展示本地化“刚刚发布”（`stonks_mypoint_just_now`）；
- `1 小时 <= diff < 24 小时`：使用带占位符的本地化文案，显示 `{hours} 小时前发布`；
- `diff >= 24 小时`：展示本地化标准日期时间 `YYYY-MM-DD HH:mm`。
- 函数支持可选入参 `DateTime? now`，保证时间边界与跨天测试 100% 可重现。

---

## 5. Git 提交规范与规避超大提交拆解

为完全符合 `docs/commit-message-convention.md` 及 Code Hero 质量指标（超大提交率 $\le 3\%$、行为变更必须配套单测、单次提交新增行数 $< 1000$ 行、改动文件 $< 40$ 个），将麦点功能实现划分为 **5 个原子化实施步骤**：

```mermaid
flowchart LR
    Step1["步骤 1<br/>依赖与核心工具<br/>(~180行 / 5文件)"] --> Step2["步骤 2<br/>数据层与模型<br/>(~220行 / 5文件)"]
    Step2 --> Step3["步骤 3<br/>富文本组件与卡片<br/>(~260行 / 4文件)"]
    Step3 --> Step4["步骤 4<br/>页面与控制器流转<br/>(~350行 / 5文件)"]
    Step4 --> Step5["步骤 5<br/>全局入口与多语言<br/>(~80行 / 4文件)"]
```

---

### 步骤 1：引入依赖与核心基础工具类
- **变更内容**：
  - 在 `pubspec.yaml` 中新增 `flutter_widget_from_html` 依赖；
  - 实现 `MSXNewsPointHelper`（HTML 反转义、CDN 域名映射）；
  - 实现 `MSXNewsPointTimeHelper`（注入式时间格式化）；
  - 实现 `MSXNewsPointUrlInterceptor`（站内行情与外部 WebView 拦截）。
- **文件清单**：
  - `pubspec.yaml`
  - `lib/msx_news_point/utils/msx_news_point_helper.dart`
  - `lib/msx_news_point/utils/msx_news_point_time_helper.dart`
  - `lib/msx_news_point/utils/msx_news_point_url_interceptor.dart`
  - `test/msx_news_point/msx_news_point_helper_test.dart`
  - `test/msx_news_point/msx_news_point_url_interceptor_test.dart`
- **代码规模**：约 6 个文件，新增约 180 行。
- **预拟 Commit Message**：
  ```text
  feat(news-point): 新增麦点模块基础工具与链接拦截器

  背景：
  启动麦点（NewsPoint）模块迁移，需先构建 HTML 文本清洗、时间计算与深度链接拦截工具。

  修改内容：
  - 引入 flutter_widget_from_html 依赖
  - 新增 MSXNewsPointHelper 处理实体还原与 CDN 域名替换
  - 新增 MSXNewsPointTimeHelper 处理相对时间展示
  - 新增 MSXNewsPointUrlInterceptor 解析站内现货、合约交易链接与外链
  - 补充工具类配套单元测试

  影响范围：
  仅限于 msx_news_point 工具类，不影响现有业务。
  ```

---

### 步骤 2：数据层 API 与模型构建
- **变更内容**：
  - 编写 `MSXNewsPointRepository`，对接 `/api/v1/m_point/classify/classify-position` 与 `/api/v1/m_point/article/detail`；
  - 编写数据模型实体（支持容错降级，对空数组、缺失标题安全处理）。
- **文件清单**：
  - `lib/msx_apis/msx_news_point/msx_news_point_repository.dart`
  - `lib/msx_apis/msx_news_point/msx_news_point_model.dart`
  - `lib/msx_apis/msx_news_point/msx_news_point_model.g.dart`
  - `lib/msx_apis/msx_news_point/msx_news_point_detail_model.dart`
  - `lib/msx_apis/msx_news_point/msx_news_point_detail_model.g.dart`
  - `test/msx_news_point/msx_news_point_repository_test.dart`
- **代码规模**：约 6 个文件，新增约 220 行。
- **预拟 Commit Message**：
  ```text
  feat(news-point): 新增麦点资讯模块数据层及实体模型

  背景：
  对接后端麦点（m_point）系列接口，为后续列表与详情页面提供数据源。

  修改内容：
  - 新增 MSXNewsPointRepository，封装分类置顶与文章详情网络请求
  - 定义 MSXNewsPointModel 与 MSXNewsPointDetailModel 实体并配置解析容错
  - 增加数据反序列化与 Mock 接口调用单元测试

  影响范围：
  新增网络数据层，不影响其他业务模块。
  ```

---

### 步骤 3：富文本方案 A 渲染组件与基础卡片
- **变更内容**：
  - 基于 `flutter_widget_from_html` 封装 `MSXNewsPointHtmlWidget`（支持 HTML 表格横向滑动、`CachedNetworkImage` 图片占位与主题自适应）；
  - 封装列表文章条目卡片 `MSXNewsPointItemWidget` 与骨架屏。
- **文件清单**：
  - `lib/msx_news_point/views/widgets/msx_news_point_html_widget.dart`
  - `lib/msx_news_point/views/widgets/msx_news_point_item_widget.dart`
  - `lib/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart`
  - `test/msx_news_point/msx_news_point_item_widget_test.dart`
- **代码规模**：约 4 个文件，新增约 260 行。
- **预拟 Commit Message**：
  ```text
  feat(news-point): 封装麦点富文本渲染组件与文章卡片

  背景：
  麦点文章包含复杂表格与图文混排，需封装统一的高性能富文本及文章卡片组件。

  修改内容：
  - 基于 flutter_widget_from_html 封装 MSXNewsPointHtmlWidget
  - 实现 HTML 复杂表格横向滚动支持与深浅色模式样式映射
  - 集成 CachedNetworkImage 图片占位与点击事件拦截
  - 新增文章条目卡片与骨架屏组件
  - 补充文章卡片渲染与文本截断测试

  影响范围：
  新增麦点通用 UI 组件，不影响其他已有页面。
  ```

---

### 步骤 4：列表页与详情页完整业务装配
- **变更内容**：
  - 实现 `MSXNewsPointListController` 与 `MSXNewsPointPage`（支持分组展示、下拉刷新、错误重试）；
  - 实现 `MSXNewsPointDetailController` 与 `MSXNewsPointDetailPage`（`CustomScrollView` 顺滑排版、tag 实例隔离防串数据）；
  - 补齐 Controller 状态流转单元测试。
- **文件清单**：
  - `lib/msx_news_point/controllers/msx_news_point_list_controller.dart`
  - `lib/msx_news_point/controllers/msx_news_point_detail_controller.dart`
  - `lib/msx_news_point/views/msx_news_point_page.dart`
  - `lib/msx_news_point/views/msx_news_point_detail_page.dart`
  - `lib/msx_news_point/msx_news_point_routers.dart`
  - `test/msx_news_point/msx_news_point_controllers_test.dart`
- **代码规模**：约 6 个文件，新增约 350 行。
- **预拟 Commit Message**：
  ```text
  feat(news-point): 实现麦点资讯列表页与详情页业务流转

  背景：
  完成麦点核心页面与控制器的端到端搭建，支持文章分类浏览、阅读详情与重试。

  修改内容：
  - 新增 MSXNewsPointListController 与 MSXNewsPointPage 列表页
  - 新增 MSXNewsPointDetailController 与 MSXNewsPointDetailPage 详情页
  - 详情页采用 CustomScrollView 统一滚动排版，Controller 按 ID 隔离实例
  - 补充 Controller 状态流转与 ticket 并发防旧覆盖单元测试

  影响范围：
  新增麦点独立页面，生命周期随页面退出自动销毁。
  ```

---

### 步骤 5：全局业务入口对接与多语言补全
- **变更内容**：
  - 个人中心（`MSXUserCenterRowType`）接入“麦点”入口；
  - 全局搜索面板（`msx_search_page.dart`）接入麦点点击详情导航；
  - 补齐本地化多语言资源（5 种语言 ARB）并重新生成代码。
- **文件清单**：
  - `lib/msx_biz/msx_main/msx_personal_center/msx_personal_center_page.dart`
  - `lib/msx_biz/msx_main/msx_search/msx_search_page.dart`
  - `lib/l10n/intl_*.arb`（5 个文件新增文案）
  - `test/msx_news_point/msx_news_point_entry_test.dart`
- **代码规模**：约 4~5 个代码文件，新增约 80 行。
- **预拟 Commit Message**：
  ```text
  feat(news-point): 对接个人中心与全局搜索入口

  背景：
  打通麦点资讯模块在个人中心功能入口与全局搜索结果中的导航流转。

  修改内容：
  - 个人中心功能区新增麦点（NewsPoint）入口与图标映射
  - 全局搜索面板 Insights（mpoint）结果项增加点击打开详情页逻辑
  - 补齐五种语言 ARB 本地化文案并重新生成国际化索引
  - 补充入口跳转行为测试

  影响范围：
  个人中心与搜索面板条目分发，不影响既有其他搜索与入口逻辑。
  ```

---

## 6. 测试与交付质量保证

### 6.1 单元测试清单（`test/msx_news_point/`）
- `msx_news_point_helper_test.dart`：断言 `\u003c` 等 HTML 实体解码、图片 CDN 域名规范化替换；
- `msx_news_point_time_test.dart`：断言注入时钟下“刚刚发布”、“N小时前”、跨天标准日期解析；
- `msx_news_point_url_interceptor_test.dart`：断言现货链接、合约链接、外部链接、非法 scheme 的解析分支；
- `msx_news_point_model_test.dart`：断言空数组、缺失字段、无标题文章丢弃、非数字 ctime 容错；
- `msx_news_point_controllers_test.dart`：断言 Loading $\rightarrow$ Success $\rightarrow$ Failed 状态迁移，以及 ticket 机制防止旧网络回调覆盖新结果；
- `msx_news_point_entry_test.dart`：断言从搜索结果点击有效 ID 跳转详情、非法 ID 提示拦截。

### 6.2 本地验证执行要求
每个提交前必须运行并确认以下指令通过：
```bash
# 1. 运行相关单测
fvm flutter test test/msx_news_point/

# 2. 代码静态分析
fvm dart analyze lib/msx_news_point/ lib/msx_apis/msx_news_point/

# 3. 新建文件格式化 (不全量格式化旧文件)
fvm dart format lib/msx_news_point/ lib/msx_apis/msx_news_point/ test/msx_news_point/
```

---

## 7. 待确认事项跟踪清单

在正式实施步骤 2（接口请求）与步骤 5（入口注册）前，核对以下 5 项：
1. **搜索结果字段对接**：确认当前 Flutter 接口 `/ex/search/public/search?tab=mpoint` 返回的实体中是否包含文章 ID（若缺失需协调后端补齐，或在搜索页取对应字段）；
2. **公开接口遭遇过期 Token**：核实 `/api/v1/m_point/*` 在本地带过期 Token 时后端是否会误报 401，保证未登录和退出登录态下依然能正常访问；
3. **静态资源域名确认**：确认 `app1.fdahuiugga2da9cc.com` 是否为当前最新免翻墙静态资源 CDN，域名支持配置化；
4. **行情 Symbol 映射格式**：确认文章链接 `/trade/rwa/spot/{SYMBOL}` 中的 symbol 对应到 Flutter `kLineMainPageV2` 时是否需要做大小写或下划线格式转换；
5. **深链配置**：若运营有外部投放需求，确认深链 Path 后按规定录入 `routes_config.yaml` 重新生成。

---

## 8. 实施进度与工期评估

| 阶段 | 对应提交 | 核心产出 | 预估工期 |
| :--- | :--- | :--- | :---: |
| **阶段 1** | 步骤 1 | 引入 `flutter_widget_from_html`，封装并单测 HTML清洗、时间计算与链接拦截器 | 0.5 天 |
| **阶段 2** | 步骤 2 | `MSXNewsPointRepository`、数据模型实体、Mock 单测 | 0.5 天 |
| **阶段 3** | 步骤 3 | `MSXNewsPointHtmlWidget`、文章卡片、骨架屏、Widget 测试 | 1.0 天 |
| **阶段 4** | 步骤 4 | 列表页、详情页、GetX 控制器、并发安全流转单测 | 1.5 天 |
| **阶段 5** | 步骤 5 | 个人中心接入、搜索面板接入、5 语 ARB 本地化、端到端人工验证 | 1.0 天 |
| **合计** | **5 个独立原子提交** | **完整麦点资讯模块高质量交付（零超大提交）** | **4.5 天** |
