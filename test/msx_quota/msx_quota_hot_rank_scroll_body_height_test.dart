import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_hot_rank_scroll.dart';

void main() {
  testWidgets('外层滚动期间 body 约束高度保持不变，列表不会逐帧重新布局', (tester) async {
    final heights = <double>{};
    var itemBuilds = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MSXQuotaHotRankScroll(
            headerSliverBuilder: (context, innerBoxIsScrolled) => const [
              SliverToBoxAdapter(child: SizedBox(height: 900)),
            ],
            body: LayoutBuilder(
              builder: (context, constraints) {
                heights.add(constraints.maxHeight);
                return ListView.builder(
                  itemExtent: 60,
                  itemCount: 100,
                  itemBuilder: (context, index) {
                    itemBuilds++;
                    return Text('row $index');
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final initialBuilds = itemBuilds;

    // 手指在总览区域上划，外层逐帧滚动，列表区域可视高度随之变化。
    final gesture = await tester.startGesture(const Offset(200, 300));
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();

    expect(heights.length, 1, reason: 'body 高度不应随外层滚动变化: $heights');
    // 固定高度后外层滚动不应再触发列表行重建。
    expect(itemBuilds, initialBuilds);
  });
}
