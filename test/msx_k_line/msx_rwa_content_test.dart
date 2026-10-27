import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content_list_controller.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content_repository.dart';

void main() {
  test('routes spot and futures content to their public paths', () {
    expect(msxRwaContentMarketOf(futures: false), MSXRwaContentMarket.spot);
    expect(msxRwaContentMarketOf(futures: true), MSXRwaContentMarket.futures);
    expect(
      msxRwaContentPagePath(MSXRwaContentMarket.spot),
      '/ex/spot/market/public/rwa/content/page',
    );
    expect(
      msxRwaContentPagePath(MSXRwaContentMarket.futures),
      '/ex/future-u/market/public/rwa/content/page',
    );
    expect(
      msxRwaContentDetailPath(MSXRwaContentMarket.futures),
      '/ex/future-u/market/public/rwa/content/detail',
    );
  });

  test('parses a content page and skips invalid or duplicate rows', () {
    final page = MSXRwaContentPage.parse({
      'total': '21',
      'page': 1,
      'size': 10,
      'list': [
        {'title': '缺少 id'},
        _row(id: 7),
        _row(id: 7, title: '重复'),
      ],
    });

    expect(page.total, 21);
    expect(page.page, 1);
    expect(page.size, 10);
    expect(page.returnedCount, 3);
    expect(page.list, hasLength(1));
    final item = page.list.single;
    expect(item.id, 7);
    expect(item.contentType, 'NEWS');
    expect(item.title, '标题');
    expect(item.summary, '摘要');
    expect(item.source, '来源');
    expect(item.author, '作者');
    expect(item.publisher, '发布方');
    expect(item.sourceUrl, 'https://example.com/news');
    expect(item.imageUri, '');
    expect(item.publishedAt, 1791863102922);
  });

  test('parses detail body and related symbols', () {
    final detail = MSXRwaContentDetail.parse({
      ..._row(id: 9, contentType: 'RESEARCH'),
      'body': '  正文  ',
      'symbols': ['aapl_usdt', '', ' tsla_usdt '],
    });

    expect(detail.item.id, 9);
    expect(detail.item.contentType, 'RESEARCH');
    expect(detail.body, '  正文  ');
    expect(detail.symbols, ['aapl_usdt', 'tsla_usdt']);
    expect(msxRwaContentDetailText(body: '  正文  ', summary: '摘要'), '正文');
    expect(msxRwaContentDetailText(body: '  ', summary: '摘要'), '摘要');
    expect(msxRwaContentDetailText(body: null, summary: '摘要'), '摘要');
  });

  test('treats a missing page payload as an empty page', () {
    final page = MSXRwaContentPage.parse(null);
    expect(page.total, 0);
    expect(page.list, isEmpty);
    expect(page.returnedCount, 0);
    expect(
      () => MSXRwaContentPage.parse(['not-a-page']),
      throwsFormatException,
    );
    expect(
      () => MSXRwaContentDetail.parse({'title': '没有 id'}),
      throwsFormatException,
    );
  });

  test('continues only while a full page has not reached the total', () {
    expect(
      msxRwaContentHasMore(
        loadedCount: 10,
        total: 21,
        pageSize: 10,
        returnedCount: 10,
      ),
      isTrue,
    );
    expect(
      msxRwaContentHasMore(
        loadedCount: 20,
        total: 21,
        pageSize: 10,
        returnedCount: 10,
      ),
      isTrue,
    );
    expect(
      msxRwaContentHasMore(
        loadedCount: 21,
        total: 21,
        pageSize: 10,
        returnedCount: 1,
      ),
      isFalse,
    );
    expect(
      msxRwaContentHasMore(
        loadedCount: 10,
        total: null,
        pageSize: 10,
        returnedCount: 10,
      ),
      isTrue,
    );
    expect(
      msxRwaContentHasMore(
        loadedCount: 4,
        total: null,
        pageSize: 10,
        returnedCount: 4,
      ),
      isFalse,
    );
  });

  test('formats the publish time and appends new ids only', () {
    final millis = DateTime(2026, 9, 22, 13, 53).millisecondsSinceEpoch;
    expect(msxRwaContentTimeText(millis), '2026-09-22 13:53');
    expect(msxRwaContentTimeText(0), '--');

    final merged = msxRwaContentAppend(
      [_item(1), _item(2)],
      [_item(2), _item(3)],
    );
    expect(merged.map((item) => item.id), [1, 2, 3]);
  });

  test('requests ten rows and uses the market content type', () async {
    final http = _Http();
    final repository = MSXRwaContentRepository(get: http.get);

    await repository.fetchPage(
      market: MSXRwaContentMarket.spot,
      symbol: ' aapl_usdt ',
      kind: MSXRwaContentKind.news,
      page: 1,
    );
    await repository.fetchPage(
      market: MSXRwaContentMarket.futures,
      kind: MSXRwaContentKind.research,
      symbol: 'aapl_usdt',
      page: 2,
      size: 10,
    );
    final detail = await repository.fetchDetail(
      market: MSXRwaContentMarket.futures,
      id: 9,
    );

    expect(http.calls[0].path, msxRwaSpotContentPagePath);
    expect(http.calls[0].query, {
      'symbol': 'aapl_usdt',
      'contentType': 'NEWS',
      'page': 1,
      'size': 10,
    });
    expect(http.calls[1].path, msxRwaFuturesContentPagePath);
    expect(http.calls[1].query['contentType'], 'RESEARCH');
    expect(http.calls[1].query['page'], 2);
    expect(http.calls[1].query['size'], 10);
    expect(http.calls[2].path, msxRwaFuturesContentDetailPath);
    expect(http.calls[2].query, {'id': 9});
    expect(detail.body, '正文');
    expect(detail.symbols, ['aapl_usdt']);
  });

  test('does not call the network for a blank symbol or invalid id', () async {
    final http = _Http();
    final repository = MSXRwaContentRepository(get: http.get);

    final page = await repository.fetchPage(
      market: MSXRwaContentMarket.spot,
      symbol: ' ',
      kind: MSXRwaContentKind.news,
      page: 1,
    );
    expect(page.list, isEmpty);
    await expectLater(
      repository.fetchDetail(market: MSXRwaContentMarket.spot, id: 0),
      throwsArgumentError,
    );
    expect(http.calls, isEmpty);
  });

  test('loads the next page from the bottom and stops on a short page',
      () async {
    final source = _MemorySource({
      1: _contentPage(ids: [1, 2], total: 3, returnedCount: 10),
      2: _contentPage(ids: [3], total: 3, returnedCount: 1),
    });
    final controller = _controller(source);
    await controller.reload();

    expect(controller.items.map((item) => item.id), [1, 2]);
    expect(controller.hasMore, isTrue);
    expect(source.requests.single.size, 10);

    controller.onNearBottom(pixels: 10, maxScrollExtent: 0);
    controller.onNearBottom(pixels: 10, maxScrollExtent: 400);
    await pumpEventQueue();
    expect(source.requests, hasLength(1));

    controller.onNearBottom(pixels: 360, maxScrollExtent: 400);
    await pumpEventQueue();
    expect(controller.items.map((item) => item.id), [1, 2, 3]);
    expect(controller.hasMore, isFalse);
    expect(source.requests.last.page, 2);

    controller.onNearBottom(pixels: 800, maxScrollExtent: 800);
    await pumpEventQueue();
    expect(source.requests, hasLength(2));
  });

  test('fills an unscrolled viewport and ignores a stale symbol response',
      () async {
    final first = Completer<MSXRwaContentPage>();
    final second = Completer<MSXRwaContentPage>();
    final source = _GateSource(gates: [first, second]);
    final controller = _controller(source);
    final loading = controller.reload();

    controller.updateTarget(
      market: MSXRwaContentMarket.futures,
      symbol: 'tsla_usdt',
      kind: MSXRwaContentKind.research,
    );
    second.complete(_contentPage(ids: [8], total: 30, returnedCount: 10));
    await pumpEventQueue();
    first.complete(_contentPage(ids: [1], total: 1, returnedCount: 1));
    await loading;
    await pumpEventQueue();

    expect(controller.market, MSXRwaContentMarket.futures);
    expect(controller.symbol, 'tsla_usdt');
    expect(controller.kind, MSXRwaContentKind.research);
    expect(controller.items.single.id, 8);
    expect(source.requests.last.kind, MSXRwaContentKind.research);

    controller.onViewportUnfilled(120);
    await pumpEventQueue();
    expect(source.requests, hasLength(2));

    source.pages[2] = _contentPage(ids: [9], total: 30, returnedCount: 10);
    controller.onViewportUnfilled(0);
    await pumpEventQueue();
    expect(controller.items.map((item) => item.id), [8, 9]);
    expect(source.requests.last.page, 2);
  });

  test('keeps loaded rows when the next page fails and retries once', () async {
    final errors = <String>[];
    final source = _MemorySource({
      1: _contentPage(ids: [1], total: 20, returnedCount: 10),
    });
    source.failPage = 2;
    final controller = _controller(source, onError: errors.add);
    await controller.reload();

    controller.onNearBottom(pixels: 100, maxScrollExtent: 100);
    await pumpEventQueue();
    expect(controller.items.single.id, 1);
    expect(controller.loadMoreFailed, isTrue);
    expect(errors.single, contains('symbol=aapl_usdt'));
    expect(errors.single, contains('type=StateError'));

    controller.onNearBottom(pixels: 100, maxScrollExtent: 100);
    await pumpEventQueue();
    expect(source.requests.where((request) => request.page == 2), hasLength(1));

    source.failPage = null;
    source.pages[2] = _contentPage(ids: [2], total: 20, returnedCount: 10);
    await controller.retryLoadMore();
    expect(controller.items.map((item) => item.id), [1, 2]);
    expect(controller.loadMoreFailed, isFalse);
  });

  test('stops when the next page repeats ids that are already shown', () async {
    final source = _MemorySource({
      1: _contentPage(ids: [1], total: 20, returnedCount: 10),
      2: _contentPage(ids: [1], total: 20, returnedCount: 10),
    });
    final controller = _controller(source);
    await controller.reload();
    controller.onNearBottom(pixels: 100, maxScrollExtent: 100);
    await pumpEventQueue();

    expect(controller.items.single.id, 1);
    expect(controller.hasMore, isFalse);
  });

  test('reports the first page failure and skips a blank symbol', () async {
    final errors = <String>[];
    final source = _MemorySource({});
    source.failPage = 1;
    final failed = _controller(source, onError: errors.add);
    await failed.reload();
    expect(failed.failed, isTrue);
    expect(failed.items, isEmpty);
    expect(errors.single, contains('page=1'));

    final blankSource = _MemorySource({});
    final blank = _controller(blankSource, symbol: '  ');
    await blank.reload();
    expect(blank.initialLoading, isFalse);
    expect(blank.failed, isFalse);
    expect(blank.items, isEmpty);
    expect(blankSource.requests, isEmpty);
  });
}

MSXRwaContentItem _item(int id) {
  return MSXRwaContentItem(
    id: id,
    contentType: 'NEWS',
    title: '标题$id',
    summary: '摘要$id',
    source: '',
    author: '',
    publisher: '',
    sourceUrl: '',
    imageUri: '',
    publishedAt: 0,
  );
}

Map<String, dynamic> _row({
  required int id,
  String title = '标题',
  String contentType = 'NEWS',
}) {
  return {
    'id': id,
    'contentType': contentType,
    'title': title,
    'summary': '摘要',
    'source': '来源',
    'author': '作者',
    'publisher': '发布方',
    'sourceUrl': 'https://example.com/news',
    'imageUri': '',
    'publishedAt': 1791863102922,
  };
}

MSXRwaContentPage _contentPage({
  required List<int> ids,
  required int total,
  required int returnedCount,
}) {
  return MSXRwaContentPage(
    total: total,
    page: 1,
    size: 10,
    list: [for (final id in ids) _item(id)],
    returnedCount: returnedCount,
  );
}

class _Request {
  _Request({
    required this.market,
    required this.symbol,
    required this.kind,
    required this.page,
    required this.size,
  });

  final MSXRwaContentMarket market;
  final String symbol;
  final MSXRwaContentKind kind;
  final int page;
  final int size;
}

class _MemorySource implements MSXRwaContentSource {
  _MemorySource(this.pages);

  final Map<int, MSXRwaContentPage> pages;
  final requests = <_Request>[];
  int? failPage;

  @override
  Future<MSXRwaContentPage> fetchPage({
    required MSXRwaContentMarket market,
    required String symbol,
    required MSXRwaContentKind kind,
    required int page,
    int size = msxRwaContentPageSize,
  }) async {
    requests.add(_Request(
      market: market,
      symbol: symbol,
      kind: kind,
      page: page,
      size: size,
    ));
    if (failPage == page) {
      throw StateError('down');
    }
    return pages[page] ??
        const MSXRwaContentPage(
          total: 0,
          page: 1,
          size: 10,
          list: [],
          returnedCount: 0,
        );
  }

  @override
  Future<MSXRwaContentDetail> fetchDetail({
    required MSXRwaContentMarket market,
    required int id,
  }) {
    throw UnimplementedError();
  }
}

class _GateSource implements MSXRwaContentSource {
  _GateSource({required this.gates});

  final List<Completer<MSXRwaContentPage>> gates;
  final requests = <_Request>[];
  final pages = <int, MSXRwaContentPage>{};
  int _calls = 0;

  @override
  Future<MSXRwaContentPage> fetchPage({
    required MSXRwaContentMarket market,
    required String symbol,
    required MSXRwaContentKind kind,
    required int page,
    int size = msxRwaContentPageSize,
  }) {
    requests.add(_Request(
      market: market,
      symbol: symbol,
      kind: kind,
      page: page,
      size: size,
    ));
    final call = _calls++;
    if (call < gates.length) {
      return gates[call].future;
    }
    final pageResult = pages[page];
    if (pageResult == null) {
      throw StateError('missing page $page');
    }
    return Future<MSXRwaContentPage>.value(pageResult);
  }

  @override
  Future<MSXRwaContentDetail> fetchDetail({
    required MSXRwaContentMarket market,
    required int id,
  }) {
    throw UnimplementedError();
  }
}

MSXRwaContentListController _controller(
  MSXRwaContentSource source, {
  String symbol = 'aapl_usdt',
  void Function(String message)? onError,
}) {
  return MSXRwaContentListController(
    source: source,
    market: MSXRwaContentMarket.spot,
    symbol: symbol,
    kind: MSXRwaContentKind.news,
    onError: onError == null ? null : (message, _) => onError(message),
  );
}

class _Call {
  _Call(this.path, this.query);

  final String path;
  final Map<String, dynamic> query;
}

class _Http {
  final calls = <_Call>[];

  Future<dynamic> get({
    required String path,
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add(_Call(path, queryParameters ?? <String, dynamic>{}));
    if (path.endsWith('/detail')) {
      return {
        ..._row(id: 9, contentType: 'RESEARCH'),
        'body': '正文',
        'symbols': ['aapl_usdt'],
      };
    }
    return {
      'total': 1,
      'page': queryParameters?['page'],
      'size': queryParameters?['size'],
      'list': [_row(id: 7)],
    };
  }
}
