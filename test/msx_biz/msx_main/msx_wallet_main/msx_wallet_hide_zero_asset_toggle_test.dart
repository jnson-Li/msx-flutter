import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_hide_zero_asset_toggle.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  /// 挂载开关，返回点击勾选框区域的次数统计。
  Future<List<int>> mount(WidgetTester tester,
      {bool hideZeroAsset = false}) async {
    final toggles = <int>[0];
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => MSXWalletHideZeroAssetToggle(
              hideZeroAsset: hideZeroAsset,
              tips: Lt.of(context).wallet_spot_hide_zero_asset_tips,
              onToggle: () => toggles[0]++,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return toggles;
  }

  Lt strings(WidgetTester tester) =>
      Lt.of(tester.element(find.byType(MSXWalletHideZeroAssetToggle)));

  testWidgets('文案带虚线下划线', (tester) async {
    await mount(tester);
    final painters = tester
        .widgetList<CustomPaint>(find.descendant(
            of: find.byType(MSXWalletHideZeroAssetToggle),
            matching: find.byType(CustomPaint)))
        .where((paint) => paint.painter is MSXDashedUnderlinePainter);
    expect(painters, hasLength(1));
  });

  testWidgets('点击文案弹出现货说明，不切换隐藏', (tester) async {
    final toggles = await mount(tester);
    final l10n = strings(tester);

    await tester.tap(find.text(l10n.wallet_hide_zero_asset));
    await tester.pumpAndSettle();

    final sheet = find.byType(MSXCommonTipsBottomSheetDialog);
    expect(sheet, findsOneWidget);
    expect(
        find.descendant(
            of: sheet, matching: find.text(l10n.wallet_hide_zero_asset)),
        findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('勾选后，余额为0的资产不再显示')),
        findsOneWidget);
    expect(toggles[0], 0);
  });

  testWidgets('点击勾选框切换隐藏，不弹说明', (tester) async {
    final toggles = await mount(tester);

    await tester.tap(find.byType(SvgPicture));
    await tester.pumpAndSettle();

    expect(toggles[0], 1);
    expect(find.byType(MSXCommonTipsBottomSheetDialog), findsNothing);
  });
}
