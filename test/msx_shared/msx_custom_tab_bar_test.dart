import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_shared/msx_components/msx_tab_bar/msx_custom_tab_bar.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 模拟业务页：由父组件持有选中索引，Tab 回调时回写
class _Harness extends StatefulWidget {
  const _Harness({super.key});

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int selected = 0;
  final List<int> callbacks = [];

  void select(int index) => setState(() => selected = index);

  @override
  Widget build(BuildContext context) {
    return MSXCustomTabBar(
      defaultSelectedIndex: selected,
      titleList: const ['Email', 'User ID'],
      tabValueChanged: (index) {
        callbacks.add(index);
        setState(() => selected = index);
      },
    );
  }
}

void main() {
  final harnessKey = GlobalKey<_HarnessState>();

  Future<void> pumpHarness(WidgetTester tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.dark(),
        // ignore: prefer_const_constructors
        child: MaterialApp(
          home: Scaffold(body: _Harness(key: harnessKey)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  int tabIndex(WidgetTester tester) =>
      tester.widget<TabBar>(find.byType(TabBar)).controller!.index;

  testWidgets('外部修改 defaultSelectedIndex 后同步选中对应 Tab', (tester) async {
    await pumpHarness(tester);
    expect(tabIndex(tester), 0);

    harnessKey.currentState!.select(1);
    await tester.pumpAndSettle();

    expect(tabIndex(tester), 1);
    // 同步完成后会回调与外部选中一致的索引，调用方需据此忽略
    expect(harnessKey.currentState!.callbacks, [1]);
  });

  testWidgets('父组件重建但 defaultSelectedIndex 不变时不切换也不回调', (tester) async {
    await pumpHarness(tester);

    harnessKey.currentState!.select(0);
    await tester.pumpAndSettle();

    expect(tabIndex(tester), 0);
    expect(harnessKey.currentState!.callbacks, isEmpty);
  });

  testWidgets('用户点击 Tab 后父组件回写同一索引不会重复回调', (tester) async {
    await pumpHarness(tester);

    await tester.tap(find.text('User ID'));
    await tester.pumpAndSettle();

    expect(tabIndex(tester), 1);
    expect(harnessKey.currentState!.selected, 1);
    expect(harnessKey.currentState!.callbacks, [1]);
  });

  testWidgets('外部传入越界索引时保持当前 Tab', (tester) async {
    await pumpHarness(tester);

    harnessKey.currentState!.select(5);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tabIndex(tester), 0);
    expect(harnessKey.currentState!.callbacks, isEmpty);
  });
}
