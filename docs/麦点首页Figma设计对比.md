# 麦点首页 Figma 设计对比

- 设计稿：[MSX-Web · APP · 白-麦点-首页-未连接钱包 · Light](https://www.figma.com/design/FDhckG4IiIXfrtbaEqKcR6/MSX-Web?node-id=16235-27181)（节点 `16235:27181`，390 × 4367）
- 对比代码：分支 `feat/news_point`，`lib/msx_news_point/views/` 下首页、快讯时间流、分类弹窗、搜索页、Section 列表页、文章详情页及 `views/widgets/` 下相关组件（第 10–14 节为首页以外的页面）
- 对比方式：逐区块拉取 Figma 标注（`get_design_context`），与代码中的尺寸、字号、字重、颜色和间距逐项比对；未在模拟器上做截图叠图，像素级偏差以标注数值为准
- 对比日期：2026-11-06

## 结论摘要

- **颜色**：一致。浅色主题下 `textFirst #0d0e0f`、`textSecond #87909f`、`textThird #a2a9b6`、`bgSecond #f7f8fa`、`borderSubtle #ebedf1` 与设计变量完全对应；字体同为 Switzer。
- **结构与交互**：一致。导航栏 → 行情信息条 → 分类行 → Hero 轮播 → 区块（横滑精选 / 右图卡 / 要闻盒）的顺序、各区块 More 入口和作者头像 meta 均已实现。
- **主要偏差**：字号普遍小 1px、区块间距偏小、右图卡缩略图尺寸与对齐方式不同、要闻盒内边距与圆点样式不同、精选卡片宽高比不同。
- **处理进度（2026-11-06）**：高优先级项已全部按设计稿修改，表中标为「已修复」，「当前实现」列为修改后的值；中优先级项除 Hero 品牌 Logo 与关键词标签变体外已修改（原因见对应行）；顺带对齐了同一行代码里的部分低优先级项；其余低优先级项尚未处理。
- **其他页面（2026-11-06 至 2026-11-09）**：快讯时间流、分类切换弹窗、搜索页、Section 列表页、文章详情页已按对应浅色画板对齐，未修改项及原因见第 10–14 节；搜索页最近搜索胶囊宽度缺陷已修复并补充回归测试。
- **设计有、代码无**：精选卡片的「关键词标签」变体（以标签替代摘要）。

优先级说明：**高** = 肉眼明显、影响整体观感；**中** = 局部可见；**低** = 1–2px 级细节。

## 1. 页面整体间距

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 导航栏 → 信息条 | 间距 4 | 4 | 低 · 已修复（与下一项同处修改） |
| 信息条 → 分类行 | 间距 8 | 8（无标的时信息条连同留白一起隐藏） | 中 · 已修复 |
| 分类行 → Banner | 8 | 8 | 一致 |
| 轮播指示器 → 首个区块标题 | 40 | 40（区块标题顶部 padding） | 高 · 已修复 |
| 区块与区块之间 | 40 | 40 | 高 · 已修复 |
| 区块标题 → 区块内容 | 16 | 16 | 中 · 已修复（与上两项同处修改） |

涉及文件：`msx_news_point_section_header.dart`（已改为 `EdgeInsets.fromLTRB(16, 40, 16, 16)`）；信息条上下间距已在 `msx_news_point_page.dart` 处理。

## 2. 导航栏（`16235:27812`）

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 标题字号 / 字重 | 18 / Medium(500)，行高 1.3 | 18 / w500 / 1.3 | 中 · 已修复 |
| 返回图标 | 20px `arrow-left-1`（细线 chevron） | `Icons.arrow_back_ios_new` 20 | 低 |
| 实现方式 | — | 页面内原生 `AppBar`，未复用项目 `MSXJCAppBar` | 低（建议统一） |

## 3. 行情信息条（`16235:27186`）

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 高度 / 背景 | 48 / `bg/secondary` | 48 / `bgSecond` | 中 · 已修复 |
| 左内边距 | 12 | 12（每项左右各 12） | 低 · 已修复 |
| 标的间距 | 24 | 12 + 12 = 24 | 一致 |
| 图标尺寸 | 24（圆形白底） | 24 | 中 · 已修复 |
| 图标 → 代码 | 8 | 8 | 低 · 已修复 |
| 代码字号 / 字重 | 14 / Medium | 14 / w500 / 1.3 | 中 · 已修复 |
| 代码 → 价格 | 16 | 16 | 中 · 已修复 |
| 价格字号 / 字重 | 14 / Medium | 14 / w500 / 1.3 | 中 · 已修复 |
| 价格 → 趋势图标 | 8 | 8 | 低 · 已修复 |
| 趋势图标 | 20px `trend-down` 设计图标 | 复用项目同款 `assets/images/icon/trend_up/down.svg`（与 Figma 路径一致），20px，按涨跌色着色；平盘设计稿无图标，沿用 `Icons.trending_flat` 20 | 中 · 已修复 |
| 价格颜色 | 跌 `#ef4444` | 跟随用户涨跌色设置 `negative` | 一致（代码更完整） |

## 4. 分类选择行（`16332:29253`）

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 高度 | 44 | 44（`MSXNewsPointCategoryBar.height`，分类弹窗标题行同步使用） | 低 · 已修复（随分类弹窗一起对齐） |
| 分类名字号 / 字重 | 16 / Medium | 16 / w500 / 1.3 | 中 · 已修复 |
| 名称 → 展开箭头 | 8 | 4 | 低 |
| 展开箭头 | 16px `arrow-down-s-line` | `Icons.keyboard_arrow_down` 20 | 低 |
| 搜索图标 | 20px，右边距 16 | `Icons.search` 20，IconButton + 4（图标未替换） | 低 · 已修复尺寸 |

## 5. Hero 轮播（`16235:27302`）

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 左右边距 / 卡片宽 | 20 / 350 | 20 / 屏宽 − 40（350） | 中 · 已修复 |
| 高度 | 固定 170（宽高比约 2.06:1） | 宽 × 0.46（358 时约 165） | 低 |
| 圆角 | 12 | 12 | 一致 |
| 阴影 | `0 4 7 rgba(17,18,20,0.08)` | 无 | 低 |
| 品牌区 | 左 20、上 16，MSX Logo 图片（约 41 × 14） | 左 16、上 16，`brand` 文本 12 / w600 | 中 · 未修改：品牌内容由接口 `brand` 字段下发，改为固定 Logo 会改变数据展示行为，需产品确认 |
| 标题 | 18 / Semibold(600)，行高 1.3，顶部 42，宽约 136 | 18 / w600 / 1.3，品牌下 8，右侧预留 40% 宽 | 中 · 已修复字重与行高（位置与宽度未改） |
| 胶囊按钮 | 左 20、上 135，高 19，圆角 12，文字 10 / Medium 黑 | 底部对齐，padding 10×3，圆角 16，文字 11 | 低 |
| Banner → 指示器 | 12 | 10 | 低 |
| 指示器 | 设计系统 Carousel，12 × 4 段 | 复用 `MSXCarousel` | 一致 |

## 6. 区块标题行（各区块 `标题` 节点）

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 标题字号 / 字重 / 行高 | 20 / Semibold(600) / 1.3（高 26） | 20 / w600 / 1.3 | 高 · 已修复 |
| More 字号 / 颜色 | 14 Regular / `text/secondary #87909f` | 14 / `textSecond` / 1.3 | 中 · 已修复 |
| More → 箭头 | 4 | 4 | 低 · 已修复 |
| 箭头 | 16px `arrow-right-1`，颜色同文字体系 | `Icons.chevron_right` 16 / `textFirst`（尺寸已改，图标未替换） | 低 |

## 7. Featured Insights 横滑精选（`16235:27335`）

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 卡片宽 | 280（390 屏宽的约 72%） | 屏宽 × 280 / 390（390 时为 280） | 中 · 已修复（与封面同处修改） |
| 封面高 / 比例 | 187（约 0.668） | 卡宽 × 187 / 280（390 时为 187） | 高 · 已修复 |
| 卡片间距 | 16 | 12 | 低 |
| 内部纵向间距 | 统一 12 | 统一 12（列表高度相应改为封面 + 128） | 中 · 已修复 |
| 标题 | 16 / Medium(500) / 1.3 | 16 / w500 / 1.3 | 中 · 已修复 |
| 摘要 | 12 Regular `#87909f`，行高 1.3，两行（高 32） | 12 / `textSecond` / 1.3 | 低 · 已修复 |
| 时间 | 12 Regular `text/tertiary`，`yyyy-MM-dd HH:mm` | 11 / `textThird`，`formatAbsolute` | 低 |
| 关键词标签变体 | 第 3 张卡以标签替代摘要：底 `#f2f4f6`、padding 10×2、全圆角、12 Regular `#87909f`，标签间距 8 | **未实现** | 中 · 未修改：需确认接口是否下发关键词 |

## 8. 右图卡列表（Pre-IPO Updates / Sectors & Themes / Key Assets / Trader Insights / Beginners & Education）

参考节点：`16235:27386`、`16235:27677`。

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 缩略图尺寸 | 120 × 96，圆角 8 | 120 × 96（`kMSXNewsPointThumbWidth/Height`），圆角 8 | 高 · 已修复 |
| 文字列 ↔ 缩略图 | 间距 16，**垂直居中** | 间距 16，垂直居中 | 高 · 已修复 |
| 条目间距 | 16 | 16 | 一致 |
| 文字列内部间距 | 统一 8 | 统一 8 | 低 · 已修复 |
| 标题 | 16 / Medium，单行省略，行高 1.3 | 16 / w500，单行，行高 1.3 | 中 · 已修复 |
| 摘要 | 12 Regular `#87909f`，两行，行高 1.3 | 12 / `textSecond`，两行，行高 1.3 | 中 · 已修复 |
| meta 行 | 12 **Medium** `text/tertiary`，行高 1.3 | 12 / 默认 w400 / `textThird`，行高 16/12 | 低 |
| 作者头像 → 作者名 | 8 | 6 | 低 |
| 作者头像 | 16，底色 `bg/card`；无头像时为设计默认头像（灰底 + 主色菱形） | 16 圆形；无图时为灰底 + `image_outlined` 图标 | 低 |

## 9. 要闻盒（Market News / Earnings & Events / Recaps & Weekly）

参考节点：`16235:27430`。

| 项目 | Figma | 当前实现 | 优先级 |
| --- | --- | --- | --- |
| 容器 | `bg/secondary`，圆角 12 | `bgSecond`，圆角 12 | 一致 |
| 容器内边距 | 左右 16，上下 20 | 左右 16；上下为容器 12 + 行内 8 = 20 | 高 · 已修复 |
| 条目 ↔ 分割线 | 两侧各 16（gap 16） | 两侧各 16（行内 8 + 分割线外 8，保留整行点击区域） | 中 · 已修复（与内边距同处修改） |
| 圆点 | 5px，与标题间距 6 | 4px，间距 8 | 低 |
| 圆点对齐 | 单行居中对齐；多行对齐首行 | 固定 top 8，对齐首行 | 一致（效果相同） |
| 标题 | 14 / Medium / 行高 1.3 | 14 / w500 / 行高 20/14 | 低 |
| 标题 → 时间 | 8 | 6 | 低 |
| 时间颜色 | 12 Regular **`text/secondary #87909f`** | 12 / `textSecond`（`MSXNewsPointMetaLine` 新增可选 `color`，仅要闻盒传入，右图卡仍为 `textThird`） | 中 · 已修复 |
| 时间缩进 | 左 12（与标题文字近似对齐） | 与标题文字对齐（4 + 8 = 12） | 一致 |

## 10. 快讯时间流（`16235:29966` · APP · 市场快讯详情 · Light）

| 项目 | Figma | 当前实现 | 状态 |
| --- | --- | --- | --- |
| 导航栏标题 | 18 / Medium(500) / 1.3 | 18 / w500 / 1.3 | 已修复 |
| 日期标题 | 14 / Medium，与时间轴间距 20，分组间距 40 | 14 / w500 / 1.3，下 20；分组间 40（上一组末条底部 40） | 已修复 |
| 时间轴位置 | 圆点 5、距左 16，竖线 1px 居中，内容距圆点 20（内容左 41） | 圆点左 16、竖线居中、内容左 41 | 已修复 |
| 圆点颜色 | 主文字色 `#0d0e0f` | `textFirst`（原为 `textThird` 35% 透明度） | 已修复 |
| 竖线颜色 | `border/border #ebedf1` | `borderSubtle` | 一致 |
| 条目间距 | 40 | 40（原 24） | 已修复 |
| 内容内部间距 | 时间、标题、摘要、展开按钮之间统一 12 | 统一 12（原 6 / 8 / 8） | 已修复 |
| 时间 | 14 Regular `text/tertiary` | 14 / `textThird` / 1.3（原 12） | 已修复 |
| 标题 | 16 / Semibold(600) / 1.3 | 16 / w600 / 1.3（原行高 22/16） | 已修复 |
| 摘要 | 14 Regular `text/secondary` / 1.3，收起 3 行 | 14 / `textSecond` / 1.3，收起 3 行（原行高 20/14） | 已修复 |
| 展开 / 收起 | 14 Medium 主文字色，箭头 12，间距 4 | 14 / w500 / 1.3，箭头 12，间距 4（原 13、箭头 16、无间距） | 已修复 |
| 圆点分布 | 设计稿每组只在首条时间旁和整组末尾各有一个圆点，组内第 2 条无圆点 | 每条快讯一个圆点，竖线连到组内末条 | 未修改：设计稿圆点分布与时间轴语义不一致，需设计确认 |

涉及文件：`msx_news_point_flash_page.dart`、`widgets/msx_news_point_flash_item.dart`。

## 11. 分类切换弹窗（`16335:33242` · APP category expanded / Insights / Light）

| 项目 | Figma | 当前实现 | 状态 |
| --- | --- | --- | --- |
| 标题行高度 | 44，左右 16 | 44（复用 `MSXNewsPointCategoryBar.height`，原 48） | 已修复 |
| 标题文字 | 16 / Medium(500) / 1.3 | 16 / w500 / 1.3（原 15 / w600） | 已修复 |
| 关闭图标 | 20px `close-line` | `Icons.close` 20（原 22，图标未替换） | 已修复尺寸 |
| 列表上下内边距 | 上下 8 | 上 8、下 8 + 底部安全区（原上 0） | 已修复 |
| 选项高度 | 内边距 16 + 选中指示 24 = 56 | 56 | 一致 |
| 选项文字 | 16 Regular 主文字色 / 1.3，选中项同样为 Regular | 16 / w400 / 1.3（原 15，选中项 w600） | 已修复 |
| 选中图标 | 20px `checkbox-circle-fill` | `Icons.check_circle` 20 | 一致（图标未替换） |

涉及文件：`widgets/msx_news_point_category_panel.dart`、`widgets/msx_news_point_category_bar.dart`（分类行同步改为 44 高、搜索图标 20）。

## 12. 搜索页（`16234:26387` / `16234:27722` · APP · 搜索 / 搜索历史展开 · Light）

| 项目 | Figma | 当前实现 | 状态 |
| --- | --- | --- | --- |
| 导航栏标题 | 18 / Medium(500) / 1.3 | 18 / w500 / 1.3 | 已修复 |
| 搜索框 | 高 32、紧贴导航栏，与下方分区标题行之间无额外间距 | `MSXSearch` 改用 `medium`（32 高），上下均 0（原 40 高，上 4、下 8） | 已修复 |
| 搜索框样式 | 底 `cmpt/input #f2f4f6`、全圆角、占位 14 `text/tertiary`、Cancel 14 `text/tertiary`、间距 12 | `MSXSearch` 设计系统组件已一致 | 一致 |
| 分区标题行 | 上下 10，14 / Semibold(600) / 1.3 | 上下 10，14 / w600 / 1.3（原上 8 下 4，标题行受 48 高 IconButton 撑高） | 已修复 |
| 清空历史图标 | 18px `delete-1` | 复用项目内同款 `assets/images/icon/delete.svg`（与 Figma `delete-1` 路径一致），18px，主文字色，点击区 24（原 `Icons.delete_outline` 20） | 已修复 |
| 两个分区间距 | 16 | 16（热搜标题上 26 = 16 + 标题行内 10；无历史时为 10） | 已修复 |
| 历史胶囊 | 高 32、宽度随文字、左右 12、全圆角、底 `cmpt/btn-soft #f2f4f6`、12 / Medium | 宽度随文字收缩（最大 160 截断），高 32、左右 12、全圆角、`btnSoft`、12 / w500 / 1.3 | 已修复 |
| 胶囊宽度缺陷 | — | 修复前胶囊 `Container` 设了 `alignment`，在 `Wrap` 中撑满到最大宽度 160，短关键词也显示为宽胶囊；折叠计算按文字宽度、绘制按 160，导致折叠态实际排出 3 行。修复后绘制宽度与测量一致，超过两行时第二行末尾出现展开按钮，展开后可收起 | 已修复，补充回归测试 |
| 胶囊间距 | 横纵均 12 | 12（原 8；折叠行数计算同步使用新间距） | 已修复 |
| 展开 / 收起按钮 | 32 × 32 圆形，箭头 14 | 32 × 32 圆形，箭头 14（原 18） | 已修复 |
| 热搜行 | 高 60，左右 16，序号宽 15 + 间距 8 | 高 60，序号列 23（原上下 14 约 48 高，序号列 24） | 已修复 |
| 热搜序号 | 14 / Medium，前三名 `functional/hot #ef4444`，其余 `text/tertiary` | 14 / w500 / 1.3，前三名 `textError #ef4444`，其余 `textThird` | 一致 |
| 热搜标题 | 15 / Medium / 1.3，单行 | 15 / w500 / 1.3，单行（原 14 / w400） | 已修复 |
| 搜索结果页 | APP 分区无对应画板 | 未改动 | 未对比 |

涉及文件：`msx_news_point_search_page.dart`、`widgets/msx_news_point_history_chips.dart`。

## 13. Section 列表页（`16235:26940` 复盘前瞻 / `16235:34110` 交易员有话说 / `16235:32047` 财报大事件）

说明：APP 分区里名为「Sectors & Themes」「Earnings & Events」等的画板（`16330:*`）顶部带行情条、分类选择和 Hero，对应首页切换到某个分类后的效果（`MSXNewsPointPage`），不是区块 More 进入的 `MSXNewsPointSectionPage`；本节按只有导航栏和列表的三个画板对比。

| 项目 | Figma | 当前实现 | 状态 |
| --- | --- | --- | --- |
| 导航栏标题 | 18 / Medium(500) / 1.3 | 18 / w500 / 1.3 | 已修复 |
| 内容距导航栏 | 24 | 24（列表上 16 + 条目上 8，原 16） | 已修复 |
| 条目间距 | 16 | 16 | 一致 |
| 条目样式 | 右图卡：缩略图 120×96、标题 16、摘要 12、meta 12 | 复用首页已对齐的 `MSXNewsPointArticleCard` | 一致 |
| 日期分组标题 | 14 / Medium / 1.3，与首条间距 16，分组之间 24 | 14 / w500 / 1.3，下 8 + 条目上 8 = 16；上一条底 8 + 标题上 16 = 24（原 12+8、8+24） | 已修复 |
| 首个分组标题位置 | 距导航栏 24 | 24（列表上 16 + 标题上 8，原 16） | 已修复 |

涉及文件：`msx_news_point_section_page.dart`。

## 14. 文章详情页（`16235:26821` · APP · Light · 文章详情 · 同时存在）

| 项目 | Figma | 当前实现 | 状态 |
| --- | --- | --- | --- |
| 导航栏标题 | 18 / Medium(500) / 1.3 | 18 / w500 / 1.3 | 已修复 |
| 导航栏右侧 | 收藏（星标）+ 分享，各 20、间距 12 | 仅分享；图标改用项目内同款 `share_network.svg` 20（原 `Icons.ios_share`） | 分享已修复；文章收藏未实现，需产品确认是否本期开发 |
| 内容上边距 | 16 | 16（原 8） | 已修复 |
| 标题 | 18 / Semibold(600) / 1.3 | 18 / w600 / 1.3，最多 3 行（原 22 / w700） | 已修复 |
| 来源 · 时间 | 12 Regular `text/secondary`，与标题间距 8 | 12 / `textSecond` / 1.3（原 13 / `textThird`） | 已修复 |
| 标签 | 与来源间距 8；底 `#f2f4f6`、全圆角、左右 10 上下 2、12 Regular `text/secondary`，间距 8 | 间距 8；`btnSoft`、全圆角、10×2、12 / `textSecond` / 1.3（原间距 12、`bgSecond`、圆角 4、8×3、11 号） | 已修复 |
| 关联标的与上方间距 | 16 | 16（原 12） | 已修复 |
| 标的行 | 行高 48、上下 6、列间距 8、行间分割线 `border/subtle` | 最小高 48、上下 6、列间距 8、分割线 `borderSubtle`（原上下 12、间距 12） | 已修复 |
| 名称 / 代码 | 12 Medium 主文字色 / 10 Medium `text/secondary` | 12 / w500 / 1.3、10 / w500 / `textSecond`（原 14、11 / `textThird`） | 已修复 |
| 价格 / 涨跌幅 | 12 Medium 涨跌色，涨跌幅列宽 100 | 12 / w500 / 1.3，列宽 100（原 14 / 13、列宽 96） | 已修复 |
| 盘前标记 | 10 `text/secondary`；设计稿第二行展示盘前价格与「+7.0% (Pre-market)」 | 10 / w500 / `textSecond`，仍只展示「(Pre-market)」标记 | 样式已修复；盘前价格与涨跌幅需接口提供数据后再补 |
| 自选星标 | 16 | 16（原 18），与左侧间距 8 | 已修复 |
| 正文 | 14 Regular 主文字色 / 1.3 | 富文本基础样式 14 / 1.3（原 16 / 1.5） | 已修复 |
| 相关文章标题 | 与正文间距 40，20 / Semibold / 1.3，与列表间距 16 | 40，20 / w600 / 1.3，16（原 32、18、12） | 已修复 |
| 相关文章列表 | 浅灰圆角卡，左右 16、上下 20，条目间 16 | 复用首页已对齐的要闻盒组件 | 一致 |

涉及文件：`msx_news_point_detail_page.dart`、`widgets/msx_news_point_related_symbols.dart`、`widgets/msx_news_point_html_widget.dart`。沉浸式结构共用同一正文区，标题、标签、标的、正文和相关文章样式随之变化；沉浸式头图与导航渐变本次未对比。

## 15. 修改范围

以下为首页相关组件（第 1–9 节）的修改汇总，均为样式调整，不涉及业务逻辑与状态。高、中优先级已按下列说明修改，「待处理」为剩余低优先级项：

1. `msx_news_point_section_header.dart`：已改标题 20 / w600 / 1.3、区块间 40、标题下 16、More 14 `textSecond`、箭头 16 与间距 4；待处理箭头替换为设计图标。
2. `msx_news_point_article_card.dart`：已改缩略图 120 × 96、间距 16、垂直居中，标题 16、摘要 12、行高 1.3、文字列间距 8；待处理 meta 行字重与作者头像间距。该组件同时用于 Section 列表页和搜索结果，两处已随之变化。
3. `msx_news_point_text_group.dart`：已改内边距 16 / 20、条目间距 16、时间色 `textSecond`；待处理圆点 5 / 间距 6、标题与时间间距 8。该组件也用于详情页相关文章，已对照详情页设计稿确认一致（见第 14 节）。
4. `msx_news_point_featured_list.dart`：已改卡宽 280 / 390、封面 187 / 280、统一 12 间距、标题 16 / w500、摘要行高 1.3；待处理卡片间距 16、时间字号 12；关键词标签变体需先确认数据来源。
5. `msx_news_point_ticker_bar.dart`：已改高 48、图标 24、字号 14 / w500、各项间距，趋势图标改用项目内同款 SVG。
6. `msx_news_point_category_bar.dart`、`msx_news_point_hero_carousel.dart`、`msx_news_point_page.dart`：已改分类名 16、Hero 边距 20 与标题字重、信息条上下间距、导航栏标题字重；分类行高度 44 与搜索图标 20 已随分类弹窗一起修改（见第 11 节）；待处理 Hero 阴影、胶囊按钮尺寸及图标替换；Hero Logo 待产品确认。

## 16. 验证

- `fvm dart format --output=none --set-exit-if-changed`（10 个修改文件）：仅 `msx_news_point_page.dart` 第 237 行提示可合并换行，该处为修改前已有格式，按项目规则不做全文件格式化；其余无需格式化。
- `fvm dart analyze`（10 个修改文件）：No issues found。
- `fvm flutter test test/msx_news_point/msx_news_point_ticker_test.dart test/msx_news_point/msx_news_point_home_widgets_test.dart test/msx_news_point/msx_news_point_list_pages_test.dart test/msx_news_point/msx_news_point_detail_test.dart test/msx_news_point/msx_news_point_search_test.dart test/msx_news_point/msx_news_point_refresh_page_test.dart`：67 个用例全部通过。
- Section 列表页与文章详情页改动后：`fvm dart analyze`（4 个修改文件）No issues found；`fvm flutter test test/msx_news_point/msx_news_point_detail_test.dart test/msx_news_point/msx_news_point_list_pages_test.dart test/msx_news_point/msx_news_point_refresh_page_test.dart test/msx_news_point/msx_news_point_home_widgets_test.dart` 34 个用例全部通过；两页均为视觉样式调整，交互与状态逻辑未变，按项目规则不新增单测。
- 搜索页胶囊宽度与清空图标修复后：`fvm dart analyze`（搜索页、胶囊组件、搜索测试）No issues found；新增 `MSXNewsPointHistoryChips` 两条用例（胶囊宽度 = 文字宽 + 24；20 个关键词折叠为两行并出现展开按钮，展开后全部显示、再次点击收起），清空历史用例改为按 key 定位；修复前用旧实现运行，两条新用例分别失败（宽度 160、折叠态 3 行），修复后 `fvm flutter test test/msx_news_point/msx_news_point_search_test.dart test/msx_news_point/msx_news_point_list_pages_test.dart test/msx_news_point/msx_news_point_home_widgets_test.dart` 36 个用例全部通过。
- 快讯时间流、分类切换、搜索页改动后：`fvm dart analyze`（6 个修改文件）No issues found；`fvm flutter test test/msx_news_point/msx_news_point_list_pages_test.dart test/msx_news_point/msx_news_point_search_test.dart test/msx_news_point/msx_news_point_home_widgets_test.dart test/msx_news_point/msx_news_point_refresh_page_test.dart test/msx_news_point/msx_news_point_ticker_test.dart`：52 个用例全部通过；三个页面均为视觉样式调整，交互与状态逻辑未变，按项目规则不新增单测。
- 行情条趋势图标由系统图标改为 SVG，已更新 `msx_news_point_ticker_test.dart`，断言涨 / 跌分别使用 `trend_up` / `trend_down` 资源且按涨跌色着色；其余为纯视觉样式调整，按项目规则不新增单测。

## 17. 尚未覆盖

- 已对比首页、快讯时间流、分类切换弹窗、搜索页（含历史展开）、Section 列表页、文章详情页的浅色画板；深色主题、搜索结果页、详情页沉浸式结构与分享面板未对比。
- 2026-11-09 已由开发在真机和模拟器上人工查看确认各页面效果；未做截图叠图的像素级比对，表中数值来自 Figma 标注与代码常量。
- 趋势图标已确认项目内有同款资源并复用；`arrow-*`、`search`、MSX Logo 未核对项目内是否有同款资源。
