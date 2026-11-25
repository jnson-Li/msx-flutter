import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_order_layout.dart';
import 'package:msx/msx_widgets/msx_duo_trade_layout.dart';
import 'package:msx/msx_widgets/msx_order_book_depth_area.dart';
import 'package:msx/msx_widgets/msx_page_spacing.dart';

class _Form extends StatefulWidget {
  const _Form({required this.onInit, required this.onDispose});
  final VoidCallback onInit;
  final VoidCallback onDispose;
  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final input = TextEditingController();
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  void dispose() {
    widget.onDispose();
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(controller: input);
}

void main() {
  testWidgets('安全区、键盘和大字号改变时交易表单保持状态，订单区域可滚动到达', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.padding = const FakeViewPadding(
      top: 24,
      left: 64,
      right: 20,
      bottom: 34,
    );
    addTearDown(tester.view.reset);
    var created = 0;
    var disposed = 0;
    var scale = 1.0;
    late StateSetter update;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: SafeArea(
                  child: SingleChildScrollView(
                    controller: scroll,
                    child: Column(
                      children: [
                        MSXDuoTradeLayout(
                          chartBuilder: (_) => const SizedBox(
                            height: 360,
                            child: Text('full-chart'),
                          ),
                          formBuilder: (width) => SizedBox(
                            width: width,
                            child: _Form(
                              onInit: () => created++,
                              onDispose: () => disposed++,
                            ),
                          ),
                          bookBuilder: (_) =>
                              const SizedBox(height: 200, child: Text('book')),
                        ),
                        const SizedBox(
                          height: 240,
                          width: double.infinity,
                          child: Text('orders-bottom'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '123.456789');
    final original = tester.state(find.byType(_Form));
    expect(find.byType(ExpansionTile), findsNothing);
    expect(tester.getTopLeft(find.text('book')).dy,
        tester.getTopLeft(find.text('full-chart')).dy);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(find.byType(ExpansionTile), findsNothing);
    expect(tester.getTopLeft(find.text('book')).dy,
        tester.getTopLeft(find.text('full-chart')).dy);
    expect(
      tester.getTopLeft(find.byType(TextField)).dx,
      greaterThan(tester.getTopLeft(find.text('full-chart')).dx),
    );
    update(() => scale = 1.5);
    await tester.pump();
    expect(find.byType(ExpansionTile), findsNothing);
    expect(identical(tester.state(find.byType(_Form)), original), isTrue);
    update(() => scale = 1);
    tester.view.viewInsets = const FakeViewPadding();
    await tester.pump();
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    expect(find.text('orders-bottom').hitTestable(), findsOneWidget);
    expect(identical(tester.state(find.byType(_Form)), original), isTrue);
    expect(find.text('123.456789'), findsOneWidget);
    expect(created, 1);
    expect(disposed, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    expect(disposed, 1);
  });

  // 同一交易表单连续经历外屏、内屏三个方向、分屏和大字号，检查重排与状态保持。
  // 场景中的侧边 inset 是测试输入，实际值始终由系统 MediaQuery 提供。
  testWidgets('Duo内屏竖向及左右横向重排保留表单，普通屏外屏回退原布局', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var created = 0;
    var disposed = 0;
    State? original;
    final poses = [
      const MapEntry(Size(390, 844), EdgeInsets.only(top: 59, bottom: 34)),
      const MapEntry(Size(466, 678), EdgeInsets.only(right: 84, bottom: 34)),
      const MapEntry(Size(669, 951), EdgeInsets.only(bottom: 34)),
      const MapEntry(Size(951, 669), EdgeInsets.only(right: 84)),
      const MapEntry(Size(951, 669), EdgeInsets.only(left: 84)),
      const MapEntry(Size(550, 700), EdgeInsets.only(left: 64, right: 84)),
      const MapEntry(Size(669, 951), EdgeInsets.only(bottom: 34)),
      const MapEntry(Size(466, 678), EdgeInsets.only(right: 84, bottom: 34)),
      const MapEntry(Size(390, 844), EdgeInsets.only(top: 59, bottom: 34)),
    ];
    for (final pose in poses) {
      tester.view.physicalSize = pose.key;
      for (final scale in [1.0, 1.5]) {
        for (final keyboard in [0.0, 240.0]) {
          await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: pose.key,
                padding: pose.value,
                viewPadding: pose.value,
                viewInsets: EdgeInsets.only(bottom: keyboard),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: MSXPageSafeArea(
                  child: SingleChildScrollView(
                    child: MSXDuoTradeLayout(
                      chartBuilder: (_) => const SizedBox(
                          key: ValueKey('pose-chart'), height: 360),
                      bookBuilder: (width) => SizedBox(
                          key: const ValueKey('pose-book'), width: width, height: 200),
                      formBuilder: (width) => SizedBox(
                        width: width,
                        child: _Form(onInit: () => created++, onDispose: () => disposed++),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ));
          if (original == null) {
            await tester.enterText(find.byType(TextField), '123.456789');
            original = tester.state(find.byType(_Form));
          }
          final chart = tester.getRect(find.byKey(const ValueKey('pose-chart')));
          final book = tester.getRect(find.byKey(const ValueKey('pose-book')));
          final wide = pose.key.width - pose.value.horizontal >= 840 * scale;
          expect(book.top == chart.top, wide);
          expect(book.left, greaterThanOrEqualTo(pose.value.left));
          expect(book.right, lessThanOrEqualTo(pose.key.width - pose.value.right));
          expect(tester.state(find.byType(_Form)), same(original));
          expect(find.text('123.456789'), findsOneWidget);
          expect(created, 1);
          expect(disposed, 0);
          expect(tester.takeException(), isNull);
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
    expect(disposed, 1);
  });

  // 使用真实深度布局及确定的行情夹具，分别验证空盘口和有挂单时的列宽；
  // 外屏测量值作为基准，不需要线上接口正常返回才发现盘口被压缩。
  for (final futures in [false, true]) {
    testWidgets('${futures ? '合约' : '现货'}中栏盘口保留外屏宽度，空数据不收缩且折叠保留输入', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var width = 480.0;
      var empty = false;
      var scale = 1.0;
      var safe = 0.0;
      var created = 0;
      var disposed = 0;
      late StateSetter update;
      final preference = ValueNotifier<int?>(0);
      addTearDown(preference.dispose);
      Widget form(double w) => SizedBox(
        key: const ValueKey('measured-form'),
        width: w,
        child: _Form(onInit: () => created++, onDispose: () => disposed++),
      );
      Widget book(double w) => SizedBox(
        key: const ValueKey('measured-book'),
        width: w,
        height: 440,
        child: MSXOrderBookDepthArea(
          sideBySide: w >= 440,
          ticker: const SizedBox(height: 48, child: Text('latest-price')),
          askBuilder: (count) => _depthRows('asks', count, empty),
          bidBuilder: (count) => _depthRows('bids', count, empty),
        ),
      );
      Widget chart(bool wide) => const SizedBox(
        key: ValueKey('measured-chart'),
        width: double.infinity,
        height: 360,
        child: Text('full-chart'),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: Scaffold(
                  body: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: width,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: safe),
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              futures
                                  ? MSXFuturesOrderLayout(
                                      preference: preference,
                                      chartBuilder: chart,
                                      formBuilder: (w, _) => form(w),
                                      bookBuilder: (w, _) => book(w),
                                    )
                                  : MSXDuoTradeLayout(
                                      chartBuilder: chart,
                                      formBuilder: form,
                                      bookBuilder: book,
                                    ),
                              const SizedBox(
                                key: ValueKey('measured-orders'),
                                width: double.infinity,
                                height: 80,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      final outerWidth = tester
          .getSize(find.byKey(const ValueKey('measured-book')))
          .width;
      await tester.enterText(find.byType(TextField), '0.00000158');
      final original = tester.state(find.byType(_Form));
      for (final innerWidth in [840.0, 900.0, 1000.0, 1100.0, 1400.0]) {
        for (final noData in [false, true]) {
          update(() {
            width = innerWidth;
            empty = noData;
          });
          await tester.pump();
          final chartRect = tester.getRect(
            find.byKey(const ValueKey('measured-chart')),
          );
          final bookRect = tester.getRect(
            find.byKey(const ValueKey('measured-book')),
          );
          final formRect = tester.getRect(
            find.byKey(const ValueKey('measured-form')),
          );
          expect(find.byType(ExpansionTile), findsNothing);
          expect(bookRect.width, inInclusiveRange(200, 220));
          expect(bookRect.width, greaterThanOrEqualTo(outerWidth));
          // 固定窗口下断言真实尺寸，覆盖上下限与比例区间，避免仅确认三栏存在。
          const expectedForms = <int, double>{
            840: 260,
            900: 260,
            1000: 285.6,
            1100: 300,
            1400: 300,
          };
          expect(formRect.width, closeTo(expectedForms[innerWidth.toInt()]!, .001));
          expect(chartRect.width, greaterThanOrEqualTo(316));
          // 图表为视觉主体；不能只看下单比例下降，却仍让图表小于下单区。
          expect(chartRect.width, greaterThanOrEqualTo(formRect.width * 1.2));
          expect(bookRect.left - chartRect.right, closeTo(16, .001));
          expect(formRect.left - bookRect.right, closeTo(16, .001));
          expect(bookRect.top, chartRect.top);
          expect(formRect.top, chartRect.top);
          final asks = tester.getRect(find.byKey(const ValueKey('asks-rows')));
          final bids = tester.getRect(find.byKey(const ValueKey('bids-rows')));
          expect(asks.width, bookRect.width);
          expect(bids.width, bookRect.width);
          expect(asks.bottom, lessThanOrEqualTo(bids.top));
          expect(
            tester.getRect(find.byKey(const ValueKey('measured-orders'))).top,
            greaterThanOrEqualTo(bookRect.bottom),
          );
          expect(identical(tester.state(find.byType(_Form)), original), isTrue);
          expect(tester.takeException(), isNull);
        }
      }
      // 安全区内 940 宽和大字号展开屏也保留中栏；折叠后恢复外屏比例。
      update(() {
        width = 1100;
        safe = 80;
      });
      await tester.pump();
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('measured-book'))).dy,
        tester.getTopLeft(find.byKey(const ValueKey('measured-chart'))).dy,
      );
      update(() {
        width = 1400;
        safe = 0;
        scale = 1.5;
      });
      await tester.pump();
      expect(
        tester.getSize(find.byKey(const ValueKey('measured-book'))).width,
        greaterThanOrEqualTo(300),
      );
      update(() {
        width = 1600;
      });
      await tester.pump();
      expect(find.byType(ExpansionTile), findsNothing);
      expect(
        tester.getSize(find.byKey(const ValueKey('measured-book'))).width,
        greaterThanOrEqualTo(300),
      );
      update(() {
        width = 480;
        scale = 1;
      });
      await tester.pump();
      expect(
        tester.getSize(find.byKey(const ValueKey('measured-book'))).width,
        outerWidth,
      );
      expect(identical(tester.state(find.byType(_Form)), original), isTrue);
      expect(find.text('0.00000158'), findsOneWidget);
      expect(created, 1);
      expect(disposed, 0);
      expect(tester.takeException(), isNull);
    });
  }

  for (final futures in [false, true]) {
    testWidgets('${futures ? '合约' : '现货'}内屏表单移到右侧，折叠和偏好切换保留输入', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var width = 390.0;
      var created = 0;
      var disposed = 0;
      late StateSetter update;
      final preference = ValueNotifier<int?>(0);
      addTearDown(preference.dispose);
      Widget form(double width) => SizedBox(
        width: width,
        child: _Form(onInit: () => created++, onDispose: () => disposed++),
      );
      Widget book(double width) => LayoutBuilder(
        builder: (context, constraints) {
          expect(constraints.minWidth, closeTo(width, .001));
          return SizedBox(width: width, height: 180, child: const Text('book'));
        },
      );
      Widget chart(bool wide) =>
          const SizedBox(height: 200, child: Text('chart'));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: width,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          futures
                              ? MSXFuturesOrderLayout(
                                  preference: preference,
                                  chartBuilder: chart,
                                  formBuilder: (w, _) => form(w),
                                  bookBuilder: (w, _) => book(w),
                                )
                              : MSXDuoTradeLayout(
                                  chartBuilder: chart,
                                  formBuilder: form,
                                  bookBuilder: book,
                                ),
                          const SizedBox(
                            key: ValueKey("bottom-orders"),
                            width: double.infinity,
                            height: 80,
                            child: Text("positions-orders"),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '0.00000158');
      final oldState = tester.state(find.byType(_Form));
      update(() => width = 900);
      await tester.pump();
      expect(
        tester.getSize(find.byType(TextField)).width,
        260,
      );
      expect(find.byType(ExpansionTile), findsNothing);
      expect(find.text("book").hitTestable(), findsOneWidget);
      final formRect = tester.getRect(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(TextField)), formRect);
      final bottom = tester.getRect(
        find.byKey(const ValueKey("bottom-orders")),
      );
      expect(bottom.width, 900);
      expect(
        bottom.top,
        greaterThanOrEqualTo(tester.getRect(find.text("book")).bottom),
      );
      expect(
        tester.getTopLeft(find.byType(TextField)).dx,
        greaterThan(tester.getTopLeft(find.text('book')).dx),
      );
      expect(
        tester.getTopLeft(find.byType(TextField)).dy,
        tester.getTopLeft(find.text('chart')).dy,
      );
      expect(
        tester.getRect(find.text('chart')).top,
        tester.getRect(find.text('book')).top,
      );
      if (futures) {
        preference.value = MSXJCOrderLayoutType.right.index;
        await tester.pump();
      }
      update(() => width = 390);
      await tester.pump();
      expect(identical(tester.state(find.byType(_Form)), oldState), isTrue);
      expect(find.text('0.00000158'), findsOneWidget);
      expect(created, 1);
      expect(disposed, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      expect(disposed, 1);
    });
  }
}

// 夹具保留真实价格/数量两列及每档 20 的高度，避免只测空色块而漏掉挤压。
Widget _depthRows(String side, int count, bool empty) => SizedBox(
  key: ValueKey('$side-rows'),
  width: double.infinity,
  height: count * 20,
  child: Column(
    children: List.generate(
      count,
      (index) => SizedBox(
        height: 20,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  empty ? '--' : '73,891.25',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  empty ? '--' : '0.123456',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
