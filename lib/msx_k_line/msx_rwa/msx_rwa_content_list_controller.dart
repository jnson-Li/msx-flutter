import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';

typedef MSXRwaContentErrorReporter = void Function(
  String message,
  StackTrace stackTrace,
);

/// 新闻、研报分页。首屏 10 条，滚到底部或内容还没撑满一屏时再请求下一页。
class MSXRwaContentListController extends ChangeNotifier {
  MSXRwaContentListController({
    required MSXRwaContentSource source,
    required this.market,
    required String symbol,
    required this.kind,
    this.onError,
  })  : _source = source,
        symbol = symbol.trim();

  final MSXRwaContentSource _source;
  final MSXRwaContentErrorReporter? onError;

  MSXRwaContentMarket market;
  String symbol;
  MSXRwaContentKind kind;

  List<MSXRwaContentItem> items = const [];
  bool initialLoading = true;
  bool loadingMore = false;
  bool hasMore = false;
  bool failed = false;
  bool loadMoreFailed = false;

  final int _pageSize = msxRwaContentPageSize;
  int _page = 0;
  int _ticket = 0;
  bool _busy = false;
  bool _closed = false;

  /// 切换交易对或内容类型后从第一页重拉。相同目标不重复请求。
  void updateTarget({
    required MSXRwaContentMarket market,
    required String symbol,
    required MSXRwaContentKind kind,
  }) {
    final nextSymbol = symbol.trim();
    if (this.market == market &&
        this.symbol == nextSymbol &&
        this.kind == kind) {
      return;
    }
    this.market = market;
    this.symbol = nextSymbol;
    this.kind = kind;
    unawaited(reload());
  }

  /// 重新从第一页拉取。进行中的旧请求会被序号丢弃，避免慢响应覆盖新交易对。
  Future<void> reload() async {
    final ticket = ++_ticket;
    _busy = true;
    items = const [];
    hasMore = false;
    failed = false;
    loadMoreFailed = false;
    loadingMore = false;
    initialLoading = true;
    _page = 0;
    _publish();
    if (symbol.isEmpty) {
      _finishIdle(ticket);
      return;
    }
    try {
      final page = await _source.fetchPage(
        market: market,
        symbol: symbol,
        kind: kind,
        page: 1,
        size: _pageSize,
      );
      if (!_isCurrent(ticket)) {
        return;
      }
      items = page.list;
      _page = 1;
      hasMore = _hasMore(page);
      failed = false;
    } catch (error, stackTrace) {
      if (!_isCurrent(ticket)) {
        return;
      }
      items = const [];
      hasMore = false;
      failed = true;
      _report('列表', 1, error, stackTrace);
    } finally {
      _finishIdle(ticket);
    }
  }

  /// 列表滚动到接近底部时调用。失败后停住，避免停在底部时连续打同一页。
  void onNearBottom({
    required double pixels,
    required double maxScrollExtent,
  }) {
    if (!msxRwaContentNearBottom(
      pixels: pixels,
      maxScrollExtent: maxScrollExtent,
    )) {
      return;
    }
    unawaited(loadMore());
  }

  /// 内容高度还没超过视口时，用户无法继续滚动，按已经到底处理。
  void onViewportUnfilled(double maxScrollExtent) {
    if (!msxRwaContentViewportUnfilled(maxScrollExtent)) {
      return;
    }
    unawaited(loadMore());
  }

  Future<void> retryLoadMore() {
    loadMoreFailed = false;
    return loadMore();
  }

  Future<void> loadMore() async {
    if (!_canLoadMore) {
      return;
    }
    final ticket = _ticket;
    final nextPage = _page + 1;
    _busy = true;
    loadingMore = true;
    _publish();
    try {
      final page = await _source.fetchPage(
        market: market,
        symbol: symbol,
        kind: kind,
        page: nextPage,
        size: _pageSize,
      );
      if (!_isCurrent(ticket)) {
        return;
      }
      final before = items.length;
      items = msxRwaContentAppend(items, page.list);
      // 这一页没有新 id 时停止，避免服务端重复返回同一页造成死循环。
      if (items.length == before) {
        hasMore = false;
      } else {
        _page = nextPage;
        hasMore = _hasMore(page);
      }
      loadMoreFailed = false;
    } catch (error, stackTrace) {
      if (!_isCurrent(ticket)) {
        return;
      }
      loadMoreFailed = true;
      _report('下一页', nextPage, error, stackTrace);
    } finally {
      if (_isCurrent(ticket)) {
        _busy = false;
        loadingMore = false;
        _publish();
      }
    }
  }

  bool get _canLoadMore =>
      !_closed &&
      !_busy &&
      !initialLoading &&
      hasMore &&
      !failed &&
      !loadMoreFailed &&
      items.isNotEmpty;

  bool _hasMore(MSXRwaContentPage page) {
    return page.list.isNotEmpty &&
        msxRwaContentHasMore(
          loadedCount: items.length,
          total: page.total,
          pageSize: _pageSize,
          returnedCount: page.returnedCount,
        );
  }

  void _finishIdle(int ticket) {
    if (!_isCurrent(ticket)) {
      return;
    }
    _busy = false;
    initialLoading = false;
    loadingMore = false;
    _publish();
  }

  bool _isCurrent(int ticket) => !_closed && ticket == _ticket;

  void _report(
    String action,
    int page,
    Object error,
    StackTrace stackTrace,
  ) {
    onError?.call(
      'RWA内容$action失败 market=${market.name} symbol=$symbol '
      'kind=${kind.apiValue} page=$page type=${error.runtimeType}',
      stackTrace,
    );
  }

  void _publish() {
    if (_closed) {
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _ticket++;
    super.dispose();
  }
}
