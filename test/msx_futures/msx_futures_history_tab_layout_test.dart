import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_page.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'msx_futures_history_layout_test_helper.dart';

void main() {
  final memoryMmkv = HistoryLayoutTestMmkv();
  final originalMmkv = MMKVPluginPlatform.instance;
  setUpAll(() async {
    MMKVPluginPlatform.instance = memoryMmkv;
    await MSXMMKVUtil.initialize(rootDir: 'futures-history-tab-layout-test');
  });
  tearDownAll(() => MMKVPluginPlatform.instance = originalMmkv);

  setUp(() async => Lokalise.initMock());

  testWidgets('交易记录页 Tab 标题底部对齐、14px 字号 W500 字重、间距符合规范且支持负值隐藏括号',
      (tester) async {
    final http = MSXRequest();
    final previousHost = http.host;
    http.host = 'fixture.invalid';
    final interceptor = InterceptorsWrapper(onRequest: (request, handler) {
      handler.resolve(Response(
        requestOptions: request,
        statusCode: 200,
        data: {
          'rc': 0,
          'result': {'items': <dynamic>[]}
        },
      ));
    });
    http.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      http.dioForTesting.interceptors.remove(interceptor);
      http.host = previousHost;
    });

    final container = await mountFuturesHistoryWidget(
      tester,
      const MSXJCFuturesHistoryPage(coinType: MSXKlineMarketType.uType),
    );
    expect(tester.takeException(), isNull);

    container.read(currentTotalProvider.notifier).state = 3;
    await tester.pump();
    expect(tester.takeException(), isNull);

    final l10n = Lt.of(tester.element(find.byType(MSXJCFuturesHistoryPage)));
    final currentTab = findHistoryTab(l10n.current_ordering, 3);
    final historyTab = findHistoryTab(l10n.history_order);
    expect(currentTab, findsOneWidget);
    expect(historyTab, findsOneWidget);

    final currentTitleFinder = find.descendant(
      of: currentTab,
      matching: find.text(l10n.current_ordering),
    );
    final currentCountFinder = find.descendant(
      of: currentTab,
      matching: find.text('(3)'),
    );
    final historyTitleFinder = find.descendant(
      of: historyTab,
      matching: find.text(l10n.history_order),
    );

    final currentTitleRect = tester.getRect(currentTitleFinder);
    final currentCountRect = tester.getRect(currentCountFinder);
    final historyTitleRect = tester.getRect(historyTitleFinder);
    final currentTabRect = tester.getRect(currentTab);
    final historyTabRect = tester.getRect(historyTab);
    final tabBarRect = tester.getRect(find.byType(TabBar));

    // 标题与括号间距为 2，底边对齐
    expect(currentCountRect.left - currentTitleRect.right, closeTo(2.0, 0.1));
    expect(currentTitleRect.bottom, closeTo(currentCountRect.bottom, 0.1));

    // 文案距离 3px 下划线上沿为 6px（距 TabBar 底边 9px），且各 Tab 底边一致
    expect(currentTabRect.bottom - currentTitleRect.bottom, closeTo(6.0, 0.5));
    expect(historyTabRect.bottom - historyTitleRect.bottom, closeTo(6.0, 0.5));
    expect(tabBarRect.bottom - currentTitleRect.bottom, closeTo(9.0, 0.5));
    expect(currentTitleRect.bottom, closeTo(historyTitleRect.bottom, 0.1));

    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabBar.indicatorWeight, 3);
    expect(tabBar.labelStyle?.fontSize, 14);
    expect(tabBar.labelStyle?.fontWeight, FontWeight.w500);
    expect(tabBar.unselectedLabelStyle?.fontSize, 14);
    expect(tabBar.unselectedLabelStyle?.fontWeight, FontWeight.w500);

    final titleStyle =
        DefaultTextStyle.of(tester.element(currentTitleFinder)).style;
    final countStyle =
        DefaultTextStyle.of(tester.element(currentCountFinder)).style;
    expect(titleStyle.fontSize, 14);
    expect(titleStyle.fontWeight, FontWeight.w500);
    expect(countStyle.fontSize, 14);
    expect(countStyle.fontWeight, FontWeight.w500);

    // 数量为负时不渲染括号
    container.read(currentTotalProvider.notifier).state = -1;
    await tester.pump();
    expect(findHistoryTab(l10n.current_ordering), findsOneWidget);
    expect(find.text('(3)'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
