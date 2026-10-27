import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_position_model.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_tab_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());
  test('顶部持仓数量只统计有效持仓', () {
    final positions = [
      MSXFuturesPositionModel.fromMap({'positionSize': '2'}),
      MSXFuturesPositionModel.fromMap({'positionSize': '0'}),
      MSXFuturesPositionModel.fromMap({'positionSize': '-1'}),
    ];

    expect(countActiveFuturesPositions(positions), 1);
  });

  test('底部列表清空后顶部持仓数量为零', () {
    expect(countActiveFuturesPositions(const []), 0);
  });

  // 挂载真实 TabBar，验证 RWA 标题数量与两页内容一致，普通合约仍保留卡券。
  // 使用默认未登录 Provider 状态，不访问账号接口或初始化外部服务。
  for (final market in [MSXKlineMarketType.rwaFutures, MSXKlineMarketType.uType]) {
    testWidgets('trade header coupon visibility for ${market.name}', (tester) async {
      final count = market == MSXKlineMarketType.rwaFutures ? 2 : 3;
      final controller = TabController(length: count, vsync: tester);
      addTearDown(controller.dispose);
      await tester.pumpWidget(ProviderScope(
        child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(body: MSXJCFuturesTradeTabWidget(
              coinType: market, tabController: controller,
            )),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.widget<TabBar>(find.byType(TabBar)).tabs, hasLength(count));
      expect(find.text('我的卡券'), count == 2 ? findsNothing : findsOneWidget);
      await tester.tap(find.byType(Tab).at(1));
      await tester.pumpAndSettle();
      expect(controller.index, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
