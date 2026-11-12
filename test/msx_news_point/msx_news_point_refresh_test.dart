import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_list_footer.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_refresh.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'news_point_test_utils.dart';

/// 顶部下拉：分段拖拽超过默认触发距离（80），松手后等刷新动画走完
Future<void> pullDown(WidgetTester tester) async {
  final gesture = await tester.startGesture(const Offset(200, 300));
  for (var i = 0; i < 4; i++) {
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
  }
  await gesture.up();
  await tester.pump();
  // canRefresh → refreshing → 回调执行需要跨若干动画帧
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('uses the app SmartRefresher and completes after refresh',
      (tester) async {
    var refreshCount = 0;

    await pumpNewsPointApp(
      tester,
      wrapNewsPointTestApp(
        MSXNewsPointRefresh(
          onRefresh: () async => refreshCount++,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [SizedBox(height: 120, child: Text('row'))],
          ),
        ),
      ),
    );

    // 与 App 首页一致，使用 pull_to_refresh 的 SmartRefresher（header 由根部统一配置）
    expect(find.byType(SmartRefresher), findsOneWidget);

    await pullDown(tester);

    expect(refreshCount, 1);

    // 回调结束后刷新头自动收起，不会残留刷新动画
    await tester.pumpAndSettle();
  });

  testWidgets('refresh header collapses when onRefresh throws', (tester) async {
    var refreshCount = 0;

    await pumpNewsPointApp(
      tester,
      wrapNewsPointTestApp(
        MSXNewsPointRefresh(
          onRefresh: () async {
            refreshCount++;
            // 第一次抛异常，验证 finally 里仍会 refreshCompleted
            if (refreshCount == 1) throw StateError('refresh failed');
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [SizedBox(height: 120, child: Text('row'))],
          ),
        ),
      ),
    );

    await pullDown(tester);
    expect(refreshCount, 1);
    // 异常在组件内兜底记录，不会冒泡成未捕获错误
    expect(tester.takeException(), isNull);
    // 刷新头已收起：动画结束、可以再次下拉
    await tester.pumpAndSettle();

    await pullDown(tester);
    expect(refreshCount, 2, reason: '异常后刷新头应已收起，否则第二次下拉不会再触发');
    expect(tester.takeException(), isNull);
  });

  testWidgets('scroll notifications from the inner list reach the refresher',
      (tester) async {
    var loadMoreHits = 0;

    await pumpNewsPointApp(
      tester,
      wrapNewsPointTestApp(
        MSXNewsPointRefresh(
          onRefresh: () async {},
          onScrollNotification: (notification) {
            if (msxNewsPointShouldLoadMore(notification)) loadMoreHits++;
            return false;
          },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: 40,
            itemBuilder: (context, index) =>
                SizedBox(height: 100, child: Text('row$index')),
          ),
        ),
      ),
    );

    // 触底监听挂在 SmartRefresher 外层，仍能收到内部列表的滚动通知
    await tester.drag(find.text('row0'), const Offset(0, -4000));
    await tester.pump();

    expect(loadMoreHits, greaterThan(0));
  });
}
