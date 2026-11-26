import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_service/msx_kyc_benefits_policy.dart';
import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';

void main() {
  setUp(() async => Lokalise.initMock());
  tearDown(() => couponRedeemKycCheckOverride = null);

  Future<Lt> mount(WidgetTester tester,
      {bool isDeduct = false,
      Decimal? balanceLowerLimit,
      String? currencyName}) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showRedemptionInstructionsDialog(
                context: context,
                couponDistributeRecordId: '1',
                balanceLowerLimit: balanceLowerLimit,
                currencyName: currencyName,
                onRefresh: () {},
                isDeduct: isDeduct,
              ),
              child: const Text('redeem'),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return Lt.of(tester.element(find.text('redeem')));
  }

  testWidgets('已认证时展示体验金兑换确认底部弹窗', (tester) async {
    couponRedeemKycCheckOverride = (_) async => true;
    final l10n = await mount(tester);
    await tester.tap(find.text('redeem'));
    await tester.pumpAndSettle();
    expect(find.byType(MSX_CustomBottomSheetWidget), findsOneWidget);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
    expect(find.text(l10n.redeem_now), findsOneWidget);
  });

  testWidgets('体验金兑换确认弹窗按接口资金展示兑换条件', (tester) async {
    couponRedeemKycCheckOverride = (_) async => true;
    final l10n = await mount(
      tester,
      balanceLowerLimit: Decimal.parse('66'),
      currencyName: 'usdt',
    );
    await tester.tap(find.text('redeem'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.redeem_trial_fund_invalid_warning), findsOneWidget);
    expect(find.text('体验金失效可能造成爆仓，或活跃开仓委托失效。'), findsOneWidget);
    expect(
      find.text(
        '兑换条件：合约账户自有资金≥ 66 USDT，兑换成功后可在“资产”查看体验金金额',
      ),
      findsOneWidget,
    );
  });

  testWidgets('抵扣金与体验金一样需要先通过实名检查', (tester) async {
    var checks = 0;
    couponRedeemKycCheckOverride = (_) async {
      checks++;
      return false;
    };
    final l10n = await mount(tester, isDeduct: true);
    await tester.tap(find.text('redeem'));
    await tester.pumpAndSettle();
    expect(checks, 1);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
  });

  testWidgets('未认证、检查失败或被拦截时不展示兑换说明', (tester) async {
    couponRedeemKycCheckOverride = (_) async => false;
    final l10n = await mount(tester);
    await tester.tap(find.text('redeem'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
    expect(find.text(l10n.redeem_now), findsNothing);
  });

  testWidgets('检查未完成前不展示，完成放行后才展示', (tester) async {
    final gate = Completer<bool>();
    couponRedeemKycCheckOverride = (_) => gate.future;
    final l10n = await mount(tester);
    await tester.tap(find.text('redeem'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
    gate.complete(true);
    await tester.pumpAndSettle();
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
  });

  testWidgets('检查期间页面销毁后不再弹出兑换说明', (tester) async {
    final gate = Completer<bool>();
    couponRedeemKycCheckOverride = (_) => gate.future;
    final l10n = await mount(tester);
    final context = tester.element(find.text('redeem'));
    await tester.tap(find.text('redeem'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    expect(context.mounted, isFalse);
    gate.complete(true);
    await tester.pumpAndSettle();
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
  });

  test('卡券兑换复用 authLevel >= 2 的认证判断', () async {
    Future<MSXKycDecision> decide(int? level) => MSXKycBenefitsPolicy(
        fetchProfile: () async => MSXUserInfoModel(authLevel: level)).check();
    expect(MSXKycBenefit.values, contains(MSXKycBenefit.couponRedeem));
    expect(await decide(0), MSXKycDecision.verificationRequired);
    expect(await decide(1), MSXKycDecision.verificationRequired);
    expect(await decide(2), MSXKycDecision.allow);
    expect(await decide(3), MSXKycDecision.allow);
    expect(await decide(null), MSXKycDecision.unavailable);
  });
}
