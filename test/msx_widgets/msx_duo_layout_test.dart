import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_duo_card_flow.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';

class _Input extends StatefulWidget {
  const _Input({required this.created, required this.disposed});
  final VoidCallback created;
  final VoidCallback disposed;

  @override
  State<_Input> createState() => _InputState();
}

class _InputState extends State<_Input> {
  final controller = TextEditingController();
  @override
  void initState() {
    super.initState();
    widget.created();
  }

  @override
  void dispose() {
    widget.disposed();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Material(child: TextField(controller: controller));
}

class _LayoutCase {
  const _LayoutCase(this.width, this.height, this.scale, this.wide);
  final double width;
  final double height;
  final double scale;
  final bool wide;
}

void main() {
  testWidgets('双栏遵循宽度、低高度及大字号边界', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final value in const [
      _LayoutCase(839.0, 700.0, 1.0, false),
      _LayoutCase(840.0, 700.0, 1.0, true),
      _LayoutCase(900.0, 479.0, 1.0, false),
      _LayoutCase(900.0, 480.0, 1.0, true),
      _LayoutCase(900.0, 700.0, 1.5, false),
      _LayoutCase(1260.0, 700.0, 1.5, true),
    ]) {
      await tester.pumpWidget(MaterialApp(
          home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: value.width,
          height: value.height,
          child: MediaQuery(
            data: MediaQueryData(
                size: Size(value.width, value.height),
                textScaler: TextScaler.linear(value.scale)),
            child: MSXDuoSplitView(
                primary: const Text('primary'),
                secondary: const Text('secondary'),
                compactBuilder: (context, a, b) => Column(children: [a, b])),
          ),
        ),
      )));
      expect(find.byType(VerticalDivider),
          value.wide ? findsOneWidget : findsNothing,
          reason:
              'width=${value.width},height=${value.height},textScale=${value.scale}');
      expect(tester.takeException(), isNull);
    }
  });

  // 同一个窗口反复折叠，验证实际 StatefulWidget 和输入保留，而非只断言断点函数。
  testWidgets('双栏折叠及键盘变化保留正文实例与输入', (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var created = 0;
    var disposed = 0;
    var width = 390.0;
    var keyboard = 0.0;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(
      builder: (context, setState) {
        update = setState;
        return MediaQuery(
          data: MediaQueryData(
              size: Size(width, 900),
              viewInsets: EdgeInsets.only(bottom: keyboard)),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              height: 700 - keyboard,
              child: MSXDuoSplitView(
                primary: const Text('summary'),
                secondary: _Input(
                  created: () => created++,
                  disposed: () => disposed++,
                ),
                compactBuilder: (context, a, b) => Column(
                  children: [a, Expanded(child: b)],
                ),
              ),
            ),
          ),
        );
      },
    )));
    await tester.enterText(find.byType(TextField), '158.0001');
    for (final size in [900.0, 390.0, 900.0]) {
      update(() => width = size);
      await tester.pump();
      expect(created, 1);
      expect(disposed, 0);
      expect(find.text('158.0001'), findsOneWidget);
    }
    update(() => keyboard = 350);
    await tester.pump();
    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(created, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    expect(disposed, 1);
  });

  testWidgets('首页单列双列保持卡片顺序，跨列摘要不挤进半列', (tester) async {
    var width = 390.0;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(
      builder: (context, setState) {
        update = setState;
        return Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
              width: width,
              child: MSXDuoCardFlow(
                fullWidth: const [true, false, false],
                children: [
                  for (final label in ['balance', 'news', 'market'])
                    SizedBox(
                        key: ValueKey(label), height: 60, child: Text(label)),
                ],
              )),
        );
      },
    )));
    expect(tester.getTopLeft(find.text('market')).dy,
        greaterThan(tester.getTopLeft(find.text('news')).dy));
    update(() => width = 700);
    await tester.pump();
    expect(tester.getTopLeft(find.text('news')).dy,
        tester.getTopLeft(find.text('market')).dy);
    expect(tester.getTopLeft(find.text('market')).dx,
        greaterThan(tester.getTopLeft(find.text('news')).dx));
    expect(
        tester.getSize(find.byKey(const ValueKey('balance')).first).width, 700);
    expect(tester.takeException(), isNull);
  });
}
