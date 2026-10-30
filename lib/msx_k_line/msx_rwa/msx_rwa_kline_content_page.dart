import 'dart:async';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content_list_controller.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content_repository.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_content_detail_page.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// RWA 现货、合约 K 线新闻。两个市场各自请求，点击进入同一详情页。
class MSXRwaKlineNewsPage extends StatelessWidget {
  const MSXRwaKlineNewsPage({
    super.key,
    required this.symbol,
    required this.isFutures,
    this.source,
  });

  final String symbol;

  /// 为 true 时走合约内容接口，否则走现货内容接口。
  final bool isFutures;

  /// 可替换的内容源。缺省走公开内容接口。
  final MSXRwaContentSource? source;

  @override
  Widget build(BuildContext context) {
    return MSXRwaKlineContentPage(
      symbol: symbol,
      market: msxRwaContentMarketOf(futures: isFutures),
      kind: MSXRwaContentKind.news,
      source: source,
    );
  }
}

/// RWA 现货、合约 K 线研报。分页规则和新闻相同。
class MSXRwaKlineResearchPage extends StatelessWidget {
  const MSXRwaKlineResearchPage({
    super.key,
    required this.symbol,
    required this.isFutures,
  });

  final String symbol;
  final bool isFutures;

  @override
  Widget build(BuildContext context) {
    return MSXRwaKlineContentPage(
      symbol: symbol,
      market: msxRwaContentMarketOf(futures: isFutures),
      kind: MSXRwaContentKind.research,
    );
  }
}

class MSXRwaKlineContentPage extends StatefulWidget {
  const MSXRwaKlineContentPage({
    super.key,
    required this.symbol,
    required this.market,
    required this.kind,
    this.source,
  });

  final String symbol;
  final MSXRwaContentMarket market;
  final MSXRwaContentKind kind;

  /// 可替换的内容源。缺省走公开内容接口。
  final MSXRwaContentSource? source;

  @override
  State<MSXRwaKlineContentPage> createState() => _MSXRwaKlineContentPageState();
}

class _MSXRwaKlineContentPageState extends State<MSXRwaKlineContentPage>
    with AutomaticKeepAliveClientMixin {
  late final MSXRwaContentListController _controller;
  final ScrollController _scroll = ScrollController();
  bool _fillScheduled = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller = MSXRwaContentListController(
      source: widget.source ?? MSXRwaContentRepository(),
      market: widget.market,
      symbol: widget.symbol,
      kind: widget.kind,
      onError: _report,
    );
    _controller.addListener(_onController);
    // 首帧后再请求，避免加载状态回调发生在 initState 里。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_controller.reload());
    });
  }

  @override
  void didUpdateWidget(covariant MSXRwaKlineContentPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.updateTarget(
      market: widget.market,
      symbol: widget.symbol,
      kind: widget.kind,
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onController);
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _report(String message, StackTrace stackTrace) {
    logger.e(message, stackTrace: stackTrace);
  }

  void _onController() {
    if (!mounted) {
      return;
    }
    setState(() {});
    _scheduleViewportFill();
  }

  /// 首屏不足一屏时补下一页；能滚动后只靠用户滑到底部触发。
  void _scheduleViewportFill() {
    if (_fillScheduled || _controller.items.isEmpty || !_controller.hasMore) {
      return;
    }
    _fillScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fillScheduled = false;
      if (!mounted || !_scroll.hasClients) {
        return;
      }
      _controller.onViewportUnfilled(_scroll.position.maxScrollExtent);
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) {
      return false;
    }
    if (notification is! ScrollUpdateNotification &&
        notification is! ScrollEndNotification) {
      return false;
    }
    _controller.onNearBottom(
      pixels: notification.metrics.pixels,
      maxScrollExtent: notification.metrics.maxScrollExtent,
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // 新闻首屏用骨架占位；研报仍用居中转圈。
    if (_controller.initialLoading && _controller.items.isEmpty) {
      if (widget.kind == MSXRwaContentKind.news) {
        return const MSXRwaKlineNewsLoadingSkeleton();
      }
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (_controller.failed && _controller.items.isEmpty) {
      return _buildRetry(context, () => unawaited(_controller.reload()));
    }
    if (_controller.items.isEmpty) {
      return const MSXEmptyDataWidget(isCenter: true);
    }
    return _buildList(context);
  }

  Widget _buildRetry(BuildContext context, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            context.l10n().network_error_and_retry,
            textAlign: TextAlign.center,
            style: context.cvColors().textSecond.s14W400,
          ),
        ),
      ),
    );
  }

  /// 内容列表：滚到接近底部时请求下一页，底部展示加载或失败重试。
  Widget _buildList(BuildContext context) {
    final showFooter = _controller.loadingMore || _controller.loadMoreFailed;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: ListView.separated(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(
          vertical: MSXRwaNewsRowMetrics.listPadding,
        ),
        itemCount: _controller.items.length + (showFooter ? 1 : 0),
        separatorBuilder: (_, __) => Divider(
          height: 1,
          color: context.cvColors().borderSubtle,
        ),
        itemBuilder: (context, index) {
          if (index >= _controller.items.length) {
            return _buildFooter(context);
          }
          return _buildTile(context, _controller.items[index]);
        },
      ),
    );
  }

  /// 一条新闻或研报：标题、两行摘要、发布时间。
  Widget _buildTile(BuildContext context, MSXRwaContentItem item) {
    return InkWell(
      onTap: () => MSXRwaKlineContentDetailPage.open(
        context,
        market: widget.market,
        item: item,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXRwaNewsRowMetrics.horizontalPadding,
          vertical: MSXRwaNewsRowMetrics.verticalPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: context.cvColors().textFirst.s15W500),
            const SizedBox(height: MSXRwaNewsRowMetrics.blockGap),
            Text(
              item.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textSecond.s13W400,
            ),
            const SizedBox(height: MSXRwaNewsRowMetrics.blockGap),
            Text(item.timeText, style: context.cvColors().textThird.s12W400),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    if (_controller.loadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: SizedBox(
          height: 18,
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      );
    }
    // 列表项高度有界，失败重试不能用全屏 Center，否则会拿到无限高度。
    if (_controller.loadMoreFailed) {
      return GestureDetector(
        onTap: () => unawaited(_controller.retryLoadMore()),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Text(
            context.l10n().network_error_and_retry,
            textAlign: TextAlign.center,
            style: context.cvColors().textSecond.s13W400,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// 新闻列表行和首屏骨架共用的尺寸。标题按两行，空摘要的文本仍占一行。
class MSXRwaNewsRowMetrics {
  static const double listPadding = 8;
  static const double horizontalPadding = 16;
  static const double verticalPadding = 12;
  static const double blockGap = 6;
  static const int titleLines = 2;

  static double textBlockHeight(TextStyle style, int lines) {
    return style.fontSize! * style.height! * lines;
  }

  /// 两行标题、一行摘要占位、一行时间，再加单元格上下内边距。
  static double rowHeight({
    required TextStyle titleStyle,
    required TextStyle summaryStyle,
    required TextStyle timeStyle,
  }) {
    return verticalPadding * 2 +
        textBlockHeight(titleStyle, titleLines) +
        blockGap +
        textBlockHeight(summaryStyle, 1) +
        blockGap +
        textBlockHeight(timeStyle, 1);
  }
}

/// 新闻首屏骨架。每条高度与两行标题的新闻行一致，贴在列表顶部。
class MSXRwaKlineNewsLoadingSkeleton extends StatelessWidget {
  const MSXRwaKlineNewsLoadingSkeleton({super.key});

  static const int itemCount = 6;
  static const double barHeight = 16;
  static const double barRadius = 8;

  /// 标题换行占首行宽度的三分之一。
  static const double titleWrapWidthFactor = 1 / 3;

  /// 时间条比设计稿 216/595 稍长。
  static const double shortBarWidthFactor = 0.42;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final titleLineHeight = MSXRwaNewsRowMetrics.textBlockHeight(
      colors.textFirst.s15W500,
      1,
    );
    final titleBlockHeight = titleLineHeight * MSXRwaNewsRowMetrics.titleLines;
    final summaryLineHeight = MSXRwaNewsRowMetrics.textBlockHeight(
      colors.textSecond.s13W400,
      1,
    );
    // 换行条贴着第一行，对齐标题第二行；剩下的空隙把时间条留在发布时间处。
    final belowTitle = titleBlockHeight -
        barHeight +
        MSXRwaNewsRowMetrics.blockGap * 2 +
        summaryLineHeight;
    final titleWrapGap = titleLineHeight - barHeight;
    // 和榜单骨架同一套高光扫过，底色仍是卡片色。
    return MSXRwaNewsShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          vertical: MSXRwaNewsRowMetrics.listPadding,
        ),
        itemCount: itemCount,
        separatorBuilder: (_, __) => Skeleton.keep(
          child: Divider(
            height: 1,
            color: colors.borderSubtle,
          ),
        ),
        itemBuilder: (_, __) {
          return Skeleton.shade(
            child: MSXRwaNewsSkeletonItem(
              color: colors.layerCard,
              titleWrapGap: titleWrapGap,
              timeGap: belowTitle - titleWrapGap - barHeight,
            ),
          );
        },
      ),
    );
  }
}

/// 新闻、研报骨架共用的高光。底色由占位条自己画，这里只负责扫光。
class MSXRwaNewsShimmer extends StatelessWidget {
  const MSXRwaNewsShimmer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: colors.blackWhiteA8,
        highlightColor: colors.inputBackground,
        duration: const Duration(milliseconds: 1200),
      ),
      child: child,
    );
  }
}

/// 一条新闻骨架，外框内边距和数据行相同。
class MSXRwaNewsSkeletonItem extends StatelessWidget {
  const MSXRwaNewsSkeletonItem({
    super.key,
    required this.color,
    required this.titleWrapGap,
    required this.timeGap,
  });

  final Color color;

  /// 标题第一行和换行条之间的距离。
  final double titleWrapGap;

  /// 换行条到时间条之间的距离。
  final double timeGap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MSXRwaNewsRowMetrics.horizontalPadding,
        vertical: MSXRwaNewsRowMetrics.verticalPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 第一行铺满当标题，紧挨着的三分之一宽是标题换行，最下面是时间。
          MSXRwaNewsSkeletonBar(widthFactor: 1, color: color),
          SizedBox(height: titleWrapGap),
          MSXRwaNewsSkeletonBar(
            widthFactor: MSXRwaKlineNewsLoadingSkeleton.titleWrapWidthFactor,
            color: color,
          ),
          SizedBox(height: timeGap),
          MSXRwaNewsSkeletonBar(
            widthFactor: MSXRwaKlineNewsLoadingSkeleton.shortBarWidthFactor,
            color: color,
          ),
        ],
      ),
    );
  }
}

/// 单条圆角占位。宽度按父级比例，颜色用卡片底。
class MSXRwaNewsSkeletonBar extends StatelessWidget {
  const MSXRwaNewsSkeletonBar({
    super.key,
    required this.widthFactor,
    required this.color,
  });

  final double widthFactor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: MSXRwaKlineNewsLoadingSkeleton.barHeight,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(
            MSXRwaKlineNewsLoadingSkeleton.barRadius,
          ),
        ),
      ),
    );
  }
}
