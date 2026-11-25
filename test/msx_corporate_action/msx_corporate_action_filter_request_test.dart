import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_controller.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_filter_sheet.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_tabs.dart';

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

/// 可手动放行的仓库：用于构造「筛选前发出的请求晚于筛选后返回」的乱序场景。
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

  /// 打开筛选弹层，选择事件类型和时间范围并确认
  Future<void> applyFilterOnPage(
    WidgetTester tester, {
    MSXCorporateActionEventFilter? event,
    MSXCorporateActionTimeFilter? time,
  }) async {
    await tester.tap(find.byKey(MSXTabs.suffixKey));
    await tester.pumpAndSettle();
    if (event != null) {
      await tester
          .tap(find.byKey(MSXCorporateActionFilterSheet.eventKey(event)));
    }
    if (time != null) {
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.timeKey(time)));
    }
    await tester.tap(find.byKey(MSXCorporateActionFilterSheet.confirmKey));
    await tester.pumpAndSettle();
  }

  group('页面筛选触发请求', () {
    testWidgets('确认筛选后按类型和日期范围重新请求当前 Tab，并回到第 1 页', (tester) async {
      final repo = MSXCorporateActionFakeRepository();
      await mountPage(tester, repo);
      expect(repo.calls.single.type, 'ALL');
      expect(repo.calls.single.startDate, isNull);
      expect(repo.calls.single.endDate, isNull);

      await applyFilterOnPage(
        tester,
        event: MSXCorporateActionEventFilter.dividend,
        time: MSXCorporateActionTimeFilter.last7Days,
      );

      expect(repo.calls.length, 2);
      final last = repo.calls.last;
      expect(last.tab, MSXCorporateActionTab.ongoing);
      expect(last.type, 'DIVIDEND');
      // 近 7 天：yyyy-MM-dd 格式的美东日期，结束是美东今天，起始是 6 天前
      final expected = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last7Days);
      expect(last.endDate, expected.endDate);
      expect(last.startDate, expected.startDate);
      expect(RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(last.startDate!), isTrue);
      expect(RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(last.endDate!), isTrue);
      expect(last.page, 1);
    });

    testWidgets('取消筛选弹层不请求', (tester) async {
      final repo = MSXCorporateActionFakeRepository();
      await mountPage(tester, repo);
      await tester.tap(find.byKey(MSXTabs.suffixKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.closeKey));
      await tester.pumpAndSettle();
      expect(repo.calls.length, 1);
    });

    testWidgets('确认的条件与当前一致时不重复请求', (tester) async {
      final repo = MSXCorporateActionFakeRepository();
      await mountPage(tester, repo);
      await applyFilterOnPage(tester);
      expect(repo.calls.length, 1);
    });

    testWidgets('在已结束 Tab 筛选，请求的是已结束 Tab，且回显上次条件', (tester) async {
      final repo = MSXCorporateActionFakeRepository();
      await mountPage(tester, repo);
      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();

      await applyFilterOnPage(tester,
          event: MSXCorporateActionEventFilter.split);
      expect(repo.calls.last.tab, MSXCorporateActionTab.finished);
      expect(repo.calls.last.type, 'SPLIT');

      // 再次打开时回显上次选择的「拆股」，「全部」不再选中
      final handle = tester.ensureSemantics();
      await tester.tap(find.byKey(MSXTabs.suffixKey));
      await tester.pumpAndSettle();
      Tristate selected(MSXCorporateActionEventFilter e) => tester
          .getSemantics(find.byKey(MSXCorporateActionFilterSheet.eventKey(e)))
          .getSemanticsData()
          .flagsCollection
          .isSelected;
      expect(selected(MSXCorporateActionEventFilter.split), Tristate.isTrue);
      expect(selected(MSXCorporateActionEventFilter.all), Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('筛选后切到另一个 Tab，按新条件请求，而不是沿用旧数据', (tester) async {
      final repo = MSXCorporateActionFakeRepository();
      await mountPage(tester, repo);
      // 先加载已结束 Tab，再回到进行中筛选，已结束 Tab 的旧数据必须作废
      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('进行中'));
      await tester.pumpAndSettle();
      expect(repo.calls.length, 2);

      await applyFilterOnPage(tester,
          event: MSXCorporateActionEventFilter.reverseSplit);
      expect(repo.calls.length, 3);

      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      expect(repo.calls.length, 4);
      expect(repo.calls.last.tab, MSXCorporateActionTab.finished);
      expect(repo.calls.last.type, 'REVERSE_SPLIT');
    });
  });

  group('控制器筛选与并发', () {
    test('切换筛选后，筛选前发出的请求返回时被丢弃', () async {
      final repo = _GatedRepository();
      final controller = MSXCorporateActionController(repository: repo);
      final before = controller.reload(MSXCorporateActionTab.ongoing);
      final applying = controller.applyFilter(
        const MSXCorporateActionFilter(
            event: MSXCorporateActionEventFilter.split),
        visibleTab: MSXCorporateActionTab.ongoing,
      );

      repo.gates[1].complete(_page(['split-only']));
      await applying;
      repo.gates[0].complete(_page(['all-types']));
      await before;

      expect(controller.ongoing.items.map((e) => e.id), ['split-only']);
      expect(repo.calls.last.type, 'SPLIT');
    });

    test('筛选变化后另一个 Tab 被重置，切换过去时按新条件重新请求', () async {
      final repo = MSXCorporateActionFakeRepository();
      final controller = MSXCorporateActionController(repository: repo);
      await controller.ensureLoaded(MSXCorporateActionTab.ongoing);
      await controller.ensureLoaded(MSXCorporateActionTab.finished);
      expect(repo.calls.length, 2);

      await controller.applyFilter(
        const MSXCorporateActionFilter(
            event: MSXCorporateActionEventFilter.dividend),
        visibleTab: MSXCorporateActionTab.ongoing,
      );
      // 只重载了当前 Tab；已结束 Tab 被清空，等待切换时加载
      expect(repo.calls.length, 3);
      expect(controller.finished.items, isEmpty);

      await controller.ensureLoaded(MSXCorporateActionTab.finished);
      expect(repo.calls.length, 4);
      expect(repo.calls.last.tab, MSXCorporateActionTab.finished);
      expect(repo.calls.last.type, 'DIVIDEND');
    });

    test('筛选前另一个 Tab 的翻页请求在筛选后返回，不会追加旧条件的数据', () async {
      final repo = _GatedRepository();
      final controller = MSXCorporateActionController(repository: repo);
      // 已结束 Tab 先加载第 1 页（共 3 条，每页 1 条，还有下一页）
      final loading = controller.reload(MSXCorporateActionTab.finished);
      repo.gates[0].complete(MSXCorporateActionPageResult(
          items: [_item('f1')], total: 3, page: 1, size: 1));
      await loading;
      final more = controller.loadMore(MSXCorporateActionTab.finished);

      // 筛选会重载可见的进行中 Tab（gates[2]），同时使已结束 Tab 的翻页请求（gates[1]）失效
      final applying = controller.applyFilter(
        const MSXCorporateActionFilter(
            event: MSXCorporateActionEventFilter.split),
        visibleTab: MSXCorporateActionTab.ongoing,
      );
      repo.gates[2].complete(_page(['split-only']));
      await applying;

      // 旧条件的翻页结果此时才返回，不能写回已被重置的已结束 Tab
      repo.gates[1].complete(MSXCorporateActionPageResult(
          items: [_item('stale-page2')], total: 3, page: 2, size: 1));
      final result = await more;
      expect(result.applied, isFalse);
      expect(controller.finished.items, isEmpty);
      expect(controller.ongoing.items.map((e) => e.id), ['split-only']);
    });

    test('条件没有变化时不重复请求', () async {
      final repo = MSXCorporateActionFakeRepository();
      final controller = MSXCorporateActionController(repository: repo);
      await controller.ensureLoaded(MSXCorporateActionTab.ongoing);
      await controller.applyFilter(const MSXCorporateActionFilter(),
          visibleTab: MSXCorporateActionTab.ongoing);
      expect(repo.calls.length, 1);
    });

    test('翻页沿用当前筛选条件', () async {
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
      await controller.applyFilter(
        const MSXCorporateActionFilter(
          event: MSXCorporateActionEventFilter.dividend,
          time: MSXCorporateActionTimeFilter.last30Days,
        ),
        visibleTab: MSXCorporateActionTab.ongoing,
      );
      await controller.loadMore(MSXCorporateActionTab.ongoing);

      expect(repo.calls.map((c) => c.page), [1, 2]);
      expect(repo.calls.every((c) => c.type == 'DIVIDEND'), isTrue);
      expect(repo.calls.every((c) => c.startDate != null), isTrue);
      expect(repo.calls.every((c) => c.endDate != null), isTrue);
    });
  });

  testWidgets('筛选后列表仍展示接口返回的卡片', (tester) async {
    final repo = MSXCorporateActionFakeRepository();
    await mountPage(tester, repo);
    await applyFilterOnPage(tester, event: MSXCorporateActionEventFilter.split);
    expect(find.byType(MSXCorporateActionItemCard), findsWidgets);
  });
}
