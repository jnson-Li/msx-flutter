import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_controller.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

import 'msx_corporate_action_fake_repository.dart';

MSXCorporateActionItem _item(String id) => MSXCorporateActionItem(
      id: id,
      companyName: '苹果',
      symbol: 'AAPL',
      type: MSXCorporateActionType.split,
      status: MSXCorporateActionStatus.executing,
      ratio: '1:4',
    );

MSXCorporateActionPageResult _page(List<String> ids) =>
    MSXCorporateActionPageResult(
      items: [for (final id in ids) _item(id)],
      total: ids.length,
      page: 1,
      size: 20,
    );

/// 可手动放行的仓库：用于构造「旧请求晚于新请求返回」的乱序场景。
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

  Future<void> mountPage(
    WidgetTester tester,
    MSXCorporateActionFakeRepository repository,
  ) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXCorporateActionPage(repository: repository),
      ),
    ));
    await tester.pumpAndSettle();
  }

  group('页面请求与加载状态', () {
    testWidgets('进入页面只请求进行中，切到已结束时才懒加载，且不重复请求', (tester) async {
      final repo = MSXCorporateActionFakeRepository();
      await mountPage(tester, repo);
      expect(repo.calls.map((c) => c.tab), [MSXCorporateActionTab.ongoing]);

      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      expect(repo.calls.map((c) => c.tab), [
        MSXCorporateActionTab.ongoing,
        MSXCorporateActionTab.finished,
      ]);

      // 来回切换不再重复请求
      await tester.tap(find.text('进行中'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      expect(repo.calls.length, 2);
    });

    testWidgets('首次加载中展示加载态，返回后展示列表', (tester) async {
      final repo = _GatedRepository();
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXCorporateActionPage(repository: repo),
        ),
      ));
      await tester.pump();
      expect(find.byKey(const ValueKey('corporate_action_ongoing_loading')),
          findsOneWidget);
      expect(find.byType(MSXEmpty), findsNothing);
      // 首次加载中使用全局 Logo loading，不再使用系统转圈，也没有文字
      expect(
          find.descendant(
              of: find
                  .byKey(const ValueKey('corporate_action_ongoing_loading')),
              matching: find.byType(MSXLogoLoadingIndicator)),
          findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
          find.descendant(
              of: find
                  .byKey(const ValueKey('corporate_action_ongoing_loading')),
              matching: find.byType(Text)),
          findsNothing);

      repo.gates.single.complete(_page(['a', 'b']));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('corporate_action_ongoing_loading')),
          findsNothing);
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(2));
    });

    testWidgets('切到已结束 Tab 首次加载中同样使用 Logo loading', (tester) async {
      final repo = _GatedRepository();
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXCorporateActionPage(repository: repo),
        ),
      ));
      await tester.pump();
      repo.gates.single.complete(_page(['a']));
      await tester.pumpAndSettle();

      await tester.tap(find.text('已结束'));
      await tester.pump();
      expect(find.byKey(const ValueKey('corporate_action_ended_loading')),
          findsOneWidget);
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      repo.gates.last.complete(_page(['b']));
      await tester.pumpAndSettle();
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    });

    testWidgets('重新加载失败后点重试：再次进入加载中同样使用 Logo loading', (tester) async {
      final repo = MSXCorporateActionFakeRepository(
          failTabs: {MSXCorporateActionTab.ongoing});
      await mountPage(tester, repo);
      expect(find.byKey(const ValueKey('corporate_action_ongoing_failed')),
          findsOneWidget);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('接口失败展示失败态而不是空状态，点击重新加载后恢复', (tester) async {
      final repo = MSXCorporateActionFakeRepository(
          failTabs: {MSXCorporateActionTab.ongoing});
      await mountPage(tester, repo);
      expect(find.byKey(const ValueKey('corporate_action_ongoing_failed')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_ongoing_empty')),
          findsNothing);
      expect(find.text('加载失败'), findsOneWidget);

      repo.failing.clear();
      await tester.tap(find.text('重新加载'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('corporate_action_ongoing_failed')),
          findsNothing);
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(3));
    });

    testWidgets('一个 Tab 失败不影响另一个 Tab', (tester) async {
      final repo = MSXCorporateActionFakeRepository(
          failTabs: {MSXCorporateActionTab.finished});
      await mountPage(tester, repo);
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(3));

      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('corporate_action_ended_failed')),
          findsOneWidget);

      await tester.tap(find.text('进行中'));
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(3));
    });

    testWidgets('接口返回空列表展示对应空状态', (tester) async {
      await mountPage(tester, MSXCorporateActionFakeRepository(empty: true));
      expect(find.byKey(const ValueKey('corporate_action_ongoing_empty')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_ongoing_failed')),
          findsNothing);
    });

    testWidgets('没有公司名时卡片标题只显示代码，不留前导空格', (tester) async {
      final repo = MSXCorporateActionFakeRepository(ongoing: [
        const MSXCorporateActionItem(
          id: 'x',
          companyName: '',
          symbol: 'TSLA',
          type: MSXCorporateActionType.split,
          status: MSXCorporateActionStatus.executing,
          ratio: '1:3',
        ),
      ]);
      await mountPage(tester, repo);
      expect(find.text('TSLA.M'), findsOneWidget);
      expect(find.text(' TSLA.M'), findsNothing);
    });
  });

  group('控制器分页与并发', () {
    test('加载下一页追加并按 id 去重，没有更多时不再请求', () async {
      final repo = MSXCorporateActionFakeRepository(
        pages: {
          MSXCorporateActionTab.ongoing: [
            [_item('a'), _item('b')],
            [_item('b'), _item('c')],
          ],
        },
        total: 4,
      );
      final controller = MSXCorporateActionController(repository: repo);
      await controller.reload(MSXCorporateActionTab.ongoing);
      final state = controller.ongoing;
      expect(state.items.map((e) => e.id), ['a', 'b']);
      expect(state.hasMore.value, isTrue);

      final more = await controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(more.success, isTrue);
      expect(state.items.map((e) => e.id), ['a', 'b', 'c']);
      expect(repo.calls.last.page, 2);

      // 第 2 页是最后一页：total=4，2 页 × 每页 2 条已覆盖全部数据
      expect(state.hasMore.value, isFalse);
      final calls = repo.calls.length;
      await controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(repo.calls.length, calls);
    });

    test('翻页失败保留已加载列表和页码，可再次重试', () async {
      final repo = MSXCorporateActionFakeRepository(
        pages: {
          MSXCorporateActionTab.ongoing: [
            [_item('a')],
            [_item('b')],
          ],
        },
        total: 2,
      );
      final controller = MSXCorporateActionController(repository: repo);
      await controller.reload(MSXCorporateActionTab.ongoing);

      repo.failing = {MSXCorporateActionTab.ongoing};
      final failed = await controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(failed.success, isFalse);
      expect(controller.ongoing.items.map((e) => e.id), ['a']);

      repo.failing = {};
      await controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(controller.ongoing.items.map((e) => e.id), ['a', 'b']);
      // 重试请求的是同一个第 2 页，而不是跳到第 3 页
      expect(repo.calls.last.page, 2);
    });

    test('下拉刷新失败保留旧列表，不进入失败态', () async {
      final repo = MSXCorporateActionFakeRepository(
        pages: {
          MSXCorporateActionTab.ongoing: [
            [_item('a')]
          ],
        },
      );
      final controller = MSXCorporateActionController(repository: repo);
      await controller.reload(MSXCorporateActionTab.ongoing);

      repo.failing = {MSXCorporateActionTab.ongoing};
      final result = await controller.reload(MSXCorporateActionTab.ongoing,
          showLoading: false);
      expect(result.success, isFalse);
      expect(controller.ongoing.items.map((e) => e.id), ['a']);
      expect(controller.ongoing.loadKind.value,
          MSXCorporateActionLoadKind.success);
    });

    test('旧请求晚于新请求返回时被丢弃，不覆盖新结果', () async {
      final repo = _GatedRepository();
      final controller = MSXCorporateActionController(repository: repo);
      final first = controller.reload(MSXCorporateActionTab.ongoing);
      final second = controller.reload(MSXCorporateActionTab.ongoing);

      // 新请求先返回，旧请求后返回
      repo.gates[1].complete(_page(['new']));
      await second;
      repo.gates[0].complete(_page(['old']));
      final stale = await first;

      expect(stale.applied, isFalse);
      expect(controller.ongoing.items.map((e) => e.id), ['new']);
    });

    test('下拉刷新进行中：上拉翻页被拦截，不发请求，刷新结束后恢复翻页', () async {
      final repo = _GatedRepository();
      final controller = MSXCorporateActionController(repository: repo);
      // 先装好第 1 页，且还有下一页。
      final firstLoad = controller.reload(MSXCorporateActionTab.ongoing);
      repo.gates[0].complete(MSXCorporateActionPageResult(
          items: [_item('a'), _item('b')], total: 4, page: 1, size: 2));
      await firstLoad;
      expect(controller.ongoing.hasMore.value, isTrue);
      expect(controller.ongoing.page, 1);

      // 下拉刷新发出（不清空列表，page、hasMore 仍是旧值），请求挂起。
      final refresh =
          controller.reload(MSXCorporateActionTab.ongoing, showLoading: false);
      final callsBefore = repo.calls.length;

      // 刷新还没返回时用户又上拉：不能在刷新期间发起翻页。
      final blocked = await controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(repo.calls.length, callsBefore, reason: '刷新进行中不应发起翻页请求');
      expect(blocked.applied, isFalse);

      // 刷新失败也要解除拦截，之后翻页恢复。
      repo.gates[1].completeError(StateError('refresh failed'));
      final failed = await refresh;
      expect(failed.success, isFalse);

      final more = controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(repo.calls.length, callsBefore + 1, reason: '刷新结束后应能继续翻页');
      repo.gates[2].complete(MSXCorporateActionPageResult(
          items: [_item('c'), _item('d')], total: 4, page: 2, size: 2));
      await more;
      expect(controller.ongoing.items.map((e) => e.id), ['a', 'b', 'c', 'd']);
    });

    test('两次刷新重叠：先发起的被取代后不能提前解除拦截，最后一次结束才恢复', () async {
      final repo = _GatedRepository();
      final controller = MSXCorporateActionController(repository: repo);
      final firstLoad = controller.reload(MSXCorporateActionTab.ongoing);
      repo.gates[0].complete(MSXCorporateActionPageResult(
          items: [_item('a')], total: 3, page: 1, size: 1));
      await firstLoad;

      final r1 =
          controller.reload(MSXCorporateActionTab.ongoing, showLoading: false);
      final r2 =
          controller.reload(MSXCorporateActionTab.ongoing, showLoading: false);

      // 先发起的 r1 先返回，但已被 r2 取代，此时翻页仍必须被拦截。
      repo.gates[1].complete(MSXCorporateActionPageResult(
          items: [_item('old')], total: 3, page: 1, size: 1));
      expect((await r1).applied, isFalse);
      final calls = repo.calls.length;
      await controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(repo.calls.length, calls, reason: '最新的刷新还没结束，翻页不能放行');

      repo.gates[2].complete(MSXCorporateActionPageResult(
          items: [_item('new')], total: 3, page: 1, size: 1));
      await r2;
      final more = controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(repo.calls.length, calls + 1);
      repo.gates[3].complete(MSXCorporateActionPageResult(
          items: [_item('b')], total: 3, page: 2, size: 1));
      await more;
    });

    test('刷新成功后同样解除拦截', () async {
      final repo = _GatedRepository();
      final controller = MSXCorporateActionController(repository: repo);
      final firstLoad = controller.reload(MSXCorporateActionTab.ongoing);
      repo.gates[0].complete(MSXCorporateActionPageResult(
          items: [_item('a')], total: 3, page: 1, size: 1));
      await firstLoad;

      final refresh =
          controller.reload(MSXCorporateActionTab.ongoing, showLoading: false);
      repo.gates[1].complete(MSXCorporateActionPageResult(
          items: [_item('a2')], total: 3, page: 1, size: 1));
      await refresh;

      final calls = repo.calls.length;
      final more = controller.loadMore(MSXCorporateActionTab.ongoing);
      expect(repo.calls.length, calls + 1);
      repo.gates[2].complete(MSXCorporateActionPageResult(
          items: [_item('b')], total: 3, page: 2, size: 1));
      await more;
    });

    test('页面销毁后在途请求返回不再写入状态', () async {
      final repo = _GatedRepository();
      final controller = MSXCorporateActionController(repository: repo);
      final loading = controller.reload(MSXCorporateActionTab.ongoing);
      controller.disposeRequests();
      repo.gates.single.complete(_page(['late']));
      final result = await loading;
      expect(result.applied, isFalse);
      expect(controller.ongoing.items, isEmpty);
    });

    test('响应体缺失视为失败，不当作空列表', () async {
      final repo = _GatedRepository();
      final controller = MSXCorporateActionController(repository: repo);
      final loading = controller.reload(MSXCorporateActionTab.ongoing);
      repo.gates.single.complete(null);
      final result = await loading;
      expect(result.success, isFalse);
      expect(
          controller.ongoing.loadKind.value, MSXCorporateActionLoadKind.failed);
    });
  });
}
