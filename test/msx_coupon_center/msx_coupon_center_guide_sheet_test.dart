import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_guide_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Future<void> mount(WidgetTester tester) async {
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
                onPressed: () => showCouponCenterGuideSheet(context),
                child: const Text('open_guide'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('showCouponCenterGuideSheet 弹出底部说明弹窗并展示对应文案', (tester) async {
    await mount(tester);

    // 点击打开说明弹窗
    await tester.tap(find.text('open_guide'));
    await tester.pumpAndSettle();

    // 弹窗组件展示
    final guideFinder = find.byType(MSXCouponCenterGuidePage);
    expect(guideFinder, findsOneWidget);

    final l10n = Lt.of(tester.element(guideFinder));

    // 标题展示「卡券说明」
    expect(find.text(l10n.coupon_center_guide_title), findsOneWidget);
    expect(find.text('卡券说明'), findsOneWidget);

    // 子分类展示「体验金」
    expect(find.text(l10n.coupon_center_guide_tab_trial_fund), findsOneWidget);
    expect(find.text('体验金'), findsOneWidget);

    // 4 条规则文案全部展示
    expect(
      find.text(
        '1. 体验金可用于抵扣手续费、资金费用与亏损。同时，还可作为开仓保证金。',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        '2. 体验金在抵扣亏损时，有一定的条件限制，即平仓时的权益 < (期初权益 + 累计充值 + 体验金剩余额度)。优先抵扣用户在收到体验金后的交易盈利，盈利消耗为零后，再使用体验金抵扣。',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        '3. 任何资金转出行为均将导致体验金失效。体验金领取后，只有在资金转出导致失效或过期才会更新状态。',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        '4. 若资金转出导致体验金失效，将会引起减仓（爆仓）或开仓委托无法维持，请先处理后再进行操作。',
      ),
      findsOneWidget,
    );

    // 点击遮罩区域可关闭弹窗
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(guideFinder, findsNothing);
  });
}
