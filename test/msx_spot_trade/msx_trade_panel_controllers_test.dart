import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_shared/msx_trade_panel/msx_trade_panel_input_controllers.dart';
import 'package:msx/msx_shared/msx_trade_panel/msx_trade_panel_market_controllers.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

void main() {
  test('订单输入的通知同步携带数据，返回后清除本次值', () {
    final orderType = MSXOrderTypeChangeController();
    final side = MSXStateChangeController();
    final clear = MSXClearInputController();
    final depth = MSXDepthClickController();
    addTearDown(orderType.dispose);
    addTearDown(side.dispose);
    addTearDown(clear.dispose);
    addTearDown(depth.dispose);

    final events = <Object?>[];
    orderType.addListener(() => events.add(orderType.orderType));
    side.addListener(() => events.add(side.side));
    clear.addListener(() => events.add(clear.toClearInput));
    depth.addListener(() => events.add(
          [depth.mLastPrice, depth.mAmount, depth.mSymbol, depth.mIsUserClick],
        ));

    orderType.changeOrderType(MSXSpotDoOrderModel.market);
    side.changeSide('SELL');
    clear.clearInput();
    depth.setLastPrice('12.50', 'AAPL_USDT', true);
    depth.setAmountValue('2', 'AAPL_USDT');

    expect(events, [
      MSXSpotDoOrderModel.market,
      'SELL',
      true,
      ['12.50', null, 'AAPL_USDT', true],
      [null, '2', 'AAPL_USDT', false],
    ]);
    expect(orderType.orderType, isNull);
    expect(side.side, isNull);
    expect(clear.toClearInput, isNull);
    expect([depth.mLastPrice, depth.mAmount, depth.mSymbol, depth.mIsUserClick],
        [null, null, null, false]);
  });

  test('余额、行情和计时通知独立发送并清除本次值', () {
    final available = MSXAvailableChangeController();
    final tickers = MSXTickersChangeController();
    final timer = MSXStartTimerController();
    addTearDown(available.dispose);
    addTearDown(tickers.dispose);
    addTearDown(timer.dispose);
    final assets = {'USDT': MSXAvailable(quoteAvailable: '12.50')};
    final events = <Object?>[];
    available.addListener(() => events.add(available.asset));
    tickers.addListener(() => events.add(tickers.mNewPrice));
    timer.addListener(() => events.add(timer.startTimer));

    available.updateAsset(assets);
    tickers.updateNewPrice('18.62');
    timer.start();

    expect(events, [same(assets), '18.62', true]);
    expect(available.asset, isNull);
    expect(tickers.mNewPrice, isNull);
    expect(timer.startTimer, isNull);
  });
}
