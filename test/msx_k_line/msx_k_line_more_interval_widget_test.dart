import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_more_interval_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const _intervals = [
  MSXKlineInterval.minute1,
  MSXKlineInterval.minute3,
  MSXKlineInterval.minute5,
  MSXKlineInterval.minute30,
];

void main() {
  // 周期文案走本地化，先初始化 Lokalise 的离线 mock，不访问网络。
  setUp(() async {
    await Lokalise.initMock();
  });

  for (final dark in [false, true]) {
    final mode = dark ? '深色' : '浅色';

    testWidgets('$mode：选中项增加 text primary 描边，其余项无描边', (tester) async {
      await _mount(tester, dark: dark, selected: MSXKlineInterval.minute3);
      final colors = _colors(tester);

      final selected = _decoration(tester, '3分');
      expect(selected.border, isNotNull);
      final side = (selected.border as Border).top;
      expect(side.width, 1);
      expect(side.color, colors.borderInput);
      // 设计稿的选中描边与 text primary 同色。
      expect(side.color, colors.textFirst);

      for (final text in ['1分', '5分', '30分']) {
        expect(_decoration(tester, text).border, isNull, reason: text);
      }
    });

    testWidgets('$mode：选中与未选中使用相同的底色、圆角和文字颜色', (tester) async {
      await _mount(tester, dark: dark, selected: MSXKlineInterval.minute3);
      final colors = _colors(tester);

      for (final text in ['1分', '3分', '5分', '30分']) {
        final decoration = _decoration(tester, text);
        expect(decoration.color, colors.inputBackground, reason: text);
        expect(decoration.borderRadius, BorderRadius.circular(6), reason: text);
        expect(_textColor(tester, text), colors.textFirst, reason: text);
      }
    });
  }

  testWidgets('选中态不再使用主题色高亮', (tester) async {
    await _mount(tester, selected: MSXKlineInterval.minute3);
    final colors = _colors(tester);

    final decoration = _decoration(tester, '3分');
    expect(decoration.color, isNot(colors.mainA20));
    expect(_textColor(tester, '3分'), isNot(colors.main));
  });

  testWidgets('选中描边不改变按钮尺寸', (tester) async {
    await _mount(tester, selected: null);
    final unselectedSize = tester.getSize(_cell('3分'));

    await _mount(tester, selected: MSXKlineInterval.minute3);
    expect(tester.getSize(_cell('3分')), unselectedSize);
  });

  testWidgets('没有选中项时所有按钮都无描边', (tester) async {
    await _mount(tester, selected: null);

    for (final text in ['1分', '3分', '5分', '30分']) {
      expect(_decoration(tester, text).border, isNull, reason: text);
    }
  });

  testWidgets('点击按钮回调所点周期并关闭面板', (tester) async {
    final picked = <MSXKlineInterval>[];
    await _mountDialog(tester, onSelect: picked.add);
    expect(find.text('5分'), findsOneWidget);

    await tester.tap(find.text('5分'));
    await tester.pumpAndSettle();

    expect(picked, [MSXKlineInterval.minute5]);
    expect(find.text('5分'), findsNothing);
  });
}

/// 按钮文字外层的底色/描边容器。
Finder _cell(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(Container)).first;

BoxDecoration _decoration(WidgetTester tester, String text) {
  final container = tester.widget<Container>(_cell(text));
  return container.decoration! as BoxDecoration;
}

Color? _textColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

MSXColors _colors(WidgetTester tester) =>
    tester.element(find.byType(MSXKlineMoreIntervalWidget)).cvColors();

Widget _app({required bool dark, required Widget home}) {
  final theme = dark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
  // 线上使用 MaterialApp.router，popHybrid 内部走 go_router 的 pop，
  // 夹具保持相同路由方式，避免点击后因缺少 GoRouter 而失败。
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => home),
  ]);
  addTearDown(router.dispose);
  return MSXAppTheme(
    theme: theme,
    child: MaterialApp.router(
      routerConfig: router,
      theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      // 对话框路由本身不带 Material，面板里的 InkWell 需要祖先 Material 才能渲染；
      // 测试夹具在 Navigator 外补一层，不改动被测组件。
      builder: (context, child) => Material(
        type: MaterialType.transparency,
        child: child,
      ),
    ),
  );
}

Future<void> _mount(
  WidgetTester tester, {
  bool dark = false,
  required MSXKlineInterval? selected,
}) async {
  await tester.pumpWidget(_app(
    dark: dark,
    home: Scaffold(
      body: MSXKlineMoreIntervalWidget(
        intervals: _intervals,
        selectedInterval: selected,
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _mountDialog(
  WidgetTester tester, {
  required ValueChanged<MSXKlineInterval> onSelect,
}) async {
  await tester.pumpWidget(_app(
    dark: false,
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => showIntervalSelectDialog(
            context: context,
            top: 0,
            intervals: _intervals,
            onSelect: onSelect,
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  // 本地化是异步加载的，等首帧稳定后再找按钮。
  await tester.pumpAndSettle();
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}
