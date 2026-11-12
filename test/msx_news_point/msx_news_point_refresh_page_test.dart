import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_apis/msx_news_point/mock/msx_news_point_mock_data.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/views/msx_news_point_flash_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_section_page.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_article_card.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_flash_item.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'news_point_test_utils.dart';

/// 列表页真实结构回归
///
/// SmartRefresher 只有在直接子节点本身是 ScrollView 时才会取出它的 sliver 注入刷新头。
/// 之前 Section 页与快讯页把 `NotificationListener` 套在 `ListView.builder` 外面传给刷新组件，
/// 结果列表被包进 SliverRefreshBody：视口正好一屏、页面变两层嵌套滚动，
/// 手势被内层吃掉（下拉刷新不触发），外层 maxScrollExtent 恒为 0。
/// 这几个用例直接挂载真实页面，锁住「只有一个滚动视图 + 懒加载 + 触底加载更多」。
void main() {
  setUp(() async {
    await Lokalise.initMock();
    // 麦点生产代码只走真实接口；经路由直达创建的页面未注入仓储，这里显式使用 mock 数据
    MSXNewsPointRepository.debugDefaultRequestExecutor =
        MSXNewsPointMockData.execute;
  });
  tearDown(() => MSXNewsPointRepository.debugDefaultRequestExecutor = null);

  /// 撑满常见手机尺寸，保证列表内容超过一屏
  void usePhoneScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  /// 列表页加载完首屏（mock 接口有 350ms 延迟）
  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    usePhoneScreen(tester);
    await pumpNewsPointApp(tester, wrapNewsPointTestApp(page));
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// SmartRefresher 内部只应有一个滚动视图；多于一个说明列表被塞进了 sliver 里
  Finder listScrollable() => find.descendant(
        of: find.byType(SmartRefresher),
        matching: find.byType(Scrollable),
      );

  ScrollPosition listPosition(WidgetTester tester) =>
      tester.state<ScrollableState>(listScrollable()).position;

  /// 列表必须直接交给 SmartRefresher，否则会退化成嵌套滚动
  void expectDirectScrollViewChild(WidgetTester tester) {
    final refresher =
        tester.widget<SmartRefresher>(find.byType(SmartRefresher));
    expect(refresher.child, isA<ListView>(),
        reason:
            'SmartRefresher 的直接子节点必须是 ScrollView，否则会被包进 SliverToBoxAdapter');
    expect(listScrollable(), findsOneWidget,
        reason: '页面只应有一个滚动视图，嵌套滚动会让下拉刷新手势失效');
  }

  testWidgets('section page renders one lazy scroll view and loads more',
      (tester) async {
    await pumpPage(
      tester,
      const MSXNewsPointSectionPage(
        classKey: MSXNewsPointMockData.traderKey,
        config: MSXNewsPointSectionConfig(groupedByDate: true),
      ),
    );

    expectDirectScrollViewChild(tester);

    final position = listPosition(tester);
    // 视口是屏高量级，而不是 SliverRefreshBody 给的整屏兜底高度
    expect(position.viewportDimension, lessThan(1000));
    // 首屏 20 条，视口内只应构建其中一部分（懒加载仍然生效）
    expect(tester.widgetList(find.byType(MSXNewsPointArticleCard)).length,
        lessThan(20));

    // 滚到底部触发 loadMore，第二页追加后内容变长
    final before = position.maxScrollExtent;
    position.jumpTo(before);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(listPosition(tester).maxScrollExtent, greaterThan(before),
        reason: '触底应触发 loadMore 并追加第二页数据');

    // 追加后可能继续触发下一页，推进时间让 mock 延迟的 Timer 结束
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('flash page renders one lazy scroll view and loads more',
      (tester) async {
    await pumpPage(tester, const MSXNewsPointFlashPage());

    expectDirectScrollViewChild(tester);

    final position = listPosition(tester);
    expect(position.viewportDimension, lessThan(1000));
    expect(tester.widgetList(find.byType(MSXNewsPointFlashItem)).length,
        lessThan(20));

    final before = position.maxScrollExtent;
    position.jumpTo(before);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(listPosition(tester).maxScrollExtent, greaterThan(before));

    await tester.pump(const Duration(seconds: 1));
  });
}
