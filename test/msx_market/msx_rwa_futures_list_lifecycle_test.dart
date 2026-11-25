import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_refresh_body.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

class _Repository extends MSXRwaFuturesQuotaRepository {
  final requests = <Completer<List<MSXFuturesQuotaListBean>>>[];

  @override
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    final pending = Completer<List<MSXFuturesQuotaListBean>>();
    requests.add(pending);
    return pending.future;
  }
}

class _Stars extends MSXRwaFuturesStarRepository {
  _Stars() : super(isLoggedIn: () => false);

  int reads = 0;
  @override
  Future<List<String>> symbols() async {
    reads++;
    return [];
  }
}

class _DeferredStars extends _Stars {
  final requests = <Completer<List<String>>>[];
  @override
  Future<List<String>> symbols() {
    final request = Completer<List<String>>();
    requests.add(request);
    return request.future;
  }
}

MSXFuturesQuotaListBean _row(String symbol) =>
    MSXFuturesQuotaListBean(symbol: symbol, deliveryDate: 0, labels: const []);

void main() {
  late _Repository repository;
  late _Stars stars;
  late MSXRwaFuturesQuotaListController controller;

  setUp(() {
    repository = _Repository();
    stars = _Stars();
    // 不执行 onInit 的网络和平台订阅；直接验证真实加载实现及 onDelete 释放边界。
    controller = MSXRwaFuturesQuotaListController(
      tabBean: MSXQuotaItemModel(name: 'All', id: 'all'),
      index: 1,
      repository: repository,
      starRepository: stars,
    );
  });
  tearDown(() {
    if (!controller.isClosed) controller.onDelete();
  });

  // 公共列表先展示；收藏晚返回、失败或跨刷新时不能重新阻塞首屏或覆盖新状态。
  for (final fail in [false, true]) {
    test('public rows do not wait for favorites fail=$fail', () async {
      controller.onDelete();
      final deferred = _DeferredStars();
      controller = MSXRwaFuturesQuotaListController(
          tabBean: MSXQuotaItemModel(name: 'All', id: 'all'),
          index: 1,
          repository: repository,
          starRepository: deferred);
      final request = controller.refreshData();
      repository.requests.single.complete([_row('aapl_usdt')]);
      expect(await request, MSXRwaFuturesRefreshResult.success);
      expect(controller.isLoading, isFalse);
      expect(controller.listData.single.symbol, 'aapl_usdt');
      expect(deferred.requests.single.isCompleted, isFalse);
      if (fail) {
        deferred.requests.single.completeError(StateError('favorites offline'));
      } else {
        deferred.requests.single.complete(['aapl_usdt']);
      }
      await Future<void>.delayed(Duration.zero);
      expect(controller.loadFailed, isFalse);
      expect(controller.listData.single.isOptional, !fail);
    });
  }

  test('late favorite flags cannot overwrite new refresh or closed list',
      () async {
    controller.onDelete();
    final deferred = _DeferredStars();
    controller = MSXRwaFuturesQuotaListController(
        tabBean: MSXQuotaItemModel(name: 'All', id: 'all'),
        index: 1,
        repository: repository,
        starRepository: deferred);
    final first = controller.refreshData();
    repository.requests.last.complete([_row('aapl_usdt')]);
    await first;
    final second = controller.refreshData(force: true);
    repository.requests.last.complete([_row('aapl_usdt')]);
    await second;
    deferred.requests[1].complete([]);
    await Future<void>.delayed(Duration.zero);
    deferred.requests[0].complete(['aapl_usdt']);
    await Future<void>.delayed(Duration.zero);
    expect(controller.listData.single.isOptional, isFalse);
    final third = controller.refreshData(force: true);
    repository.requests.last.complete([_row('aapl_usdt')]);
    await third;
    controller.onDelete();
    deferred.requests[2].complete(['aapl_usdt']);
    await Future<void>.delayed(Duration.zero);
    expect(controller.listData.single.isOptional, isFalse);
  });

  test('optional tab still waits for membership and only reads favorites once',
      () async {
    controller.onDelete();
    final deferred = _DeferredStars();
    controller = MSXRwaFuturesQuotaListController(
        tabBean: MSXQuotaItemModel(
            name: 'Favorites', id: MSXQuotaItemIdEnum.optional.value),
        index: 0,
        repository: repository,
        starRepository: deferred);
    final request = controller.refreshData();
    repository.requests.single
        .complete([_row('aapl_usdt'), _row('other_usdt')]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.isLoading, isTrue);
    expect(controller.listData, isEmpty);
    deferred.requests.single.complete(['aapl_usdt']);
    expect(await request, MSXRwaFuturesRefreshResult.success);
    expect(controller.listData.single.symbol, 'aapl_usdt');
    expect(controller.listData.single.isOptional, isTrue);
    expect(deferred.requests.length, 1);
  });

  test('successful refresh returns success and publishes rows', () async {
    final request = controller.refreshData();
    repository.requests.single.complete([_row('aapl_usdt')]);
    expect(await request, MSXRwaFuturesRefreshResult.success);
    expect(controller.listData.single.symbol, 'aapl_usdt');
    expect(controller.isLoading, isFalse);
    expect(controller.isRefreshing, isFalse);
    expect(controller.loadFailed, isFalse);
  });

  test('refresh failure returns failure, preserves rows and supports retry',
      () async {
    controller.listData.add(_row('old_usdt'));
    final failed = controller.refreshData();
    repository.requests.last.completeError(StateError('offline'));
    expect(await failed, MSXRwaFuturesRefreshResult.failure);
    expect(controller.listData.single.symbol, 'old_usdt');
    final retry = controller.refreshData(force: true);
    repository.requests.last.complete([_row('new_usdt')]);
    expect(await retry, MSXRwaFuturesRefreshResult.success);
    expect(controller.listData.single.symbol, 'new_usdt');
  });

  test('first-load failure exposes error state', () async {
    final request = controller.refreshData();
    repository.requests.single.completeError(StateError('offline'));
    expect(await request, MSXRwaFuturesRefreshResult.failure);
    expect(controller.loadFailed, isTrue);
    expect(controller.isLoading, isFalse);
  });

  // 弹窗关闭后返回的请求不能继续访问收藏、写入列表或触发 GetBuilder 更新。
  for (final fail in [false, true]) {
    test('late result after closing is discarded fail=$fail', () async {
      final request = controller.refreshData();
      controller.onDelete();
      if (fail) {
        repository.requests.single.completeError(StateError('offline'));
      } else {
        repository.requests.single.complete([_row('late_usdt')]);
      }
      expect(await request, MSXRwaFuturesRefreshResult.cancelled);
      expect(controller.listData, isEmpty);
      expect(stars.reads, 0);
      expect(await controller.refreshData(force: true),
          MSXRwaFuturesRefreshResult.cancelled);
      expect(repository.requests, hasLength(1));
    });
  }

  for (final staleFails in [false, true]) {
    test('older request cannot overwrite newer refresh staleFails=$staleFails',
        () async {
      final older = controller.refreshData();
      final newer = controller.refreshData(force: true);
      repository.requests[1].complete([_row('new_usdt')]);
      expect(await newer, MSXRwaFuturesRefreshResult.success);
      if (staleFails) {
        repository.requests[0].completeError(StateError('offline'));
      } else {
        repository.requests[0].complete([_row('old_usdt')]);
      }
      expect(await older, MSXRwaFuturesRefreshResult.cancelled);
      expect(controller.listData.single.symbol, 'new_usdt');
      expect(controller.isRefreshing, isFalse);
      expect(controller.loadFailed, isFalse);
    });
  }

  test('duplicate non-force refresh is cancelled rather than failed', () async {
    final first = controller.refreshData();
    expect(
        await controller.refreshData(), MSXRwaFuturesRefreshResult.cancelled);
    expect(repository.requests, hasLength(1));
    repository.requests.single.complete([]);
    expect(await first, MSXRwaFuturesRefreshResult.success);
  });

  // 不人为切换 SmartRefresher 状态后再调用回调，避免重复启动刷新。
  // 最新请求成功后，旧下拉被取代只应收起指示器，不显示失败。
  testWidgets('superseded pull stays idle after the latest request succeeds',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MSXRwaFuturesRefreshBody(
      onRefresh: () => controller.refreshData(force: true),
      child: ListView(children: const [Text('RWA')]),
    ))));
    final refresher =
        tester.widget<SmartRefresher>(find.byType(SmartRefresher));
    refresher.onRefresh!();
    final latest = controller.refreshData(force: true);
    repository.requests[1].complete([_row('new_usdt')]);
    await tester.pump();
    expect(await latest, MSXRwaFuturesRefreshResult.success);
    repository.requests[0].complete([_row('old_usdt')]);
    await tester.pump();
    expect(refresher.controller.headerStatus, RefreshStatus.idle);
    expect(controller.listData.single.symbol, 'new_usdt');
    expect(controller.loadFailed, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
