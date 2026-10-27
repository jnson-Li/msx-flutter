import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_kline_perpetual_badge.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

void main() {
  test('RWA 合约详情页展示行情列表同款永续文案，RWA 现货不展示', () {
    expect(
      msxKlinePerpetualBadgeTitle(
        marketType: MSXKlineMarketType.rwaFutures,
        contractTypeName: '交割',
        rwaPerpetualName: '永续',
      ),
      '永续',
    );
    expect(
      msxKlinePerpetualBadgeTitle(
        marketType: MSXKlineMarketType.rwaFutures,
        contractTypeName: '',
        rwaPerpetualName: 'Perp',
      ),
      'Perp',
    );
    expect(
      msxKlinePerpetualBadgeTitle(
        marketType: MSXKlineMarketType.stock,
        contractTypeName: '永续',
        rwaPerpetualName: '永续',
      ),
      isNull,
    );
  });

  test('U 本位详情页继续使用合约类型文案，现货和币本位不展示标签', () {
    expect(
      msxKlinePerpetualBadgeTitle(
        marketType: MSXKlineMarketType.uType,
        contractTypeName: '永续',
        rwaPerpetualName: 'Perp',
      ),
      '永续',
    );
    expect(
      msxKlinePerpetualBadgeTitle(
        marketType: MSXKlineMarketType.uType,
        contractTypeName: '交割',
        rwaPerpetualName: '永续',
      ),
      '交割',
    );
    expect(
      msxKlinePerpetualBadgeTitle(
        marketType: MSXKlineMarketType.spot,
        contractTypeName: '永续',
        rwaPerpetualName: '永续',
      ),
      isNull,
    );
    expect(
      msxKlinePerpetualBadgeTitle(
        marketType: MSXKlineMarketType.cType,
        contractTypeName: '永续',
        rwaPerpetualName: '永续',
      ),
      isNull,
    );
  });

  /// 同时渲染行情列表标签和详情页顶部标签，便于直接比较最终样式。
  Widget host({
    required MSXAppThemeData theme,
  }) {
    return MSXAppTheme(
      theme: theme,
      child: const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              MSXPerpetualTagWidget(
                key: Key('quota-list'),
                leftTitle: 'BTCUSDT',
                rightTitle: '永续',
              ),
              MSXPerpetualBadge(
                key: Key('kline-header'),
                title: '永续',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Finder listBadge() => find.descendant(
        of: find.byKey(const Key('quota-list')),
        matching: find.byType(MSXPerpetualBadge),
      );

  Finder detailBadge() => find.byKey(const Key('kline-header'));

  BoxDecoration decorationOf(WidgetTester tester, Finder badge) {
    final container = tester.widget<Container>(
      find.descendant(of: badge, matching: find.byType(Container)),
    );
    return container.decoration! as BoxDecoration;
  }

  Text badgeText(WidgetTester tester, Finder badge) => tester.widget<Text>(
        find.descendant(of: badge, matching: find.byType(Text)),
      );

  testWidgets('合约详情页永续标签与行情列表永续标签的底色、文字色和圆角一致', (tester) async {
    for (final theme in [MSXAppThemeData.light(), MSXAppThemeData.dark()]) {
      await tester.pumpWidget(host(theme: theme));
      await tester.pump();

      final colors = theme.colors;
      final listDecoration = decorationOf(tester, listBadge());
      final detailDecoration = decorationOf(tester, detailBadge());

      // 详情页必须跟列表渲染结果一致，而不是各自写一套相近色值
      expect(detailDecoration.color, listDecoration.color);
      expect(detailDecoration.borderRadius, listDecoration.borderRadius);
      expect(detailDecoration.color, colors.bgGray);
      expect(detailDecoration.color, isNot(colors.bgSecond));
      expect(
        detailDecoration.borderRadius,
        const BorderRadius.all(Radius.circular(MSXUIConstants.radius4)),
      );

      final listText = badgeText(tester, listBadge());
      final detailText = badgeText(tester, detailBadge());
      expect(detailText.data, '永续');
      expect(detailText.style?.color, listText.style?.color);
      expect(detailText.style?.color, colors.textFirst);
      expect(detailText.style?.fontSize, 10);
      expect(detailText.style?.fontWeight, FontWeight.w400);
      expect(tester.getSize(detailBadge()).height, MSXUIConstants.px_16);
      expect(
        tester.getSize(detailBadge()).height,
        tester.getSize(listBadge()).height,
      );
    }
  });
}
