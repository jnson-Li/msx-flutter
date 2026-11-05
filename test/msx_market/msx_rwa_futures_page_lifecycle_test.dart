import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';

class _Repository extends MSXRwaFuturesQuotaRepository {
  final requests = <Completer<List<MSXQuotaItemModel>>>[];

  @override
  Future<List<MSXQuotaItemModel>> getPlates({
    required String allTabName,
    bool force = false,
  }) {
    final pending = Completer<List<MSXQuotaItemModel>>();
    requests.add(pending);
    return pending.future;
  }
}

class _Page extends MSXRwaFuturesQuotaPageController {
  _Page(_Repository repository) : super(isPopup: true, repository: repository);
  int follows = 0;

  @override
  void startWsFollow() => follows++;

  @override
  void stopWsFollow() {}
}

void main() {
  late _Repository repository;
  late _Page page;
  setUp(() {
    repository = _Repository();
    page = _Page(repository);
  });
  tearDown(() {
    if (!page.isClosed) page.onDelete();
  });

  // 所有请求以 Completer 隔离外部服务，用真实页面加载实现验证关闭和首次加载时序。
  for (final fail in [false, true]) {
    testWidgets('page discards initial completion after close fail=$fail',
        (tester) async {
      final request = page.loadInitialData(allTabName: 'All');
      page.onDelete();
      if (fail) {
        repository.requests.single.completeError(StateError('offline'));
      } else {
        repository.requests.single.complete([
          MSXQuotaItemModel(name: 'ETF', id: 'etf'),
        ]);
      }
      await request;
      await tester.pump(const Duration(milliseconds: 400));
      expect(page.tabs, isEmpty);
      expect(page.isInitialDataLoaded.value, isFalse);
      expect(page.follows, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('page closing cancels the delayed initial subscription',
      (tester) async {
    final request = page.loadInitialData(allTabName: 'All');
    repository.requests.single.complete([
      MSXQuotaItemModel(name: 'ETF', id: 'etf'),
    ]);
    await request;
    expect(page.isInitialDataLoaded.value, isTrue);
    page.onDelete();
    await tester.pump(const Duration(milliseconds: 400));
    expect(page.follows, 0);
  });

  for (final staleFails in [false, true]) {
    testWidgets(
        'latest initial load owns tabs and timer staleFails=$staleFails',
        (tester) async {
      final old = page.loadInitialData(allTabName: 'All');
      final current = page.loadInitialData(allTabName: 'All', force: true);
      repository.requests[1].complete([
        MSXQuotaItemModel(name: 'New', id: 'new'),
      ]);
      await current;
      if (staleFails) {
        repository.requests[0].completeError(StateError('offline'));
      } else {
        repository.requests[0].complete([
          MSXQuotaItemModel(name: 'Old', id: 'old'),
        ]);
      }
      await old;
      expect(page.tabs.any((tab) => tab.id == 'new'), isTrue);
      expect(page.tabs.any((tab) => tab.id == 'old'), isFalse);
      expect(page.marketRevision.value, 1);
      await tester.pump(const Duration(milliseconds: 400));
      expect(page.follows, 1);
    });
  }

  test('drawer wires one instance scope to both RWA page and search', () {
    final source = File(
            'lib/msx_market/msx_module/msx_future/msx_ui/msx_future_drawer_page.dart')
        .readAsStringSync();
    expect(source, contains("'trade_rwa_drawer_\${_nextRwaDrawerId++}'"));
    expect(source, contains('inputKey: _rwaPageTag'));
    expect(source, contains('tickerTag: _rwaPageTag'));
    expect(source, isNot(contains("inputKey: 'trade_rwa_drawer'")));
    expect(source, isNot(contains("tickerTag: 'trade_rwa_drawer'")));
  });
}
