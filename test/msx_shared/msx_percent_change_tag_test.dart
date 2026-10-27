import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  group('msxPercentChangeIsZero', () {
    test('0% 的各种展示都算平盘', () {
      expect(msxPercentChangeIsZero('+0.00%'), isTrue);
      expect(msxPercentChangeIsZero('+0%'), isTrue);
      expect(msxPercentChangeIsZero('0%'), isTrue);
      expect(msxPercentChangeIsZero('0,00%'), isTrue);
      expect(msxPercentChangeIsZero('-0.00%'), isTrue);
    });

    test('非 0 和缺失文案不算平盘', () {
      expect(msxPercentChangeIsZero('+1.20%'), isFalse);
      expect(msxPercentChangeIsZero('-1.20%'), isFalse);
      expect(msxPercentChangeIsZero('+0.01%'), isFalse);
      expect(msxPercentChangeIsZero('>99,999%'), isFalse);
      expect(msxPercentChangeIsZero('--'), isFalse);
      expect(msxPercentChangeIsZero(null), isFalse);
      expect(msxPercentChangeIsZero(''), isFalse);
    });
  });

  group('msxPercentChangeIsMissing', () {
    test('null、空文案和 -- 算缺失', () {
      expect(msxPercentChangeIsMissing(null), isTrue);
      expect(msxPercentChangeIsMissing(''), isTrue);
      expect(msxPercentChangeIsMissing('   '), isTrue);
      expect(msxPercentChangeIsMissing('--'), isTrue);
    });

    test('有涨跌数字不算缺失', () {
      expect(msxPercentChangeIsMissing('+0.00%'), isFalse);
      expect(msxPercentChangeIsMissing('+1.20%'), isFalse);
      expect(msxPercentChangeIsMissing('-1.20%'), isFalse);
      expect(msxPercentChangeIsMissing('>99,999%'), isFalse);
    });
  });

  group('msxPercentChangeDisplayText', () {
    test('0% 去掉前导正负号', () {
      expect(msxPercentChangeDisplayText('+0.00%'), '0.00%');
      expect(msxPercentChangeDisplayText('-0.00%'), '0.00%');
      expect(msxPercentChangeDisplayText('+0%'), '0%');
      expect(msxPercentChangeDisplayText('0,00%'), '0,00%');
    });

    test('非 0 保留符号，缺失保持占位', () {
      expect(msxPercentChangeDisplayText('+1.20%'), '+1.20%');
      expect(msxPercentChangeDisplayText('-1.20%'), '-1.20%');
      expect(msxPercentChangeDisplayText('>99,999%'), '>99,999%');
      expect(msxPercentChangeDisplayText(null), '--');
      expect(msxPercentChangeDisplayText('--'), '--');
    });
  });

  group('MSXPercentChangeTag 背景色', () {
    final colors = MSXAppThemeData.light().colors;

    Future<void> pumpTag(
      WidgetTester tester, {
      String? change,
      bool isOnline = true,
    }) {
      return tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            home: Scaffold(
              body: MSXPercentChangeTag(
                change: change,
                isOnline: isOnline,
              ),
            ),
          ),
        ),
      );
    }

    Color backgroundOf(WidgetTester tester) {
      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(MSXPercentChangeTag),
          matching: find.byType(Container),
        ),
      );
      return (container.decoration! as BoxDecoration).color!;
    }

    testWidgets('涨跌幅为 0% 时使用 textDisable，且不展示正负号', (tester) async {
      await pumpTag(tester, change: '+0.00%');

      expect(backgroundOf(tester), colors.textDisable);
      expect(find.text('0.00%'), findsOneWidget);
      expect(find.text('+0.00%'), findsNothing);

      await pumpTag(tester, change: '-0.00%');
      expect(backgroundOf(tester), colors.textDisable);
      expect(find.text('0.00%'), findsOneWidget);
      expect(find.text('-0.00%'), findsNothing);
    });

    testWidgets('上涨用 positive，下跌用 negative', (tester) async {
      await pumpTag(tester, change: '+1.20%');
      expect(backgroundOf(tester), colors.positive);

      await pumpTag(tester, change: '-1.20%');
      expect(backgroundOf(tester), colors.negative);
    });

    testWidgets('null、空文案和 -- 使用 textDisable', (tester) async {
      await pumpTag(tester, change: null);
      expect(backgroundOf(tester), colors.textDisable);
      expect(find.text('--'), findsOneWidget);

      await pumpTag(tester, change: '');
      expect(backgroundOf(tester), colors.textDisable);

      await pumpTag(tester, change: '--');
      expect(backgroundOf(tester), colors.textDisable);
      expect(find.text('--'), findsOneWidget);
    });

    testWidgets('未上线仍用禁用灰', (tester) async {
      await pumpTag(tester, change: '+1.20%', isOnline: false);
      expect(backgroundOf(tester), colors.textDisable);
    });
  });

  testWidgets('弹层涨跌幅缺失或为 0 时文字色是 textDisable', (tester) async {
    final colors = MSXAppThemeData.dark().colors;
    const contextKey = Key('change-color');
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.dark(),
        child: const MaterialApp(
          home: SizedBox.shrink(key: contextKey),
        ),
      ),
    );
    final context = tester.element(find.byKey(contextKey));

    expect(msxPopupChangeTextColor(context, null), colors.textDisable);
    expect(msxPopupChangeTextColor(context, '--'), colors.textDisable);
    expect(msxPopupChangeTextColor(context, '0%'), colors.textDisable);
    expect(msxPopupChangeTextColor(context, '+0.00%'), colors.textDisable);
    expect(msxPopupChangeTextColor(context, '-0.00%'), colors.textDisable);
    expect(msxPopupChangeTextColor(context, '+1.20%'), colors.positive);
    expect(msxPopupChangeTextColor(context, '-1.20%'), colors.negative);
  });

  testWidgets('推荐卡片涨跌幅缺失或为 0 时用灰色，且 0 不带正负号', (tester) async {
    final colors = MSXAppThemeData.light().colors;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                MSXQuotaChangeLabel(change: '+0.00%'),
                MSXQuotaChangeLabel(change: '-0.00%'),
                MSXQuotaChangeLabel(change: null),
                MSXQuotaChangeLabel(change: '-0.18%'),
                MSXQuotaChangeLabel(change: '+0.56%'),
              ],
            ),
          ),
        ),
      ),
    );

    final zeros = tester.widgetList<Text>(find.text('0.00%'));
    expect(zeros, hasLength(2));
    for (final text in zeros) {
      expect(text.style?.color, colors.textDisable);
    }
    expect(find.text('+0.00%'), findsNothing);
    expect(find.text('-0.00%'), findsNothing);
    expect(
      tester.widget<Text>(find.text('--')).style?.color,
      colors.textDisable,
    );
    expect(
      tester.widget<Text>(find.text('-0.18%')).style?.color,
      colors.negative,
    );
    expect(
      tester.widget<Text>(find.text('+0.56%')).style?.color,
      colors.positive,
    );
  });
}
