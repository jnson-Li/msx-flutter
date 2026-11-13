import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_item_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  // 使用真实本地化和主题挂载卡片，覆盖首次创建时的标题解析时序。
  Widget host(MSXAppThemeData theme, {ValueChanged<MSXCouponModel>? onAction}) {
    return MSXAppTheme(
      theme: theme,
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 358,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final status in [
                    MSXCouponStatus.toActivate,
                    MSXCouponStatus.usable,
                    MSXCouponStatus.expired,
                  ])
                    MSXCouponItemWidget(
                      item: MSXCouponModel(
                        couponType: MSXCouponType.spotFee,
                        status: status,
                        rewardUnit: 'USDT',
                      ),
                      onPressAction: onAction,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final dark in [false, true]) {
    testWidgets('真实卡券标题首次加载与按钮状态正常，dark=$dark', (tester) async {
      final theme = dark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
      final actions = <MSXCouponStatus>[];
      await tester.pumpWidget(
        host(theme, onAction: (item) => actions.add(item.status)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final context = tester.element(find.byType(MSXCouponItemWidget).first);
      final l10n = Lt.of(context);
      final titles = find.text(l10n.coupon_center_type_spot_fee);
      expect(titles, findsNWidgets(3));
      for (final title in tester.widgetList<Text>(titles)) {
        expect(title.style?.color, theme.colors.textFirst);
      }

      // 三种状态保持原有交互边界：可激活、可使用、失效不可操作。
      await tester.tap(find.text(l10n.coupon_center_activate_btn));
      await tester.tap(find.text(l10n.coupon_center_to_use));
      await tester.tap(find.text(l10n.coupon_center_expired_btn));
      expect(actions, [MSXCouponStatus.toActivate, MSXCouponStatus.usable]);

      final backgrounds = tester
          .widgetList<SvgPicture>(find.byType(SvgPicture))
          .map((svg) => svg.bytesLoader)
          .whereType<SvgAssetLoader>()
          .where((loader) => loader.colorMapper != null);
      expect(backgrounds, hasLength(1));
      final mapper = backgrounds.single.colorMapper!;
      expect(
        mapper.substitute('coupon-background', 'path', 'fill', Colors.green),
        theme.colors.containerDisable,
      );
      expect(
        mapper.substitute('coupon-circle', 'circle', 'fill', Colors.green),
        theme.colors.container,
      );
    });
  }

  testWidgets('已挂载卡片切换主题后更新标题颜色', (tester) async {
    await tester.pumpWidget(host(MSXAppThemeData.light()));
    await tester.pumpAndSettle();
    final firstState = tester.state(find.byType(MSXCouponItemWidget).first);

    final dark = MSXAppThemeData.dark();
    await tester.pumpWidget(host(dark));
    await tester.pumpAndSettle();
    expect(
        tester.state(find.byType(MSXCouponItemWidget).first), same(firstState));
    final context = tester.element(find.byType(MSXCouponItemWidget).first);
    final title = tester.widget<Text>(
      find.text(Lt.of(context).coupon_center_type_spot_fee).first,
    );
    expect(title.style?.color, dark.colors.textFirst);
    expect(tester.takeException(), isNull);
  });
}
