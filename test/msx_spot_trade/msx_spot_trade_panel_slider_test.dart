import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'spot_trade_panel_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(SpotTradePanelFixture.initializePlatform);

  Future<void> slide(WidgetTester tester, int percent) async {
    final slider = tester
        .widget<MSXJCDiamondNodeSlisder>(find.byType(MSXJCDiamondNodeSlisder));
    // 使用实际挂载滑块的回调，保留 isSliding、焦点和金额联动的原始时序。
    slider.valueChanged(percent);
    slider.onTapEnd?.call(percent);
    await tester.pump();
  }

  for (final type in MSXSpotDoOrderModel.values) {
    for (final sell in [0, 1]) {
      for (final quoteInput in [false, true]) {
        if (quoteInput &&
            (type == MSXSpotDoOrderModel.limit ||
                type == MSXSpotDoOrderModel.profitLoss)) {
          continue;
        }
        testWidgets('${type.name} side=$sell quote=$quoteInput 滑块各档不超过余额',
            (tester) async {
          final panel = SpotTradePanelFixture();
          await panel.mount(tester, type: type, sell: sell);
          final market = type == MSXSpotDoOrderModel.market ||
              type == MSXSpotDoOrderModel.tracking;
          if (market) {
            await panel.selectAmountUnit(tester, quoteInput ? 1 : 0);
          } else {
            await panel.enter(tester, panel.state.controllerPrice, '100');
          }
          for (final p in [0, 25, 50, 75, 100]) {
            await slide(tester, p);
            final expected = quoteInput
                ? {0: '', 25: '250', 50: '500', 75: '750', 100: '1000'}[p]
                : {0: '', 25: '2.5', 50: '5', 75: '7.5', 100: '10'}[p];
            expect(panel.state.controllerAmount.text, expected, reason: '$p%');
          }
          expect(panel.repository.orders, isEmpty);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('100% 数量按非十进制步进向下对齐，不多买', (tester) async {
    final panel = SpotTradePanelFixture();
    panel.quantityStep = 0.003;
    panel.balances['usdt'] = MSXAvailable(quoteAvailable: '1');
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await slide(tester, 100);
    expect(panel.state.controllerAmount.text, '0.009');
    expect(panel.state.controllerVol.text, '0.9');
    expect(panel.state.canOnclick(), isTrue);
  });

  testWidgets('市价买入按数量时行情缺失不除零，也不保留旧数量', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester, type: MSXSpotDoOrderModel.market);
    await panel.selectAmountUnit(tester, 0);
    await panel.enter(tester, panel.state.controllerAmount, '1');
    panel.ticker = MSXTickerModel(symbol: 'btc_usdt');
    await panel.rebuild(tester);
    await slide(tester, 100);
    expect(panel.state.controllerAmount.text, isEmpty);
    expect(panel.repository.orders, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('卖出余额不足一个数量步进时滑块不产生可卖数量或成交额', (tester) async {
    final panel = SpotTradePanelFixture();
    panel.quantityStep = 0.003;
    panel.balances['btc'] = MSXAvailable(baseAvailable: '0.002');
    await panel.mount(tester, sell: 1, type: MSXSpotDoOrderModel.market);
    await slide(tester, 100);
    expect(panel.state.controllerAmount.text, '0');
    await panel.selectAmountUnit(tester, 0);
    await slide(tester, 100);
    expect(panel.state.controllerAmount.text, '0');
  });
  testWidgets('实际滑块手势选到 100% 后再归零，数量与成交额同步清空', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    final finder = find.byType(MSXJCDiamondNodeSlisder);
    await tester.ensureVisible(finder);
    final rect = tester.getRect(finder);
    final slider = tester.widget<MSXJCDiamondNodeSlisder>(finder);
    expect(slider.width, rect.width);
    await tester.tapAt(rect.centerRight - const Offset(1, 0));
    await tester.pumpAndSettle();
    expect(panel.state.controllerAmount.text, '10');
    expect(panel.state.controllerVol.text, '1000');
    await tester.tapAt(rect.centerLeft + const Offset(1, 0));
    await tester.pumpAndSettle();
    expect(panel.state.controllerAmount.text, isEmpty);
    expect(panel.state.controllerVol.text, isEmpty);
  });
  testWidgets('未配置数量精度时，滑块沿用实际输入框的步进精度', (tester) async {
    final panel = SpotTradePanelFixture();
    panel.config.quantityPrecision = 0;
    panel.balances['usdt'] = MSXAvailable(quoteAvailable: '1');
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await slide(tester, 100);
    expect(panel.state.controllerAmount.text, '0.01');
    expect(panel.state.controllerVol.text, '1');
    expect(panel.state.canOnclick(), isTrue);
  });
}
