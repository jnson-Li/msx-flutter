import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_banner_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_list_controller.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_link_handler.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_category_bar.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_category_panel.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_hero_carousel.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_refresh.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_section_view.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';
import 'package:msx/msx_widgets/msx_state_view.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_ticker_bar.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 麦点首页
///
/// 结构自上而下：AppBar → 行情跑马灯 → 分类选择行 → Hero 轮播 → 区块列表。
/// 分类为聚合分类时展示全部区块，选择其他分类时展示该分类返回的区块；
/// 分类行与资讯首屏同步展示，后续切换分类只更新选中标题和区块区域。
class MSXNewsPointPage extends StatefulWidget {
  /// 外部直达某个分类时传入分类 key，缺省为聚合分类
  final String initialClassKey;

  /// 行情数据源，缺省使用麦点专属 HTTP 行情；单测注入假数据源，避免依赖真实 HTTP

  /// 仓储注入，缺省创建默认实例；单测注入 Mock 仓储
  final MSXNewsPointRepository? repository;

  /// 跑马灯标的接口轮询间隔，缺省 10 秒；单测可传入 null 禁用轮询
  final Duration? tickerPollInterval;
  /// 嵌入外层滚动页面时只提供资讯内容，不创建行情条或内部滚动容器。
  final bool embedded;

  const MSXNewsPointPage({
    Key? key,
    this.initialClassKey = MSXNewsPointClassify.aggregateKey,
    this.repository,
    this.embedded = false,
    this.tickerPollInterval =
        MSXNewsPointListController.defaultTickerPollInterval,
  }) : super(key: key);

  @override
  State<MSXNewsPointPage> createState() => _MSXNewsPointPageState();
}

class _MSXNewsPointPageState extends State<MSXNewsPointPage> {
  late final String controllerTag;
  late final MSXNewsPointListController controller;
  final GlobalKey _categoryBarKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  ValueListenable<bool>? _tickerModeNotifier;

  @override
  void initState() {
    super.initState();
    // 页面进入时初始化 Controller，页面销毁时严格释放；tag 区分同时存在的多个首页实例
    controllerTag = 'news_point_home_${identityHashCode(this)}';
    controller = Get.put(
      MSXNewsPointListController(
        repository: widget.repository,
        initialClassKey: widget.initialClassKey,
        tickerPollInterval: widget.tickerPollInterval,
        enableTicker: !widget.embedded,
      ),
      tag: controllerTag,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 页面可见性：被其他页面覆盖时 TickerMode 为 false，暂停跑马灯轮询
    final notifier = TickerMode.getNotifier(context);
    if (notifier != _tickerModeNotifier) {
      _tickerModeNotifier?.removeListener(_onTickerModeChanged);
      _tickerModeNotifier = notifier..addListener(_onTickerModeChanged);
    }
  }

  @override
  void dispose() {
    _tickerModeNotifier?.removeListener(_onTickerModeChanged);
    _scrollController.dispose();
    Get.delete<MSXNewsPointListController>(tag: controllerTag);
    super.dispose();
  }

  void _onTickerModeChanged() {
    if (_tickerModeNotifier?.value == true) {
      controller.resumeTickerPolling();
    } else {
      controller.pauseTickerPolling();
    }
  }

  /// 打开分类弹窗，选中后切换分类并回到顶部
  Future<void> _openCategoryPanel() async {
    final box =
        _categoryBarKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final top = box.localToGlobal(Offset.zero).dy;

    final selected = await Navigator.of(context).push<String>(
      MSXNewsPointCategoryRoute(
        top: top,
        classifies: controller.classifies.toList(),
        currentKey: controller.currentClassKey.value,
      ),
    );
    if (!mounted || selected == null) return;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    controller.selectClassify(selected);
  }

  /// Banner 点击：文章内链进原生详情页、行情深链进 K 线页、网页走应用内 WebView，
  /// 其余未识别链接（如 App 路由、旧版前缀）继续交给统一跳转处理；无链接时不响应
  void _onBannerTap(MSXNewsPointBanner banner) {
    msxNewsPointHandleBannerTap(context, banner.appLinkUrl ?? banner.link,
        title: banner.title);
  }

  /// 跑马灯标的点击：进入美股现货 K 线页
  ///
  /// symbol 与文章关联标的一致，统一转为 `xxx_usdt`（如 `AAPL` → `aapl_usdt`），
  /// 规则见 MSXNewsPointHelper.klineSymbol；初始价取 hot_us 快照。
  void _onTickerTap(MSXNewsPointTickerSymbol symbol) {
    final klineSymbol = MSXNewsPointHelper.klineSymbol(symbol.symbol);
    if (klineSymbol.isEmpty) return;
    final quote = symbol.snapshot;
    context.push(MSXRouterManifest.kLineMainPage(
      type: MSXKlineMarketType.stock,
      symbol: klineSymbol,
      initPrice: quote?.priceText ?? '--',
    ));
  }

  /// 文章点击：快讯条目没有独立详情页，进入快讯时间流；其余打开文章详情
  void _onArticleTap(MSXNewsPointArticleItem item) {
    if (item.isFlash) {
      MSXNewsPointRouters.openFlash(context);
    } else if (item.articleId > 0) {
      MSXNewsPointRouters.openDetail(context, item.articleId);
    }
  }

  /// 区块 More：精选区块不展示 More（返回 null），市场快讯进入快讯时间流，其余进入 Section 列表页
  VoidCallback? _moreAction(MSXNewsPointSection section) {
    if (!msxNewsPointSectionShowsMore(section.config)) return null;
    if (section.config.isMarketFlash) {
      return () => MSXNewsPointRouters.openFlash(context);
    }
    return () => MSXNewsPointRouters.openSection(
          context,
          classKey: section.classKey,
          config: section.config,
        );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _categoryBar(),
          Obx(() => MSXNewsPointHeroCarousel(
              banners: controller.banners.toList(), onTap: _onBannerTap)),
          Obx(_buildEmbeddedSections),
          const SizedBox(height: 32),
        ],
      );
    }

    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().news_m_point_title,
        backgroundColor: colors.bgFirst,
      ),
      body: MSXNewsPointRefresh(
        scrollController: _scrollController,
        onRefresh: controller.onRefresh,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // 空态只保留高度，后续轮询恢复时行情原位显示。
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: SizedBox(
                  height: MSXNewsPointTickerBar.height,
                  child: Obx(() {
                    final symbols = controller.tickerSymbols.toList();
                    if (symbols.isNotEmpty) {
                      return MSXNewsPointTickerBar(
                        symbols: symbols,
                        onTap: _onTickerTap,
                      );
                    }
                    if (controller.isTickerInitialLoading.value) {
                      return const MSXNewsPointTickerSkeleton();
                    }
                    return const SizedBox.shrink();
                  }),
                ),
              ),
            ),
            // 分类与搜索跟随资讯首屏，骨架和真实栏位的高度一致。
            SliverToBoxAdapter(
              child: _categoryBar(),
            ),
            // Hero 轮播：两种模式都展示，无数据时整块隐藏
            SliverToBoxAdapter(
              child: Obx(() => MSXNewsPointHeroCarousel(
                    banners: controller.banners.toList(),
                    onTap: _onBannerTap,
                  )),
            ),
            Obx(_buildSectionSliver),
            SliverToBoxAdapter(
              child:
                  SizedBox(height: 32 + MediaQuery.paddingOf(context).bottom),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryBar() => Obx(() {
    if (controller.isInitialSectionsLoading.value) {
      return const MSXNewsPointCategoryBarSkeleton();
    }
    return MSXNewsPointCategoryBar(
      key: _categoryBarKey,
      title: msxNewsPointClassifyName(context, controller.currentClassify),
      onCategoryTap: _openCategoryPanel,
      onSearchTap: () => MSXNewsPointRouters.openSearch(context),
    );
  });

  Widget _buildEmbeddedSections() {
    if (controller.isLoading.value) {
      return const Padding(padding: EdgeInsets.all(24),
          child: Center(child: MSXLogoLoadingIndicator()));
    }
    if (controller.isError.value) {
      return MSXStateView.error(context, onRetry: () => controller.loadSections());
    }
    final sections = controller.sections.toList();
    if (sections.isEmpty) return MSXStateView.empty(context);
    return Column(children: [
      for (var index = 0; index < sections.length; index++)
        MSXNewsPointSectionView(
          key: ValueKey('news_point_section_${sections[index].classKey}_$index'),
          section: sections[index], onItemTap: _onArticleTap,
          onMore: _moreAction(sections[index]),
        ),
    ]);
  }

  /// 区块区域：加载中骨架屏 / 失败重试 / 空数据 / 区块列表
  Widget _buildSectionSliver() {
    if (controller.isLoading.value) {
      return const SliverFillRemaining(
        child: MSXNewsPointSkeletonWidget(isDetail: false),
      );
    }
    if (controller.isError.value) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: MSXStateView.error(
            context,
            onRetry: () => controller.loadSections(),
          ),
        ),
      );
    }
    final sections = controller.sections.toList();
    if (sections.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: MSXStateView.empty(context)),
      );
    }
    return SliverList.builder(
      itemCount: sections.length,
      itemBuilder: (context, index) => MSXNewsPointSectionView(
        key: ValueKey('news_point_section_${sections[index].classKey}_$index'),
        section: sections[index],
        onItemTap: _onArticleTap,
        onMore: _moreAction(sections[index]),
      ),
    );
  }
}

/// 首页区块是否展示 More：精选区块（Featured Insights）不展示，其余区块展示
bool msxNewsPointSectionShowsMore(MSXNewsPointSectionConfig config) =>
    !config.isFeatured;
