import 'dart:async';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content_list_controller.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content_repository.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_content_detail_page.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// RWA 现货、合约 K 线新闻。两个市场各自请求，点击进入同一详情页。
class MSXRwaKlineNewsPage extends StatelessWidget {
  const MSXRwaKlineNewsPage({
    super.key,
    required this.symbol,
    required this.isFutures,
  });

  final String symbol;

  /// 为 true 时走合约内容接口，否则走现货内容接口。
  final bool isFutures;

  @override
  Widget build(BuildContext context) {
    return MSXRwaKlineContentPage(
      symbol: symbol,
      market: msxRwaContentMarketOf(futures: isFutures),
      kind: MSXRwaContentKind.news,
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
  });

  final String symbol;
  final MSXRwaContentMarket market;
  final MSXRwaContentKind kind;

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
      source: MSXRwaContentRepository(),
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
    if (_controller.initialLoading && _controller.items.isEmpty) {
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
        padding: const EdgeInsets.symmetric(vertical: 8),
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: context.cvColors().textFirst.s15W500),
            const SizedBox(height: 6),
            Text(
              item.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textSecond.s13W400,
            ),
            const SizedBox(height: 6),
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
