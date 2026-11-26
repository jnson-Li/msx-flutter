import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_rule_sheet.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Future<void> mount(
    WidgetTester tester, {
    required MSXCouponCenterCouponModel coupon,
    required MSXCouponCenterCouponTaskModel task,
  }) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSX_CouponRuleContent(coupon: coupon, task: task),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  MSXCouponCenterCouponModel buildCoupon() => MSXCouponCenterCouponModel(
        couponType: MSXCouponCenterType.futureExperience,
        userCouponStatus: MSXCouponCenterCouponStatus.active,
        lever: 5,
        symbol: 'BTC_USDT',
        currentValue: Decimal.parse('2500'),
        thresholdValue: Decimal.parse('5000'),
      );

  MSXCouponCenterCouponTaskModel buildTask({
    required MSXCouponCenterTaskItemType type,
    String conditions = '7,5000',
    bool isFinished = false,
  }) =>
      MSXCouponCenterCouponTaskModel(
        taskItemTypeConditions: [
          MSXCouponCenterTaskConditionModel(
            taskItemType: type,
            taskItemTypeConditions: conditions,
            isFinished: isFinished,
          ),
        ],
      );

  testWidgets('券种限制区在激活方式区上方，任务描述文案居左', (tester) async {
    await mount(
      tester,
      coupon: buildCoupon(),
      task: buildTask(
        type: MSXCouponCenterTaskItemType.futuresNDayTradeVolume,
      ),
    );

    final l10n = Lt.of(tester.element(find.byType(MSX_CouponRuleContent)));
    final symbolTop =
        tester.getRect(find.text(l10n.coupon_center_symbol_limit)).top;
    final activeModeTop =
        tester.getRect(find.text(l10n.coupon_center_active_mode)).top;
    expect(symbolTop, lessThan(activeModeTop));

    final richTextFinder = find.descendant(
      of: find.byType(MSX_RuleTaskItemDescription),
      matching: find.byType(RichText),
    );
    expect(richTextFinder, findsOneWidget);
    expect(tester.widget<RichText>(richTextFinder).textAlign, TextAlign.start);

    // 完成标识使用项目 toast 的 SVG 图标
    expect(
      find.descendant(
        of: find.byType(MSX_RuleTaskItemDescription),
        matching: find.byType(SvgPicture),
      ),
      findsOneWidget,
    );
  });

  testWidgets('进度区显示进度条与右侧数值，不再显示进度标签行', (tester) async {
    await mount(
      tester,
      coupon: buildCoupon(),
      task: buildTask(
        type: MSXCouponCenterTaskItemType.futuresNDayTradeVolume,
      ),
    );

    final l10n = Lt.of(tester.element(find.byType(MSX_CouponRuleContent)));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('2,500/5,000'), findsOneWidget);
    expect(find.text(l10n.coupon_center_progress), findsNothing);
  });

  testWidgets('纯 KYC 券不显示进度条', (tester) async {
    await mount(
      tester,
      coupon: buildCoupon(),
      task: buildTask(
        type: MSXCouponCenterTaskItemType.kycPrimaryCertification,
        conditions: '1',
        isFinished: true,
      ),
    );

    expect(find.byType(MSX_RuleTaskItemDescription), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
