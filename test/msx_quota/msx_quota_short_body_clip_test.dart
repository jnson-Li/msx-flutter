import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_short_body_clip.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

void main() {
  testWidgets('可用高度跨过最小布局高度时不重建子树，同一个 RefreshController 不会被重复绑定',
      (tester) async {
    final controller = RefreshController();
    addTearDown(controller.dispose);
    final height = ValueNotifier<double>(200);
    addTearDown(height.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: ValueListenableBuilder<double>(
              valueListenable: height,
              builder: (context, value, _) => SizedBox(
                height: value,
                child: MSXQuotaShortBodyClip(
                  child: Column(
                    children: [
                      const SizedBox(height: 36),
                      Expanded(
                        child: SmartRefresher(
                          controller: controller,
                          child: ListView.builder(
                            itemExtent: 60,
                            itemCount: 20,
                            itemBuilder: (context, index) => Text('row-$index'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // 模拟总览收起过程中 body 高度在 36 上下来回变化。
    for (final value in [120.0, 30.0, 0.0, 160.0, 300.0, 10.0]) {
      height.value = value;
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'height=$value');
    }
  });

  testWidgets('可用高度很小时，内容按最小高度布局并被裁掉，不产生 RenderFlex 溢出', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              height: 70,
              child: MSXQuotaShortBodyClip(
                child: Column(
                  children: [
                    const SizedBox(height: 36),
                    const SizedBox(height: 36),
                    const SizedBox(height: 36),
                    Expanded(child: Container()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(Column)).height, 160);
  });
}
