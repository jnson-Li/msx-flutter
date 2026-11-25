import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_cash_flow.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_record.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

import 'msx_corporate_action_fake_repository.dart';

const _tab = MSXFundingHistoryTab.corporateAction;

MSXCorporateActionRecord _record(
  String id, {
  MSXCorporateActionRecordKind kind = MSXCorporateActionRecordKind.cashDividend,
}) =>
    MSXCorporateActionRecord(
      id: id,
      symbol: 'AAPL',
      kind: kind,
      amount: '175',
      currency: 'USDT',
      timestamp: 1763600200000,
      status: MSXCorporateActionRecordStatus.completed,
    );

/// 钱包四个接口一律返回空列表，防止公司行动 Tab 误调用时访问真实网络。
class _WalletRepository extends MSXWalletRepository {
  int calls = 0;

  @override
  Future<MSXNewFundingRecordPage?> getFundRecords(
    MSXNewFundingRecordQuery query,
  ) async {
    calls++;
    return const MSXNewFundingRecordPage(hasNext: false, items: []);
  }

  @override
  Future<MSXFundingDepositPage?> getFundingDepositOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    calls++;
    return const MSXFundingDepositPage(hasNext: false, items: []);
  }

  @override
  Future<MSXFundingWithdrawPage?> getFundingWithdrawOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    calls++;
    return const MSXFundingWithdrawPage(hasNext: false, items: []);
  }

  @override
  Future<MSXFundingTransferPage?> getFundingTransferRecords(
    MSXFundingTransferQuery query,
  ) async {
    calls++;
    return const MSXFundingTransferPage(hasNext: false, items: []);
  }
}

/// 可手动放行的现金流水仓库：用于构造「旧请求晚于新请求返回」的乱序场景。
class _GatedCashFlowRepository
    extends MSXCorporateActionFakeCashFlowRepository {
  final gates = <Completer<MSXCorporateActionCashFlowPage?>>[];

  @override
  Future<MSXCorporateActionCashFlowPage?> getCashFlows({
    MSXCorporateActionCashFlowType type = MSXCorporateActionCashFlowType.all,
    int? startTime,
    int? endTime,
    int page = 1,
    int size = 20,
  }) {
    calls.add(MSXCorporateActionFakeCashFlowCall(
      type: type,
      startTime: startTime,
      endTime: endTime,
      page: page,
      size: size,
    ));
    final gate = Completer<MSXCorporateActionCashFlowPage?>();
    gates.add(gate);
    return gate.future;
  }
}

MSXCorporateActionCashFlowPage _page(List<String> ids,
        {bool hasNext = false}) =>
    MSXCorporateActionCashFlowPage(
      items: [for (final id in ids) _record(id)],
      hasNext: hasNext,
    );

void main() {
  late MSXUserInfoModel? previousUser;

  setUp(() {
    previousUser = MSXUserInfoCase().getUserInfoCase;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  void login() {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
  }

  void logout() {
    MSXUserInfoCase().setUserInfoCase = null;
  }

  MSXWalletNewFundingHistoryController build(
    MSXCorporateActionFakeCashFlowRepository cashFlows, {
    _WalletRepository? wallet,
  }) {
    final controller = MSXWalletNewFundingHistoryController(
      repository: wallet ?? _WalletRepository(),
      corporateActionRepository: cashFlows,
      initialTab: _tab,
    );
    addTearDown(controller.onClose);
    return controller;
  }

  group('首次加载与分页', () {
    test('进入公司行动 Tab 请求第 1 页，记录转为列表项，没有更多时不再翻页', () async {
      login();
      final cashFlows = MSXCorporateActionFakeCashFlowRepository(
        pages: [
          [_record('a'), _record('b')]
        ],
      );
      final controller = build(cashFlows);
      await controller.reload(tab: _tab, replaceWithLoading: true);

      final items = controller.itemsOf(_tab);
      expect(items.map((e) => e.itemId), ['a', 'b']);
      expect(controller.loadKindOf(_tab).value,
          MSXNewFundingHistoryLoadKind.success);
      expect(controller.hasMoreOf(_tab).value, isFalse);
      expect(cashFlows.calls.single.page, 1);
      expect(cashFlows.calls.single.type, MSXCorporateActionCashFlowType.all);
      expect(cashFlows.calls.single.startTime, isNull);
      expect(cashFlows.calls.single.endTime, isNull);
    });

    test('有下一页时上拉追加第 2 页，按 id 去重，最后一页后停止', () async {
      login();
      final cashFlows = MSXCorporateActionFakeCashFlowRepository(
        pages: [
          [_record('a'), _record('b')],
          [_record('b'), _record('c')],
        ],
        total: 4,
      );
      final controller = build(cashFlows);
      await controller.reload(tab: _tab, replaceWithLoading: true);
      expect(controller.hasMoreOf(_tab).value, isTrue);

      final more = await controller.loadMore(tab: _tab);
      expect(more.success, isTrue);
      expect(controller.itemsOf(_tab).map((e) => e.itemId), ['a', 'b', 'c']);
      expect(cashFlows.calls.last.page, 2);
      expect(controller.hasMoreOf(_tab).value, isFalse);

      final calls = cashFlows.calls.length;
      await controller.loadMore(tab: _tab);
      expect(cashFlows.calls.length, calls);
    });

    test('空列表展示空状态，而不是失败，并且确实发过一次请求', () async {
      login();
      final cashFlows = MSXCorporateActionFakeCashFlowRepository(
        pages: [const <MSXCorporateActionRecord>[]],
      );
      final controller = build(cashFlows);
      await controller.reload(tab: _tab, replaceWithLoading: true);

      expect(cashFlows.calls, hasLength(1));
      expect(controller.itemsOf(_tab), isEmpty);
      expect(controller.hasMoreOf(_tab).value, isFalse);
      expect(controller.loadKindOf(_tab).value,
          MSXNewFundingHistoryLoadKind.empty);
    });
  });

  group('失败与重试', () {
    test('首次加载失败进入失败态，重试成功后展示记录', () async {
      login();
      final cashFlows = MSXCorporateActionFakeCashFlowRepository(failing: true);
      final controller = build(cashFlows);
      final failed =
          await controller.reload(tab: _tab, replaceWithLoading: true);
      expect(failed.success, isFalse);
      expect(controller.loadKindOf(_tab).value,
          MSXNewFundingHistoryLoadKind.failed);

      cashFlows.failing = false;
      await controller.reload(tab: _tab, replaceWithLoading: true);
      expect(controller.itemsOf(_tab), hasLength(3));
      expect(controller.loadKindOf(_tab).value,
          MSXNewFundingHistoryLoadKind.success);
    });

    test('响应体缺失按失败处理，不当作空列表', () async {
      login();
      final cashFlows =
          MSXCorporateActionFakeCashFlowRepository(nullBody: true);
      final controller = build(cashFlows);
      await controller.reload(tab: _tab, replaceWithLoading: true);
      expect(controller.loadKindOf(_tab).value,
          MSXNewFundingHistoryLoadKind.failed);
    });

    test('下拉刷新失败保留旧列表；翻页失败保留已加载内容并可从同一页重试', () async {
      login();
      final cashFlows = MSXCorporateActionFakeCashFlowRepository(
        pages: [
          [_record('a')],
          [_record('b')],
        ],
        total: 2,
      );
      final controller = build(cashFlows);
      await controller.reload(tab: _tab, replaceWithLoading: true);

      cashFlows.failing = true;
      final loadMoreFailed = await controller.loadMore(tab: _tab);
      expect(loadMoreFailed.success, isFalse);
      expect(controller.itemsOf(_tab).map((e) => e.itemId), ['a']);

      final refreshFailed =
          await controller.reload(tab: _tab, replaceWithLoading: false);
      expect(refreshFailed.success, isFalse);
      expect(controller.itemsOf(_tab).map((e) => e.itemId), ['a']);
      expect(controller.loadKindOf(_tab).value,
          MSXNewFundingHistoryLoadKind.success);

      cashFlows.failing = false;
      await controller.loadMore(tab: _tab);
      expect(controller.itemsOf(_tab).map((e) => e.itemId), ['a', 'b']);
      // 重试请求的是同一个第 2 页，而不是跳到第 3 页
      expect(cashFlows.calls.last.page, 2);
    });
  });

  group('时间筛选', () {
    test('选择时间范围后以毫秒时间戳请求，翻页沿用同一范围；清除后不再传', () async {
      login();
      final cashFlows = MSXCorporateActionFakeCashFlowRepository(
        pages: [
          [_record('a')],
          [_record('b')],
        ],
        total: 2,
      );
      final controller = build(cashFlows);
      await controller.reload(tab: _tab, replaceWithLoading: true);

      final start = DateTime(2026, 11, 1);
      final end = DateTime(2026, 11, 20, 23, 59, 59, 999);
      await controller.applyDate(
        kind: MSXNewFundingDateFilterKind.range,
        start: start,
        end: end,
      );
      final filtered = cashFlows.calls.last;
      expect(filtered.page, 1);
      expect(filtered.startTime, start.millisecondsSinceEpoch);
      expect(filtered.endTime, end.millisecondsSinceEpoch);

      await controller.loadMore(tab: _tab);
      expect(cashFlows.calls.last.page, 2);
      expect(cashFlows.calls.last.startTime, start.millisecondsSinceEpoch);
      expect(cashFlows.calls.last.endTime, end.millisecondsSinceEpoch);

      await controller.clearDate();
      expect(cashFlows.calls.last.page, 1);
      expect(cashFlows.calls.last.startTime, isNull);
      expect(cashFlows.calls.last.endTime, isNull);
    });
  });

  group('并发与登录态', () {
    test('旧请求晚于新请求返回时被丢弃，不覆盖新结果', () async {
      login();
      final cashFlows = _GatedCashFlowRepository();
      final controller = build(cashFlows);
      final first = controller.reload(tab: _tab, replaceWithLoading: true);
      final second = controller.reload(tab: _tab, replaceWithLoading: true);

      cashFlows.gates[1].complete(_page(['new']));
      await second;
      cashFlows.gates[0].complete(_page(['old']));
      final stale = await first;

      expect(stale.applied, isFalse);
      expect(controller.itemsOf(_tab).map((e) => e.itemId), ['new']);
    });

    test('未登录不请求现金流水，列表为空', () async {
      logout();
      final cashFlows = MSXCorporateActionFakeCashFlowRepository();
      final controller = build(cashFlows);
      await controller.reload(tab: _tab, replaceWithLoading: true);

      expect(cashFlows.calls, isEmpty);
      expect(controller.itemsOf(_tab), isEmpty);
    });

    test('登录后进入页面才请求；退出登录清空已加载的记录', () async {
      logout();
      final cashFlows = MSXCorporateActionFakeCashFlowRepository();
      final controller = build(cashFlows);
      controller.onInit();
      await Future<void>.delayed(Duration.zero);
      expect(cashFlows.calls, isEmpty);

      login();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(cashFlows.calls.length, 1);
      expect(controller.itemsOf(_tab), hasLength(3));

      logout();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(controller.itemsOf(_tab), isEmpty);
    });

    test('公司行动 Tab 不会调用钱包的四个接口', () async {
      login();
      final wallet = _WalletRepository();
      final controller =
          build(MSXCorporateActionFakeCashFlowRepository(), wallet: wallet);
      await controller.reload(tab: _tab, replaceWithLoading: true);
      expect(wallet.calls, 0);
    });
  });
}
