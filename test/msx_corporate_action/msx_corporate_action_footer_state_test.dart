import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_filter_sheet.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_tabs.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'msx_corporate_action_fake_repository.dart';

MSXCorporateActionItem _item(String id) => MSXCorporateActionItem(
      id: id,
      companyName: '苹果',
      symbol: 'AAPL',
      type: MSXCorporateActionType.split,
      status: MSXCorporateActionStatus.executing,
      ratio: '1:4',
    );

MSXCorporateActionPageResult _page(
  List<String> ids, {
  required int total,
  int page = 1,
}) =>
    MSXCorporateActionPageResult(
      items: [for (final id in ids) _item(id)],
      total: total,
      page: page,
      size: ids.length,
    );

/// 每次请求都由测试手动放行，用来构造请求交错和过期的时序。
class _GatedRepository extends MSXCorporateActionFakeRepository {
  final gates = <Completer<MSXCorporateActionPageResult?>>[];

  @override
  Future<MSXCorporateActionPageResult?> getRecords({
    required MSXCorporateActionTab tab,
    String type = 'ALL',
    String? symbol,
    String? startDate,
    String? endDate,
    int page = 1,
    int size = 20,
  }) {
    calls.add(MSXCorporateActionFakeCall(
      tab: tab,
      type: type,
      startDate: startDate,
      endDate: endDate,
      page: page,
      size: size,
    ));
    final gate = Completer<MSXCorporateActionPageResult?>();
    gates.add(gate);
    return gate.future;
  }
}

void main() {
  setUp(() async {
    isolateCompanyLogoDirectory(addTearDown);
    await Lokalise.initMock();
  });

  Future<void> mount(
    WidgetTester tester,
    MSXCorporateActionFakeRepository repository,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: RefreshConfiguration(
        enableLoadingWhenFailed: true,
        hideFooterWhenNotFull: false,
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXCorporateActionPage(repository: repository),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
  }

  /// 当前页面里 SmartRefresher 的控制器，用来读取底部状态。
  RefreshController refresherController(WidgetTester tester) =>
      tester.widget<SmartRefresher>(find.byType(SmartRefresher)).controller;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> dragToBottom(
    WidgetTester tester, {
    String listKey = 'corporate_action_ongoing_list',
  }) async {
    final list = find.byKey(ValueKey(listKey));
    await tester.fling(list, const Offset(0, -3000), 3000);
    await tester.pump();
  }

  group('过期的翻页响应不改变底部状态', () {
    testWidgets('翻页期间被刷新取代：过期响应返回后底部仍由刷新负责，不被标成没有更多', (tester) async {
      final repo = _GatedRepository();
      await mount(tester, repo);
      // 第 1 页：6 条，还有下一页
      repo.gates[0]
          .complete(_page([for (var i = 0; i < 6; i++) 'a$i'], total: 12));
      await settle(tester);
      expect(
          tester
              .widget<SmartRefresher>(find.byType(SmartRefresher))
              .enablePullUp,
          isTrue);

      // 上拉触发翻页（第 2 页挂起）
      await dragToBottom(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(repo.calls.last.page, 2);
      final controller = refresherController(tester);

      // 翻页挂起期间用户下拉刷新：刷新请求发出，把翻页请求取代成过期。
      // requestRefresh 走的是和真实下拉完全相同的 onRefresh 回调。
      unawaited(
          controller.requestRefresh(duration: const Duration(milliseconds: 1)));
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester);
      expect(repo.calls.last.page, 1, reason: '刷新应当发出第 1 页请求');

      // 刷新先完成：新的第 1 页仍有下一页，刷新流程把底部恢复成可上拉。
      // 此时刷新已经结束（reloading=false），后面到达的过期翻页响应不再有
      // 「重载进行中」这层保护，只能靠自己的过期判断不去改底部。
      repo.gates[2]
          .complete(_page([for (var i = 0; i < 6; i++) 'n$i'], total: 12));
      await settle(tester);
      expect(controller.footerStatus, isNot(LoadStatus.noMore));

      // 过期的翻页响应（第 2 页，total=12 即最后一页）此时才回来：
      // 若它被当成有效结果，就会把底部标成「没有更多」，而新列表其实还有下一页。
      repo.gates[1].complete(
          _page([for (var i = 0; i < 6; i++) 'b$i'], total: 12, page: 2));
      await settle(tester);
      expect(controller.footerStatus, isNot(LoadStatus.noMore),
          reason: '过期响应不应改动底部状态');
      expect(
          tester
              .widget<SmartRefresher>(find.byType(SmartRefresher))
              .enablePullUp,
          isTrue,
          reason: '新的第 1 页还有下一页，上拉应仍然可用');
    });
  });

  group('刷新进行中上拉：被拦截的翻页不能让底部一直转', () {
    testWidgets('刷新还没返回时用户上拉：不发翻页请求，刷新返回后底部不停留在加载中', (tester) async {
      final repo = _GatedRepository();
      await mount(tester, repo);
      repo.gates[0]
          .complete(_page([for (var i = 0; i < 6; i++) 'a$i'], total: 12));
      await settle(tester);
      final controller = refresherController(tester);

      // 下拉刷新发出，请求挂起（列表保留旧数据，page、hasMore 仍是旧值）。
      // requestRefresh 走的是和真实下拉完全相同的 onRefresh 回调。
      unawaited(
          controller.requestRefresh(duration: const Duration(milliseconds: 1)));
      await tester.pump(const Duration(milliseconds: 300));
      final callsAfterRefresh = repo.calls.length;
      expect(callsAfterRefresh, 2, reason: '首次加载 1 次 + 下拉刷新 1 次，刷新必须已经发出');
      expect(repo.calls.last.page, 1, reason: '刷新应发出第 1 页');

      // 刷新还没返回，用户又上拉到底
      await dragToBottom(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(repo.calls.length, callsAfterRefresh, reason: '刷新期间不应发起翻页请求');

      // 刷新返回：刷新流程会收起头部并把底部恢复成可上拉
      repo.gates.last
          .complete(_page([for (var i = 0; i < 6; i++) 'n$i'], total: 12));
      await settle(tester);

      expect(controller.footerStatus, isNot(LoadStatus.loading),
          reason: '被拦截的翻页触发过底部加载，刷新结束后不能一直停在加载中');
    });
  });

  group('应用筛选后底部状态重置', () {
    /// 真实地把底部推到「没有更多」：先有下一页，上拉翻到最后一页。
    /// 直接调 loadNoData 不行——页面没启用上拉时控件不会进入 noMore，前置条件就不成立。
    Future<RefreshController> reachNoMore(
      WidgetTester tester,
      _GatedRepository repo,
    ) async {
      repo.gates[0]
          .complete(_page([for (var i = 0; i < 6; i++) 'a$i'], total: 12));
      await settle(tester);
      await dragToBottom(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(repo.calls.last.page, 2, reason: '应已发起第 2 页');
      // 第 2 页是最后一页：total=12，已覆盖全部
      repo.gates[1].complete(
          _page([for (var i = 0; i < 6; i++) 'b$i'], total: 12, page: 2));
      await settle(tester);
      final controller = refresherController(tester);
      expect(controller.footerStatus, LoadStatus.noMore,
          reason: '前置条件：翻到最后一页后底部应是没有更多');
      return controller;
    }

    Future<void> applySplitFilter(WidgetTester tester) async {
      await tester.tap(find.byKey(MSXTabs.suffixKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.eventKey(
          MSXCorporateActionEventFilter.split)));
      await tester.pump();
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.confirmKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('已翻到最后一页（没有更多）后改筛选：新结果还有下一页时底部状态被重置', (tester) async {
      final repo = _GatedRepository();
      await mount(tester, repo);
      final refresh = await reachNoMore(tester, repo);

      await applySplitFilter(tester);
      // 筛选后的第 1 页：总数 12，只回来 6 条，还有下一页
      repo.gates[2]
          .complete(_page([for (var i = 0; i < 6; i++) 'f$i'], total: 12));
      await settle(tester);

      expect(
          tester
              .widget<SmartRefresher>(find.byType(SmartRefresher))
              .enablePullUp,
          isTrue,
          reason: '筛选后的结果还有下一页，应启用上拉加载');
      expect(refresh.footerStatus, isNot(LoadStatus.noMore),
          reason: '筛选前遗留的「没有更多」必须被重置，否则上拉无法再次触发翻页');
    });

    testWidgets('重置后上拉能真正发起筛选结果的第 2 页', (tester) async {
      final repo = _GatedRepository();
      await mount(tester, repo);
      await reachNoMore(tester, repo);
      await applySplitFilter(tester);
      repo.gates[2]
          .complete(_page([for (var i = 0; i < 6; i++) 'f$i'], total: 12));
      await settle(tester);

      final callsBefore = repo.calls.length;
      await dragToBottom(tester);
      await tester.pump(const Duration(milliseconds: 300));

      expect(repo.calls.length, callsBefore + 1, reason: '底部状态被重置后，上拉应发起下一页请求');
      expect(repo.calls.last.page, 2);
      expect(repo.calls.last.type, 'SPLIT');
    });

    testWidgets('重置只作用于当前 Tab：另一个 Tab 的底部状态不被改动', (tester) async {
      final repo = _GatedRepository();
      await mount(tester, repo);
      await reachNoMore(tester, repo);

      // 切到「已结束」，同样推到没有更多
      await tester.tap(find.text('已结束'));
      await tester.pump();
      await tester.pump();
      repo.gates[2]
          .complete(_page([for (var i = 0; i < 6; i++) 'e$i'], total: 12));
      await settle(tester);
      final endedList =
          find.byKey(const ValueKey('corporate_action_ended_list'));
      expect(endedList, findsOneWidget, reason: '已结束 Tab 的列表应已渲染');
      // 已结束 Tab 的刷新控制器与进行中不同，先确认上拉已启用再触发
      expect(
          tester
              .widget<SmartRefresher>(find.byType(SmartRefresher))
              .enablePullUp,
          isTrue,
          reason: '已结束 Tab 第 1 页后还有下一页，应已启用上拉');
      await dragToBottom(tester, listKey: 'corporate_action_ended_list');
      await tester.pump(const Duration(milliseconds: 300));
      expect(repo.calls.last.page, 2, reason: '已结束 Tab 应已发起第 2 页');
      repo.gates[3].complete(
          _page([for (var i = 0; i < 6; i++) 'e2$i'], total: 12, page: 2));
      await settle(tester);
      final endedRefresh = refresherController(tester);
      expect(endedRefresh.footerStatus, LoadStatus.noMore);

      // 回到「进行中」，在这里应用筛选
      await tester.tap(find.text('进行中'));
      await tester.pump();
      await tester.pump();
      await applySplitFilter(tester);
      repo.gates[4]
          .complete(_page([for (var i = 0; i < 6; i++) 'd$i'], total: 12));
      await settle(tester);

      expect(endedRefresh.footerStatus, LoadStatus.noMore,
          reason: '只应重置当前可见 Tab 的底部状态，已结束 Tab 的不应被动');
    });
  });
}
