import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

MSXNewFundingRecord _fundRecord(String? id) {
  return MSXNewFundingRecord(
    id: id,
    currency: 'USDT',
    amount: '1.00000000',
    side: 'ADD',
    type: 'TRANSFER_IN',
    bizType: 'SPOT',
    toBizType: 'FUND',
    timestamp: 1792489600000,
  );
}

List<MSXNewFundingRecord> _fundRecords(int from, int count) {
  return [for (var i = 0; i < count; i++) _fundRecord('${from + i}')];
}

MSXFundingDepositRecord _depositRecord(String? id) {
  return MSXFundingDepositRecord(
    id: id,
    type: 0,
    currency: 'USDT',
    amount: '199.90000000',
    status: 3,
    createdTimes: 1792489600000,
  );
}

MSXFundingWithdrawRecord _withdrawRecord(String? id) {
  return MSXFundingWithdrawRecord(
    id: id,
    type: 1,
    currency: 'USDT',
    amount: '50.00000000',
    status: 3,
    createdTimes: 1792489600000,
    address: '30293920101',
  );
}

MSXFundingTransferRecord _transferRecord(
  String? id, {
  String bizType = 'FUND',
  String toBizType = 'SPOT',
}) {
  return MSXFundingTransferRecord(
    id: id,
    currency: 'USDT',
    amount: '100.00000000',
    bizType: bizType,
    toBizType: toBizType,
    state: 1,
    createdTime: 1792489600000,
  );
}

/// 隔离真实网络的测试桩：分别记录流水、充值、提现、划转四类接口的查询参数并按序返回预设响应。
class _FakeFundingHistoryRepository extends MSXWalletRepository {
  final fundQueries = <MSXNewFundingRecordQuery>[];
  final depositQueries = <MSXFundingWalletOrderQuery>[];
  final withdrawQueries = <MSXFundingWalletOrderQuery>[];
  final transferQueries = <MSXFundingTransferQuery>[];

  final fundResponses = <Object?>[];
  final depositResponses = <Object?>[];
  final withdrawResponses = <Object?>[];
  final transferResponses = <Object?>[];

  @override
  Future<MSXNewFundingRecordPage?> getFundRecords(
    MSXNewFundingRecordQuery query,
  ) async {
    fundQueries.add(query);
    final next = fundResponses.isEmpty
        ? const MSXNewFundingRecordPage(hasNext: false, items: [])
        : fundResponses.removeAt(0);
    if (next is Future<MSXNewFundingRecordPage?>) {
      return next;
    }
    if (next is Error) {
      throw next;
    }
    return next as MSXNewFundingRecordPage?;
  }

  @override
  Future<MSXFundingDepositPage?> getFundingDepositOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    depositQueries.add(query);
    final next = depositResponses.isEmpty
        ? const MSXFundingDepositPage(hasNext: false, items: [])
        : depositResponses.removeAt(0);
    if (next is Error) {
      throw next;
    }
    return next as MSXFundingDepositPage?;
  }

  @override
  Future<MSXFundingWithdrawPage?> getFundingWithdrawOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    withdrawQueries.add(query);
    final next = withdrawResponses.isEmpty
        ? const MSXFundingWithdrawPage(hasNext: false, items: [])
        : withdrawResponses.removeAt(0);
    if (next is Error) {
      throw next;
    }
    return next as MSXFundingWithdrawPage?;
  }

  @override
  Future<MSXFundingTransferPage?> getFundingTransferRecords(
    MSXFundingTransferQuery query,
  ) async {
    transferQueries.add(query);
    final next = transferResponses.isEmpty
        ? const MSXFundingTransferPage(hasNext: false, items: [])
        : transferResponses.removeAt(0);
    if (next is Error) {
      throw next;
    }
    return next as MSXFundingTransferPage?;
  }
}

void main() {
  group('查询参数与分页响应契约', () {
    test('流水默认请求 page=1、size=20，不传 side 和空 bizScene', () {
      expect(
        const MSXNewFundingRecordQuery().toParameters(),
        {'page': 1, 'size': 20},
      );
    });

    test('流水筛选携带 bizScene 与起止时间', () {
      const query = MSXNewFundingRecordQuery(
        bizScene: 'XCARD',
        startTime: 1000,
        endTime: 2000,
        page: 2,
      );
      expect(query.toParameters(), {
        'page': 2,
        'size': 20,
        'bizScene': 'XCARD',
        'startTime': 1000,
        'endTime': 2000,
      });
    });

    test('充提查询仅查资金账户（bizType=15），携带分页与可选时间', () {
      expect(
        const MSXFundingWalletOrderQuery().toParameters(),
        {'page': 1, 'size': 20, 'bizType': 15},
      );
      expect(
        const MSXFundingWalletOrderQuery(
          page: 3,
          startTime: 10,
          endTime: 20,
        ).toParameters(),
        {'page': 3, 'size': 20, 'bizType': 15, 'startTime': 10, 'endTime': 20},
      );
    });

    test('划转游标查询默认限定资金账户（baseBizType=FUND），起止时间仅在成对提供时生效', () {
      expect(
        const MSXFundingTransferQuery().toParameters(),
        {'direction': 'NEXT', 'limit': 20, 'baseBizType': 'FUND'},
      );
      expect(
        const MSXFundingTransferQuery(startTime: 100).toParameters(),
        {'direction': 'NEXT', 'limit': 20, 'baseBizType': 'FUND'},
      );
      expect(
        const MSXFundingTransferQuery(
          fromId: '9001',
          startTime: 100,
          endTime: 200,
        ).toParameters(),
        {
          'direction': 'NEXT',
          'limit': 20,
          'baseBizType': 'FUND',
          'fromId': '9001',
          'startTime': 100,
          'endTime': 200,
        },
      );
    });

    test('流水与充提分页优先按 totalCount 判断下一页边界，不被 pageCount=当前页条数误导', () {
      List<Map<String, Object>> items(int count) => [
            for (var i = 0; i < count; i++) {'id': '$i'},
          ];
      // 第 1 页恰好满 20 条但 totalCount=20：无下一页。
      expect(
        MSXNewFundingRecordPage.tryParse(
          {'totalCount': 20, 'pageCount': 20, 'items': items(20)},
          page: 1,
          pageSize: 20,
        )!.hasNext,
        isFalse,
      );
      // 第 1 页满 20 条且 totalCount=21：有下一页。
      expect(
        MSXNewFundingRecordPage.tryParse(
          {'totalCount': 21, 'pageCount': 20, 'items': items(20)},
          page: 1,
          pageSize: 20,
        )!.hasNext,
        isTrue,
      );
      // 充值第 2 页返回 1 条（pageCount=1, totalCount=21）：无下一页。
      expect(
        MSXFundingDepositPage.tryParse(
          {'totalCount': 21, 'pageCount': 1, 'items': items(1)},
          page: 2,
          pageSize: 20,
        )!.hasNext,
        isFalse,
      );
      // 缺省 totalCount 与 hasNext 时，满 20 条才视为仍有下一页。
      expect(
        MSXNewFundingRecordPage.tryParse({'items': items(20)})!.hasNext,
        isTrue,
      );
      expect(
        MSXNewFundingRecordPage.tryParse({'items': items(19)})!.hasNext,
        isFalse,
      );
    });

    test('划转记录收支符号以 FUND 账户进出为准，异常非资金账户记录按转出减号兜底', () {
      expect(
        _transferRecord('1', bizType: 'SPOT', toBizType: 'FUND').amountSign,
        MSXFundingAmountSign.plus,
      );
      expect(
        _transferRecord('2', bizType: 'FUND', toBizType: 'FUTURES_RWA_U')
            .amountSign,
        MSXFundingAmountSign.minus,
      );
      expect(
        _transferRecord('3', bizType: 'SPOT', toBizType: 'FUTURES_U')
            .amountSign,
        MSXFundingAmountSign.minus,
      );
    });
  });

  group('列表去重契约', () {
    test('按 itemId 剔除已加载记录和同页重复项，无 id 项原样保留', () {
      final result = excludeLoadedFundingItems(
        [
          MSXFundingHistoryDepositItem(_depositRecord('1')),
          MSXFundingHistoryDepositItem(_depositRecord(null)),
        ],
        [
          MSXFundingHistoryDepositItem(_depositRecord('1')),
          MSXFundingHistoryDepositItem(_depositRecord('2')),
          MSXFundingHistoryDepositItem(_depositRecord('2')),
          MSXFundingHistoryDepositItem(_depositRecord(null)),
          MSXFundingHistoryDepositItem(_depositRecord('')),
        ],
      );
      expect(result.map((e) => e.itemId).toList(), ['2', null, '']);
    });
  });

  group('多 Tab 控制器懒加载、分页与状态流转', () {
    late MSXUserInfoModel? previousUser;
    late _FakeFundingHistoryRepository repository;
    late MSXWalletNewFundingHistoryController controller;

    setUp(() {
      previousUser = MSXUserInfoCase().getUserInfoCase;
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
        ..userId = 1
        ..token = 'mock-token';
      repository = _FakeFundingHistoryRepository();
      controller = MSXWalletNewFundingHistoryController(repository: repository);
    });

    tearDown(() {
      controller.onClose();
      MSXUserInfoCase().setUserInfoCase = previousUser;
    });

    test('总览页码翻页、去重与异常重试保持列表一致', () async {
      repository.fundResponses.addAll([
        MSXNewFundingRecordPage(hasNext: true, items: _fundRecords(1, 20)),
        null,
        StateError('network'),
        MSXNewFundingRecordPage(hasNext: false, items: _fundRecords(20, 3)),
      ]);

      await controller.reload(replaceWithLoading: true);
      final parseFailed = await controller.loadMore();
      final thrown = await controller.loadMore();
      final last = await controller.loadMore();
      final afterEnd = await controller.loadMore();

      expect(parseFailed.success, isFalse);
      expect(thrown.success, isFalse);
      expect(last.hasMore, isFalse);
      expect(afterEnd.hasMore, isFalse);
      expect(
        repository.fundQueries.map((q) => q.page).toList(),
        [1, 2, 2, 2],
      );
      // 第 2 页首条 id=20 与第 1 页末条去重后共 22 条。
      expect(controller.itemsOf(MSXFundingHistoryTab.overview), hasLength(22));
    });

    test('业务子 Tab 懒加载按契约携带对应 bizScene，空投 Tab 零请求直接展示空状态', () async {
      repository.fundResponses.addAll([
        MSXNewFundingRecordPage(hasNext: false, items: [_fundRecord('1')]),
        MSXNewFundingRecordPage(hasNext: false, items: [_fundRecord('2')]),
        MSXNewFundingRecordPage(hasNext: false, items: [_fundRecord('3')]),
        MSXNewFundingRecordPage(hasNext: false, items: [_fundRecord('4')]),
      ]);

      await controller.selectTab(MSXFundingHistoryTab.xcard);
      await controller.selectTab(MSXFundingHistoryTab.preIpo);
      await controller.selectTab(MSXFundingHistoryTab.activityReward);
      await controller.selectTab(MSXFundingHistoryTab.rebate);
      await controller.selectTab(MSXFundingHistoryTab.airdrop);
      // 再次切回已对齐同一筛选版本的 xcard，不重复发请求。
      final cached = await controller.selectTab(MSXFundingHistoryTab.xcard);

      expect(cached, isNull);
      expect(
        repository.fundQueries.map((q) => q.bizScene).toList(),
        ['XCARD', 'IPO', 'WELFARE', 'REBATE'],
      );
      expect(
        controller.loadKindOf(MSXFundingHistoryTab.airdrop).value,
        MSXNewFundingHistoryLoadKind.empty,
      );
      expect(controller.itemsOf(MSXFundingHistoryTab.airdrop), isEmpty);
    });

    test('充值、提现资金账户页码加载（bizType=15）及划转资金账户游标加载（baseBizType=FUND）各自独立推进',
        () async {
      repository.depositResponses.add(
        MSXFundingDepositPage(hasNext: false, items: [_depositRecord('d1')]),
      );
      repository.withdrawResponses.add(
        MSXFundingWithdrawPage(hasNext: false, items: [_withdrawRecord('w1')]),
      );
      repository.transferResponses.addAll([
        MSXFundingTransferPage(
          hasNext: true,
          items: [_transferRecord('t10'), _transferRecord('t9')],
        ),
        MSXFundingTransferPage(
          hasNext: false,
          items: [_transferRecord('t8')],
        ),
      ]);

      await controller.selectTab(MSXFundingHistoryTab.deposit);
      await controller.selectTab(MSXFundingHistoryTab.withdraw);
      await controller.selectTab(MSXFundingHistoryTab.transfer);
      await controller.loadMore(tab: MSXFundingHistoryTab.transfer);

      expect(repository.depositQueries.single.toParameters(), {
        'page': 1,
        'size': 20,
        'bizType': 15,
      });
      expect(repository.withdrawQueries.single.toParameters(), {
        'page': 1,
        'size': 20,
        'bizType': 15,
      });
      expect(
        repository.transferQueries.every((q) => q.baseBizType == 'FUND'),
        isTrue,
      );
      expect(
        repository.transferQueries.map((q) => q.fromId).toList(),
        [null, 't9'],
      );
      expect(controller.itemsOf(MSXFundingHistoryTab.transfer), hasLength(3));
    });

    test('修改时间筛选立即刷新当前 Tab 并使非激活已加载 Tab 失效重拉，同时淘汰过期请求', () async {
      final staleCompleter = Completer<MSXNewFundingRecordPage?>();
      repository.fundResponses.addAll([
        staleCompleter.future,
        MSXNewFundingRecordPage(hasNext: false, items: [_fundRecord('fresh')]),
      ]);
      repository.depositResponses.addAll([
        MSXFundingDepositPage(hasNext: false, items: [_depositRecord('old-d')]),
        MSXFundingDepositPage(hasNext: false, items: [_depositRecord('new-d')]),
      ]);

      await controller.selectTab(MSXFundingHistoryTab.deposit);
      expect(controller.itemsOf(MSXFundingHistoryTab.deposit), hasLength(1));

      final staleFuture = controller.selectTab(MSXFundingHistoryTab.overview);
      final start = DateTime(2026, 10, 1);
      final end = DateTime(2026, 10, 7, 23, 59, 59);
      await controller.applyDate(
        kind: MSXNewFundingDateFilterKind.last7,
        start: start,
        end: end,
      );
      staleCompleter.complete(
        MSXNewFundingRecordPage(hasNext: false, items: [_fundRecord('stale')]),
      );
      final staleResult = await staleFuture;

      expect(staleResult?.applied, isFalse);
      expect(
        controller.itemsOf(MSXFundingHistoryTab.overview).single.itemId,
        'fresh',
      );
      // 切回充值 Tab 时因筛选代数已变更，自动携带时间参数重新拉取。
      await controller.selectTab(MSXFundingHistoryTab.deposit);
      expect(repository.depositQueries, hasLength(2));
      expect(
        repository.depositQueries.last.startTime,
        start.millisecondsSinceEpoch,
      );
      expect(
        controller.itemsOf(MSXFundingHistoryTab.deposit).single.itemId,
        'new-d',
      );
    });

    test('退出登录事件清空所有 Tab 已加载记录并置为空状态', () async {
      controller.onInit();
      // onInit 已触发一次 overview 加载；再加载一次 deposit。
      await Future<void>.delayed(Duration.zero);
      repository.depositResponses.add(
        MSXFundingDepositPage(hasNext: true, items: [_depositRecord('d1')]),
      );
      await controller.selectTab(MSXFundingHistoryTab.deposit);
      expect(controller.itemsOf(MSXFundingHistoryTab.deposit), isNotEmpty);

      MSXUserInfoCase().setUserInfoCase = null;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await Future<void>.delayed(Duration.zero);

      for (final tab in MSXFundingHistoryTab.values) {
        expect(controller.itemsOf(tab), isEmpty);
        expect(controller.hasMoreOf(tab).value, isFalse);
        expect(
          controller.loadKindOf(tab).value,
          MSXNewFundingHistoryLoadKind.empty,
        );
      }
    });

    test('指定 initialTab=withdraw 初始化时直接加载提现列表且不请求总览接口', () async {
      repository.withdrawResponses.add(
        MSXFundingWithdrawPage(hasNext: false, items: [_withdrawRecord('w99')]),
      );
      final withdrawController = MSXWalletNewFundingHistoryController(
        repository: repository,
        initialTab: MSXFundingHistoryTab.withdraw,
      );
      addTearDown(withdrawController.onClose);

      withdrawController.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(withdrawController.activeTab.value, MSXFundingHistoryTab.withdraw);
      expect(repository.fundQueries, isEmpty);
      expect(repository.depositQueries, isEmpty);
      expect(repository.withdrawQueries, hasLength(1));
      expect(
        withdrawController
            .itemsOf(MSXFundingHistoryTab.withdraw)
            .single
            .itemId,
        'w99',
      );
    });
  });
}
