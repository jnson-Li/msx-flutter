import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';

/// 行情页横向翻页结束的判断：只处理本层、已经停在整数页、且不是程序切换中的通知。

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TabController tabs;
  late List<int> settled;
  late BuildContext context;

  setUp(() {
    tabs = TabController(length: 3, vsync: const TestVSync());
    settled = [];
  });
  tearDown(() => tabs.dispose());

  /// 通知构造需要一个 BuildContext，这里只挂一个空页面。
  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    context = tester.element(find.byType(SizedBox));
  }

  bool handle(ScrollNotification notification) {
    return handleMSXQuotaPageScrollEnd(notification, tabs, settled.add);
  }

  PageMetrics page(double value) {
    return PageMetrics(
      minScrollExtent: 0,
      maxScrollExtent: 800,
      pixels: value * 400,
      viewportDimension: 400,
      axisDirection: AxisDirection.right,
      viewportFraction: 1,
      devicePixelRatio: 1,
    );
  }

  testWidgets('竖向滚动结束不切换 Tab', (tester) async {
    await mount(tester);

    final handled = handle(ScrollEndNotification(
      metrics: FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 800,
        pixels: 400,
        viewportDimension: 400,
        axisDirection: AxisDirection.down,
        devicePixelRatio: 1,
      ),
      context: context,
    ));

    expect(handled, isFalse);
    expect(settled, isEmpty);
  });

  testWidgets('横向滚动还没结束时不切换 Tab', (tester) async {
    await mount(tester);

    final handled = handle(ScrollUpdateNotification(
      metrics: page(1),
      context: context,
      scrollDelta: 12,
    ));

    expect(handled, isFalse);
    expect(settled, isEmpty);
  });

  testWidgets('停在两个整数页之间时不切换 Tab', (tester) async {
    await mount(tester);

    final handled = handle(ScrollEndNotification(
      metrics: page(1.5),
      context: context,
    ));

    expect(handled, isFalse);
    expect(settled, isEmpty);
  });

  testWidgets('停在整数页时通知这一页', (tester) async {
    await mount(tester);

    final handled = handle(ScrollEndNotification(
      metrics: page(2),
      context: context,
    ));

    expect(handled, isFalse);
    expect(settled, [2]);
  });

  testWidgets('程序切换动画进行中，停在整数页也不切换', (tester) async {
    await mount(tester);
    tabs.animateTo(2);
    expect(tabs.indexIsChanging, isTrue);

    final handled = handle(ScrollEndNotification(
      metrics: page(1),
      context: context,
    ));
    await tester.pumpAndSettle();

    expect(handled, isFalse);
    expect(settled, isEmpty);
    expect(tabs.index, 2);
  });

  testWidgets('内层翻页冒泡上来时，不当成这一层的翻页结果', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: NotificationListener<ScrollNotification>(
        onNotification: handle,
        child: ListView(
          children: [
            SizedBox(
              height: 200,
              child: PageView(
                children: const [Text('inner-0'), Text('inner-1')],
              ),
            ),
          ],
        ),
      ),
    ));

    await tester.fling(find.text('inner-0'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();

    // 内层 PageView 的结束通知深度不是 0，外层不能据此切 Tab。
    expect(settled, isEmpty);
  });
}
