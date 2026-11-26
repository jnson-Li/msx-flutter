import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_rule_sheet.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Future<void> mount(
    WidgetTester tester, {
    VoidCallback? onClose,
  }) async {
    final coupon = MSXCouponCenterCouponModel();
    final task = MSXCouponCenterCouponTaskModel();

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showCouponRuleSheet(
                  context,
                  coupon: coupon,
                  task: task,
                  confirmTitle: '确认',
                  onConfirm: () {},
                  onClose: onClose,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('showCouponRuleSheet 标题右侧带有关闭按钮且点击能关闭弹窗', (tester) async {
    bool closed = false;
    await mount(tester, onClose: () => closed = true);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // 弹窗带有内容
    expect(find.byType(MSX_CouponRuleContent), findsOneWidget);

    // 标题组件开启了关闭按钮 (isShowCloseBtn 为 true)
    final headerFinder = find.byType(MSXCommonDialogHeaderWidget);
    expect(headerFinder, findsOneWidget);
    final header = tester.widget<MSXCommonDialogHeaderWidget>(headerFinder);
    expect(header.isShowCloseBtn, isTrue);

    // 点击右上角关闭按钮
    final closeBtnFinder = find.descendant(
      of: headerFinder,
      matching: find.byType(InkWell),
    );
    expect(closeBtnFinder, findsOneWidget);
    await tester.tap(closeBtnFinder);
    await tester.pumpAndSettle();

    // 弹窗关闭且回调触发
    expect(find.byType(MSX_CouponRuleContent), findsNothing);
    expect(closed, isTrue);
  });

  testWidgets('showCouponRuleSheet 未传 onClose 时点击关闭按钮同样正常关闭弹窗', (tester) async {
    await mount(tester);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(MSX_CouponRuleContent), findsOneWidget);

    final headerFinder = find.byType(MSXCommonDialogHeaderWidget);
    final closeBtnFinder = find.descendant(
      of: headerFinder,
      matching: find.byType(InkWell),
    );
    await tester.tap(closeBtnFinder);
    await tester.pumpAndSettle();

    expect(find.byType(MSX_CouponRuleContent), findsNothing);
  });

  testWidgets('showCouponRuleSheet 标题左边距与正文行左边距保持统一对齐', (tester) async {
    await mount(tester);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final contentFinder = find.byType(MSX_CouponRuleContent);
    expect(contentFinder, findsOneWidget);

    final l10n = Lt.of(tester.element(contentFinder));
    // 标题与正文第一个规则行的左边缘在同一水平线上 (左对齐)
    final titleFinder = find.text(l10n.coupon_center_coupon_rule);
    expect(titleFinder, findsOneWidget);
    final rowFinder = find.byType(MSX_CouponRuleRow).first;
    expect(rowFinder, findsOneWidget);

    final titleRect = tester.getRect(titleFinder);
    final rowRect = tester.getRect(rowFinder);
    expect(titleRect.left, equals(rowRect.left));
  });
}
