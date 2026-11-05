import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_option_bottom_sheet.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  Widget wrap(Widget home) {
    return MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: home,
      ),
    );
  }

  group('记录分流弹窗', () {
    /// 挂载一个按钮，点击后弹出记录分流弹窗，并记录两个回调的触发次数。
    Future<Map<String, int>> openSheet(WidgetTester tester) async {
      final calls = {'assets': 0, 'orders': 0};
      await tester.pumpWidget(wrap(Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showWalletRecordEntrySheet(
              context,
              onAssets: () => calls['assets'] = calls['assets']! + 1,
              onOrders: () => calls['orders'] = calls['orders']! + 1,
            ),
            child: const Text('entry'),
          ),
        ),
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('entry'));
      await tester.pumpAndSettle();
      return calls;
    }

    Lt strings(WidgetTester tester) =>
        Lt.of(tester.element(find.byType(MSXOptionBottomSheet)));

    testWidgets('展示「选择历史记录」标题，资产、订单两行右侧都是箭头，没有对号', (tester) async {
      await openSheet(tester);

      final lt = strings(tester);
      expect(find.text(lt.wallet_record_entry_title), findsOneWidget);
      expect(find.text(lt.property), findsOneWidget);
      expect(find.text(lt.flutter_home_popup_order_title), findsOneWidget);
      expect(find.byKey(MSXOptionBottomSheet.arrowKey), findsNWidgets(2));
      expect(find.byKey(MSXOptionBottomSheet.checkedKey), findsNothing);
      expect(find.text(lt.cancel), findsNothing);
    });

    testWidgets('点「资产」只触发资产回调并关闭弹窗', (tester) async {
      final calls = await openSheet(tester);

      await tester.tap(find.text(strings(tester).property));
      await tester.pumpAndSettle();

      expect(calls, {'assets': 1, 'orders': 0});
      expect(find.byType(MSXOptionBottomSheet), findsNothing);
    });

    testWidgets('点「订单」只触发订单回调并关闭弹窗', (tester) async {
      final calls = await openSheet(tester);

      await tester
          .tap(find.text(strings(tester).flutter_home_popup_order_title));
      await tester.pumpAndSettle();

      expect(calls, {'assets': 0, 'orders': 1});
      expect(find.byType(MSXOptionBottomSheet), findsNothing);
    });
  });

  group('选项弹窗对号模式（资金流水类型筛选）', () {
    testWidgets('只有选中行显示对号，不显示箭头和标题', (tester) async {
      final tapped = <int>[];
      await tester.pumpWidget(wrap(Scaffold(
        body: MSXOptionBottomSheet(
          labels: const ['全部', '收入', '支出'],
          selectedIndex: 1,
          onSelected: tapped.add,
        ),
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(MSXOptionBottomSheet.checkedKey), findsOneWidget);
      expect(find.byKey(MSXOptionBottomSheet.arrowKey), findsNothing);
      final checkedRow = find.ancestor(
          of: find.byKey(MSXOptionBottomSheet.checkedKey),
          matching: find.byType(Row));
      expect(find.descendant(of: checkedRow, matching: find.text('收入')),
          findsOneWidget);

      await tester.tap(find.text('支出'));
      expect(tapped, [2]);
    });
  });
}
