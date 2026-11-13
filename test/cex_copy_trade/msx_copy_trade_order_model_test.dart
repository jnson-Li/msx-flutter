import 'package:flutter_test/flutter_test.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_order_widget_model.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

const _order = <String, dynamic>{
  'id': '11',
  'orderId': '12',
  'trackNo': '42',
  'symbolName': 'btc_usdt',
  'leaderAvatar': '',
  'avatar': 'fallback-avatar',
  'leaderAccountId': '7',
  'positionSide': 'SHORT',
  'positionType': 'ISOLATED',
  'positionSize': '12',
  'availableCloseSize': '8',
  'openSize': '12',
  'openPrice': '24.5',
  'entryPrice': '25.5',
  'openLeverage': 20,
  'closePrice': '20.25',
  'closeSize': '8',
  'closeTime': 1700000000000,
  'forceCloseSize': '3',
  'forceClose': true,
  'realizedPnl': '12.345',
  'takeOverMargin': '4.25',
  'liqPrice': '30.5',
  'triggerPriceType': 'MARK_PRICE',
  'triggerProfitPrice': '20',
  'triggerStopPrice': '28',
};

void main() {
  test('futures order paging decodes IDs, raw contract quantities and triggers',
      () {
    final page = MSXCopyTradeOrderPaging.fromFuturesMap({
      'hasPrev': false,
      'hasNext': true,
      'items': [
        _order,
        {..._order, 'leaderAvatar': 'primary-avatar'}
      ],
    });
    final order = page.items!.first;
    expect(page.hasPrev, isFalse);
    expect(page.hasNext, isTrue);
    expect(page.items, hasLength(2));
    expect(order.id, 11);
    expect(order.orderId, 12);
    expect(order.leaderAccountId, 7);
    expect(order.trackNo, 42);
    expect(order.symbol, 'btc_usdt');
    expect(order.leaderAvatar, 'fallback-avatar');
    expect(page.items!.last.leaderAvatar, 'primary-avatar');
    expect(order.positionSide?.value, 'SHORT');
    expect(order.positionType, MSXPositionType.isolated);
    expect(order.positionSize, 12);
    expect(order.availableCloseSize, 8);
    expect(order.closeSize, 8);
    expect(order.triggerPriceType, MSXJCCoinSelectedPrice.MARK);
    expect(order.stopProfit, 20);
    expect(order.stopLoss, 28);
  });

  test('absent and empty pages remain distinguishable', () {
    expect(MSXCopyTradeOrderPaging.fromFuturesMap({}).items, isNull);
    expect(MSXCopyTradeOrderPaging.fromFuturesMap({'items': {}}).items, isNull);
    expect(
        MSXCopyTradeOrderPaging.fromFuturesMap({'items': []}).items, isEmpty);
  });

  test('realized PnL history separates normal and forced close quantities', () {
    final history = MSXCopyTradeOrderModel.fromFuturesMap(_order)
        .toHistoryModelForRealizedDialog();
    expect(history.closePositionSize, '8');
    expect(history.normalClosePositionSize, '5');
    expect(history.liqPositionSize, '3');
    expect(history.closeProfit, '12.34');
    expect(history.normalCloseProfit, '12.34');
    expect(history.closeOpenPrice, '24.5');
    expect(history.closePrice, '20.25');
    expect(history.liqPrice, '30.5');
    expect(history.liqFund, '4.25');
    expect(history.force, isTrue);
    expect(history.positionType, 2);
    expect(history.startLeverage, 20);
    expect(history.liqTime, 1700000000000);
  });

  test(
      'realized PnL history retains exact amounts across rounding and large lot sizes',
      () {
    final history = MSXCopyTradeOrderModel.fromFuturesMap({
      ..._order,
      'realizedPnl': '12.349999999999999999',
      'closeSize': '9007199254740993.000000000000000001',
      'forceCloseSize': '9007199254740993',
      'closePrice': '20.000000000000000001',
    }).toHistoryModelForRealizedDialog();
    expect(history.closeProfit, '12.34');
    expect(history.closePositionSize, '9007199254740993.000000000000000001');
    expect(history.normalClosePositionSize, '0.000000000000000001');
    expect(history.closePrice, '20.000000000000000001');
  });

  test('order display models carry position data and apply selective updates',
      () {
    final order = MSXCopyTradeOrderModel.fromFuturesMap(_order);
    final original = MSXCopyTradePositionWidgetModel.fromOrderModel(
      order,
      isSelf: true,
      orderType: MSXCopyTradePositionType.collect,
    );
    final updated =
        original.copyWith(positionSize: 0, unitType: MSXUnitType.cont);
    expect(original.positionSize, 12);
    expect(original.unitType, MSXUnitType.amount);
    expect(updated.positionSize, 0);
    expect(updated.unitType, MSXUnitType.cont);
    expect(updated.orderType, MSXCopyTradePositionType.collect);
    expect(updated.avatar, 'fallback-avatar');
    final leader = original.toLeaderModel();
    expect(leader.entryPrice, 25.5);
    expect(leader.positionSize, 12);
    expect(leader.vailableCloseSize, 8);
    expect(leader.positionType, 'ISOLATED');
    expect(leader.trackNo, '42');
    expect(leader.triggerPriceType, 'MARK_PRICE');
  });

  test('leader view falls back to open price and outstanding or opened size',
      () {
    final outstanding = MSXCopyTradePositionWidgetModel(
      entryPrice: 0,
      openPrice: 20,
      positionSize: 0,
      openOrderSize: 7,
      openSize: 9,
    ).toLeaderModel();
    expect(outstanding.entryPrice, 20);
    expect(outstanding.positionSize, 7);
    expect(
        MSXCopyTradePositionWidgetModel(openSize: 9)
            .toLeaderModel()
            .positionSize,
        9);
    final empty = MSXCopyTradePositionWidgetModel().toLeaderModel();
    expect(empty.entryPrice, 0);
    expect(empty.positionSize, 0);
  });
}
