import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_small_assets_exchange_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';

/// 一次分页请求的记录：页码与可由测试控制返回时机的 Completer。
class _Call {
  _Call(this.pageIndex, this.pageSize);

  final int pageIndex;
  final int pageSize;
  final completer = Completer<List<MSXSmallAssetToJuExchangeRecord>?>();
}

MSXSmallAssetToJuExchangeRecord _record(String currency) =>
    MSXSmallAssetToJuExchangeRecord(
      currency: currency,
      amount: '1',
      swapCurrency: 'JU',
      swapAmount: '1',
      fee: '0',
      createTime: 1700000000000,
      orderStatus: 3,
    );

List<MSXSmallAssetToJuExchangeRecord> _records(List<String> names) =>
    names.map(_record).toList();

List<String> _names(MSXWalletSmallAssetsToJuHistoryController c) =>
    c.smallAssetExchangeList.map((e) => e.currency).toList();

void main() {
  // 请求失败时控制器会弹 Toast，需要 WidgetsBinding；无导航上下文时 Toast 直接跳过。
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<_Call> calls;
  late MSXWalletSmallAssetsToJuHistoryController controller;

  setUp(() {
    calls = [];
    controller = MSXWalletSmallAssetsToJuHistoryController(
      fetchRecords: ({required int pageIndex, required int pageSize}) {
        final call = _Call(pageIndex, pageSize);
        calls.add(call);
        return call.completer.future;
      },
    );
  });

  group('分页页码', () {
    test('首次刷新请求第 1 页，成功后下一页为 2', () async {
      final future = controller.getSmallAssetExchangeList(isRefresh: true);
      expect(calls.single.pageIndex, 1);
      expect(calls.single.pageSize, 10);
      calls.single.completer.complete(_records(['A', 'B']));
      await future;

      expect(_names(controller), ['A', 'B']);
      expect(controller.pageIndex, 2);
    });

    test('加载更多按当前页码追加，页码继续递增', () async {
      final first = controller.getSmallAssetExchangeList(isRefresh: true);
      calls[0].completer.complete(_records(['A']));
      await first;

      final more = controller.getSmallAssetExchangeList();
      expect(calls[1].pageIndex, 2);
      calls[1].completer.complete(_records(['B']));
      await more;

      expect(_names(controller), ['A', 'B']);
      expect(controller.pageIndex, 3);
    });

    test('空响应不推进页码，避免下次加载更多跳页', () async {
      final first = controller.getSmallAssetExchangeList(isRefresh: true);
      calls[0].completer.complete(_records(['A']));
      await first;

      final empty = controller.getSmallAssetExchangeList();
      calls[1].completer.complete(null);
      await empty;
      expect(controller.pageIndex, 2);

      final again = controller.getSmallAssetExchangeList();
      expect(calls[2].pageIndex, 2, reason: '空响应后应重试同一页，不能跳到第 3 页');
      calls[2].completer.complete(_records(['B']));
      await again;
      expect(_names(controller), ['A', 'B']);
    });

    test('空列表同样不推进页码', () async {
      final future = controller.getSmallAssetExchangeList();
      calls.single.completer.complete(<MSXSmallAssetToJuExchangeRecord>[]);
      await future;

      expect(controller.pageIndex, 1);
      expect(controller.smallAssetExchangeList, isEmpty);
    });

    test('请求失败不推进页码，也不改动已有列表', () async {
      final first = controller.getSmallAssetExchangeList(isRefresh: true);
      calls[0].completer.complete(_records(['A']));
      await first;

      final failed = controller.getSmallAssetExchangeList();
      calls[1].completer.completeError(Exception('network'));
      await failed;

      expect(controller.pageIndex, 2);
      expect(_names(controller), ['A']);
    });
  });

  group('下拉刷新', () {
    test('刷新固定请求第 1 页，并清空旧列表后写入新数据', () async {
      final first = controller.getSmallAssetExchangeList(isRefresh: true);
      calls[0].completer.complete(_records(['A', 'B']));
      await first;
      final more = controller.getSmallAssetExchangeList();
      calls[1].completer.complete(_records(['C']));
      await more;
      expect(controller.pageIndex, 3);

      final refresh = controller.getSmallAssetExchangeList(isRefresh: true);
      expect(calls[2].pageIndex, 1);
      calls[2].completer.complete(_records(['X']));
      await refresh;

      expect(_names(controller), ['X']);
      expect(controller.pageIndex, 2);
    });

    test('刷新得到空响应时清空列表并把页码复位为第 1 页', () async {
      final first = controller.getSmallAssetExchangeList(isRefresh: true);
      calls[0].completer.complete(_records(['A']));
      await first;

      final refresh = controller.getSmallAssetExchangeList(isRefresh: true);
      calls[1].completer.complete(null);
      await refresh;

      expect(controller.smallAssetExchangeList, isEmpty);
      expect(controller.pageIndex, 1);
    });

    test('刷新失败时保留原列表和页码', () async {
      final first = controller.getSmallAssetExchangeList(isRefresh: true);
      calls[0].completer.complete(_records(['A']));
      await first;

      final refresh = controller.getSmallAssetExchangeList(isRefresh: true);
      calls[1].completer.completeError(Exception('network'));
      await refresh;

      expect(_names(controller), ['A']);
      expect(controller.pageIndex, 2);
    });
  });

  group('并发覆盖', () {
    test('刷新在途时又触发加载更多，旧刷新结果不覆盖新请求', () async {
      final refresh = controller.getSmallAssetExchangeList(isRefresh: true);
      final more = controller.getSmallAssetExchangeList();

      // 新请求（加载更多，页码仍为初始 1）先返回，旧刷新晚返回。
      calls[1].completer.complete(_records(['N']));
      await more;
      calls[0].completer.complete(_records(['OLD']));
      await refresh;

      expect(_names(controller), ['N']);
      expect(controller.pageIndex, 2);
    });

    test('两次刷新并发时以最后发起的为准，即使它先返回', () async {
      final older = controller.getSmallAssetExchangeList(isRefresh: true);
      final newer = controller.getSmallAssetExchangeList(isRefresh: true);

      calls[1].completer.complete(_records(['NEW']));
      await newer;
      calls[0].completer.complete(_records(['OLD1', 'OLD2']));
      await older;

      expect(_names(controller), ['NEW']);
      expect(controller.pageIndex, 2);
    });

    test('控制器关闭后返回的请求被丢弃', () async {
      final future = controller.getSmallAssetExchangeList(isRefresh: true);
      controller.onClose();
      calls.single.completer.complete(_records(['A']));
      await future;

      expect(controller.smallAssetExchangeList, isEmpty);
      expect(controller.pageIndex, 1);
    });
  });
}
