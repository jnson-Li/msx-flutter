import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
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

  test('successful refresh returns success and publishes rows', () async {
    final request = controller.refreshData();
    repository.requests.single.complete([_row('aapl_usdt')]);
    expect(await request, isTrue);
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
    expect(await failed, isFalse);
    expect(controller.listData.single.symbol, 'old_usdt');
    final retry = controller.refreshData(force: true);
    repository.requests.last.complete([_row('new_usdt')]);
    expect(await retry, isTrue);
    expect(controller.listData.single.symbol, 'new_usdt');
  });

  test('first-load failure exposes error state', () async {
    final request = controller.refreshData();
    repository.requests.single.completeError(StateError('offline'));
    expect(await request, isFalse);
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
      expect(await request, isFalse);
      expect(controller.listData, isEmpty);
      expect(stars.reads, 0);
      expect(await controller.refreshData(force: true), isFalse);
      expect(repository.requests, hasLength(1));
    });
  }

  for (final staleFails in [false, true]) {
    test('older request cannot overwrite newer refresh staleFails=$staleFails',
        () async {
      final older = controller.refreshData();
      final newer = controller.refreshData(force: true);
      repository.requests[1].complete([_row('new_usdt')]);
      expect(await newer, isTrue);
      if (staleFails) {
        repository.requests[0].completeError(StateError('offline'));
      } else {
        repository.requests[0].complete([_row('old_usdt')]);
      }
      expect(await older, isFalse);
      expect(controller.listData.single.symbol, 'new_usdt');
      expect(controller.isRefreshing, isFalse);
      expect(controller.loadFailed, isFalse);
    });
  }
}
