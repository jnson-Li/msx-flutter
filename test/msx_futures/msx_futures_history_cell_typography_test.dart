import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_config_gate.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_deleverage_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_tpsl_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_track_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_position_history_cell.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

import 'msx_futures_history_layout_test_helper.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  void expectSymbolStyle16W500(WidgetTester tester, String symbolLabel) {
    final autoSizeFinder = find.byWidgetPredicate(
      (widget) => widget is AutoSizeText && widget.data == symbolLabel,
    );
    if (autoSizeFinder.evaluate().isNotEmpty) {
      final widget = tester.widget<AutoSizeText>(autoSizeFinder.first);
      expect(widget.style?.fontSize, 16);
      expect(widget.style?.fontWeight, FontWeight.w500);
      return;
    }
    final text = tester.widget<Text>(find.text(symbolLabel).first);
    expect(text.style?.fontSize, 16);
    expect(text.style?.fontWeight, FontWeight.w500);
  }

  testWidgets('交易记录页各列表卡片币种名称统一为 16 medium', (tester) async {
    const market = MSXKlineMarketType.uType;
    final order = MSXFuturesOrderModel.fromMap({
      'symbol': futuresHistoryTestSymbol.symbol,
      'orderSide': 'BUY',
      'positionSide': 'LONG',
      'entrustType': 'LIMIT',
      'origQty': '1',
      'executedQty': '0',
      'price': '50000',
      'avgPrice': '50000',
      'stopPrice': '49000',
      'triggerProfitPrice': '52000',
      'profitDelegateOrderType': 'MARKET',
      'triggerPriceType': 'LATEST_PRICE',
      'state': 'NEW',
      'createdTime': 1700000000000,
    });
    final repository = MSXFuturesMarketDataRepository(
      loader: (_) async => [futuresHistoryTestSymbol],
    );
    await repository.load(market);
    final positionHistory = MSXJCPositionHistoryModel.fromJson({
      'symbol': futuresHistoryTestSymbol.symbol,
      'positionSide': 'LONG',
      'positionType': 2,
      'closeOpenPrice': '50000',
      'closePrice': '51000',
      'closeProfit': '10',
      'closePositionSize': '1',
      'normalClosePositionSize': '1',
      'maxPositionSize': '1',
      'openTime': 1700000000000,
      'closeTime': 1700000600000,
    });

    final cells = <Widget>[
      MSXJCFuturesCurrentCell(
        coinType: market,
        orderModel: order,
        entrustTabType: MSXFuturesEntrustTabType.limit,
        reloadDataBlcok: null,
      ),
      MSXJCFuturesHistoryCell(
        coinType: market,
        orderModel: order,
        entrustTabType: MSXFuturesEntrustTabType.limit,
        onTap: null,
      ),
      MSXJCFuturesHistoryTpSlCell(
        coinType: market,
        orderModel: order,
        onTap: null,
      ),
      MSXJCFuturesHistoryTrackCell(
        coinType: market,
        orderModel: order,
        onTap: null,
      ),
      MSXJCFuturesHistoryDeleverageCell(
        coinType: market,
        orderModel: order,
      ),
      MSXJCFuturesPositionHistoryCell(
        coinType: market,
        model: positionHistory,
        marketDataRepository: repository,
      ),
      const MSXFuturesOrderConfigUnavailable(symbol: 'btc_usdt'),
    ];

    for (final cell in cells) {
      await mountFuturesHistoryWidget(
        tester,
        Scaffold(body: SingleChildScrollView(child: cell)),
        physicalSize: const Size(700, 1000),
      );
      expect(tester.takeException(), isNull);
      expectSymbolStyle16W500(tester, 'BTCUSDT');
    }
  });
}
