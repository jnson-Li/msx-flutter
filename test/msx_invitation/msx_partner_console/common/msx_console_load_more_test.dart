import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_page.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_more_listener.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';

import '../msx_console_test_app.dart';

/// 按页返回 0..total-1 的分页列表；可指定某页首次请求失败，或挂起某页直到测试放行。
class _PagedController extends MSXConsoleListController<int, String> {
  _PagedController({
    required this.total,
    super.pageSize,
    Set<int> failOnce = const {},
    Map<int, Completer<void>> hold = const {},
  })  : _failOnce = {...failOnce},
        _hold = {...hold},
        super(defaultFilter: '', autoLoad: false);

  final int total;
  final Set<int> _failOnce;
  final Map<int, Completer<void>> _hold;
  final List<int> requestedPages = [];

  @override
  Future<MSXConsolePage<int>> fetchPage(
    String filter,
    MSXConsolePageRequest request,
  ) async {
    final page = request.page;
    requestedPages.add(page);
    final hold = _hold.remove(page);
    if (hold != null) {
      await hold.future;
    }
    if (_failOnce.remove(page)) {
      throw StateError('network');
    }
    return MSXConsoleMock.paginate(
      List<int>.generate(total, (i) => i),
      page: page,
      pageSize: request.pageSize,
    );
  }
}

Widget _listPage(_PagedController controller) {
  return Scaffold(
    body: MSXConsoleListPageLayout(
      onRefresh: controller.refreshList,
      onLoadMore: controller.loadMoreOnScroll,
      table: MSXConsoleListTable<int>(
        controller: controller,
        fixedColumnCount: 1,
        columns: [
          MSXConsoleTableColumn<int>(
            title: 'No.',
            width: 120,
            text: (i) => '$i',
          ),
          MSXConsoleTableColumn<int>(
            title: 'Value',
            width: 600,
            text: (i) => 'value-$i',
          ),
        ],
      ),
    ),
  );
}

Future<void> _pumpListPage(
  WidgetTester tester,
  _PagedController controller,
) async {
  await setUpConsoleTest(tester);
  await controller.refreshList();
  await pumpConsoleApp(tester, _listPage(controller));
}

/// 竖向拖到列表底部。
Future<void> _scrollToBottom(WidgetTester tester, {bool settle = true}) async {
  await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -4000));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  tearDown(Get.reset);

  group('列表触底自动加载', () {
    testWidgets('首屏未到底部时不加载，滚到底部附近自动加载下一页', (tester) async {
      final controller = _PagedController(total: 50);
      await _pumpListPage(tester, controller);
      expect(controller.requestedPages, [1]);
      expect(controller.items.length, 20);

      await _scrollToBottom(tester);
      expect(controller.requestedPages, [1, 2]);
      expect(controller.items.length, 40);

      await _scrollToBottom(tester);
      expect(controller.requestedPages, [1, 2, 3]);
      expect(controller.items.length, 50);
      expect(controller.hasMore.value, isFalse);
    });

    testWidgets('没有更多时滚到底部不再请求', (tester) async {
      final controller = _PagedController(total: 20);
      await _pumpListPage(tester, controller);

      await _scrollToBottom(tester);
      await _scrollToBottom(tester);

      expect(controller.requestedPages, [1]);
      expect(find.byKey(MSXConsoleScrollTable.loadMoreKey), findsNothing);
    });

    testWidgets('下一页加载中底部展示转圈，继续滚动不会重复请求', (tester) async {
      final release = Completer<void>();
      final controller = _PagedController(total: 50, hold: {2: release});
      await _pumpListPage(tester, controller);

      await _scrollToBottom(tester, settle: false);
      expect(controller.requestedPages, [1, 2]);
      expect(controller.loadingMore.value, isTrue);
      expect(find.byKey(MSXConsoleScrollTable.loadMoreKey), findsOneWidget);

      await _scrollToBottom(tester, settle: false);
      expect(controller.requestedPages, [1, 2]);

      release.complete();
      await tester.pumpAndSettle();
      expect(controller.items.length, 40);
      expect(find.byKey(MSXConsoleScrollTable.loadMoreKey), findsNothing);
    });

    testWidgets('下一页失败后停在底部不自动重试，点击重试后继续加载', (tester) async {
      final controller = _PagedController(total: 50, failOnce: {2});
      await _pumpListPage(tester, controller);

      await _scrollToBottom(tester);
      expect(controller.requestedPages, [1, 2]);
      expect(controller.items.length, 20);
      final retry = find.byKey(MSXConsoleScrollTable.loadMoreRetryKey);
      expect(retry, findsOneWidget);

      await _scrollToBottom(tester);
      expect(controller.requestedPages, [1, 2]);

      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(controller.requestedPages, [1, 2, 2]);
      expect(controller.items.length, 40);
      expect(retry, findsNothing);
    });

    testWidgets('第一页不足一屏时自动继续加载，直到铺满可滚动区域', (tester) async {
      final controller = _PagedController(total: 100, pageSize: 5);
      await _pumpListPage(tester, controller);

      expect(controller.requestedPages.length, greaterThan(1));
      expect(controller.hasMore.value, isTrue);
      final position = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(CustomScrollView).first,
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      expect(
        position.extentAfter,
        greaterThan(MSXConsoleLoadMoreListener.defaultThreshold),
      );
    });
  });

  group('触底监听只认竖向列表自身的滚动', () {
    testWidgets('横向滑动表格到最右侧不会触发加载，竖向滚到底部才触发', (tester) async {
      await setUpConsoleTest(tester);
      var loads = 0;
      const horizontalKey = Key('horizontal_area');
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleLoadMoreListener(
            onLoadMore: () => loads++,
            child: ListView(
              children: const [
                SingleChildScrollView(
                  key: horizontalKey,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: 3000, height: 200),
                ),
                SizedBox(height: 3000),
              ],
            ),
          ),
        ),
      );

      await tester.drag(find.byKey(horizontalKey), const Offset(-5000, 0));
      await tester.pumpAndSettle();
      expect(loads, 0);

      await tester.drag(find.byType(ListView), const Offset(0, -5000));
      await tester.pumpAndSettle();
      expect(loads, greaterThan(0));
    });
  });

  testWidgets('佣金明细页滚到底部自动加载全部 Mock 数据', (tester) async {
    await setUpConsoleTest(tester);
    late MSXConsoleCommissionController controller;
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleCommissionView(
          market: MSXCommissionMarket.contract,
          create: () => controller = MSXConsoleCommissionController(
            market: MSXCommissionMarket.contract,
            dataSource: MSXConsoleCommissionMockDataSource(
              now: DateTime(2026, 10, 26, 14, 30),
            ),
          ),
        ),
      ),
    );
    expect(controller.items.length, 20);

    await _scrollToBottom(tester);
    expect(controller.items.length, 40);
    await _scrollToBottom(tester);
    expect(controller.items.length, 45);
    expect(controller.hasMore.value, isFalse);
    expect(find.text('加载更多'), findsNothing);
  });
}
