import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_popup_item.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  final theme = MSXAppThemeData.dark();

  Widget host(Widget child) {
    return MSXAppTheme(
      theme: theme,
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  MSXSpotQuotaListModel bean(
      {bool? isOptional = false, String? change = '+1.20%'}) {
    return MSXSpotQuotaListModel(
      symbol: 'btc_usdt',
      baseCurrency: 'btc',
      quoteCurrency: 'usdt',
      baseCurrencyDisplayName: 'BTC',
      close: '80409.8',
      cr: change,
      isOptional: isOptional,
    );
  }

  MSXSpotQuotaPopupItem row({
    required bool showFavorite,
    VoidCallback? onSelectOptional,
    MSXSpotQuotaListModel? item,
  }) {
    return MSXSpotQuotaPopupItem(
      bean: item ?? bean(),
      index: 0,
      controller: null,
      convertCoinUnit: null,
      showFavorite: showFavorite,
      onTap: () {},
      onSelectOptional: onSelectOptional ?? () {},
    );
  }

  testWidgets('现货搜索结果行与合约弹层一致：透明底、收藏星、56 行高和右侧价格列', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(row(
        showFavorite: true,
        onSelectOptional: () {
          taps += 1;
        })));
    await tester.pump();

    expect(tester.getSize(find.byType(MSXSpotQuotaPopupItem)).height, 56);
    expect(
      tester
          .widget<Material>(find.descendant(
            of: find.byType(MSXSpotQuotaPopupItem),
            matching: find.byType(Material),
          ))
          .color,
      Colors.transparent,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.padding == const EdgeInsets.symmetric(horizontal: 12),
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.width == 98),
      findsOneWidget,
    );
    expect(find.text('BTC'), findsOneWidget);
    expect(find.text('80409.8'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);

    await tester.tap(find.byType(SvgPicture));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('未要求收藏星时搜索行不展示星标，跌幅使用负向色', (tester) async {
    await tester.pumpWidget(host(row(
      showFavorite: false,
      item: bean(change: '-0.65%'),
    )));
    await tester.pump();

    expect(find.byType(SvgPicture), findsNothing);
    final change = tester.widget<Text>(find.text('-0.65%'));
    expect(change.style?.color, theme.colors.negative);
  });

  testWidgets('现货弹层涨跌幅缺失或为 0 时使用 textDisable', (tester) async {
    Future<void> expectColor(String? change, Color color) async {
      await tester.pumpWidget(host(row(
        showFavorite: true,
        item: bean(change: change),
      )));
      await tester.pump();
      final shown = msxPercentChangeDisplayText(change);
      expect(tester.widget<Text>(find.text(shown)).style?.color, color);
    }

    await expectColor(null, theme.colors.textDisable);
    await expectColor('--', theme.colors.textDisable);
    await expectColor('0%', theme.colors.textDisable);
    await expectColor('+0.00%', theme.colors.textDisable);
    await expectColor('+1.20%', theme.colors.positive);
  });
}
