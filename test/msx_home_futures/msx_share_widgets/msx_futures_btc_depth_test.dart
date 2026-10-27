import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  // 原始数量是张，保留原始精度再按面值换算；格式化后的 amount 不参与换算。
  for (final chinese in [true, false]) {
    test('BTC depth preserves raw amounts in Chinese=$chinese', () async {
      final message = MSXJCDepthComputeMessage(
        marketType: MSXKlineMarketType.uType,
        currentPrice: '29198.80',
        futuresMarketConfig: MSXFuturesSymbolModel.fromMap({'contractSize': '1'}),
        bids: [
          for (final raw in ['0.01712', '0.00000001', '12.34', '0', 'invalid'])
            MSXDepthItemModel(amount: '0', amountDecimal: raw),
        ],
        asks: [MSXDepthItemModel(amount: '0', amountDecimal: '0.01712')],
        futuresUnitType: MSXUnitType.cont,
        isChineseLang: chinese,
        isChineseSimple: chinese,
        mGroupingSeparator: ',',
        mDecimalSeparator: '.',
      );
      final result = await MSXJCFuturesWSHelper()
          .recalculateDepthAmount(message, displayBaseCoinAmount: true);
      final bids = result[0] as List<MSXDepthItemModel>;
      final asks = result[1] as List<MSXDepthItemModel>;
      expect(bids.map((item) => item.showAmount),
          ['0.01712', '0.00000001', '12.34', '0', '--']);
      expect(asks.single.showAmount, '0.01712');

      // 显示开关不改变原有订单回填数据或其他调用方的单位换算。
      final legacy =
          await MSXJCFuturesWSHelper().recalculateDepthAmount(message);
      final legacyBids = legacy[0] as List<MSXDepthItemModel>;
      expect(legacyBids.first.showAmount, '0.01712');
      expect(bids.map((item) => item.amountDecimal),
          legacyBids.map((item) => item.amountDecimal));
    });
  }

  test('BTC depth supports localized fallback without a ticker', () async {
    final result = await MSXJCFuturesWSHelper().recalculateDepthAmount(
      MSXJCDepthComputeMessage(
        marketType: MSXKlineMarketType.uType,
        bids: [MSXDepthItemModel(amount: '0,01712')],
        asks: [
          MSXDepthItemModel(amountDecimal: 'NaN'),
          MSXDepthItemModel(amountDecimal: '-1'),
          MSXDepthItemModel(),
        ],
        futuresMarketConfig: MSXFuturesSymbolModel.fromMap({'contractSize': '0.001'}),
        futuresUnitType: MSXUnitType.amount,
        isChineseLang: false,
        isChineseSimple: false,
        mGroupingSeparator: '.',
        mDecimalSeparator: ',',
      ),
      displayBaseCoinAmount: true,
    );
    expect((result[0] as List<MSXDepthItemModel>).single.showAmount, '0,00001712');
    expect(
        (result[1] as List<MSXDepthItemModel>).map((item) => item.showAmount),
        ['--', '--', '--']);
  });
}
