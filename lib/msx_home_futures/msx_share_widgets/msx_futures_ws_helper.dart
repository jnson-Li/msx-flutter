import 'dart:math';

import 'package:msx/msx_futures/msx_math/msx_contract_quantity_display.dart';

import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_depth_progress.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';

List<double> calculateFuturesDepthProgresses(List<MSXDepthItemModel> items) {
  final maxAmount = maxDepthAmount(items);
  return items
      .map((item) => depthAmountProgress(item, maxAmount))
      .toList(growable: false);
}

class MSXJCFuturesWSHelper {
  static String orderBookQuantityUnit(MSXFuturesSymbolModel config) {
    final coin = config.baseCoin.trim().toUpperCase();
    return coin.isEmpty ? '--' : coin;
  }

  /// 交易页和 K 线盘口共用张数展示；保留原始数量，仅输出展示值及回填值。
  Future<List> recalculateDepthAmount(MSXJCDepthComputeMessage message,
      {bool displayBaseCoinAmount = false}) async {
    final unit = displayBaseCoinAmount ? MSXUnitType.amount : message.futuresUnitType;
    final config = message.futuresMarketConfig;
    final type = message.marketType.futuresType;
    final precision = config != null && type != null
        ? MSXUnitHelper.contUnitPrecision(unit, futuresType: type, config: config)
        : 0;
    List<MSXDepthItemModel> convertSide(List<MSXDepthItemModel> items, int? leverage) {
      final progresses = calculateFuturesDepthProgresses(items);
      return List.generate(items.length, (index) {
        final data = items[index];
        if (type == null) return data;
        final raw = data.amountDecimal ?? data.amount?.reverseFormat(
            mGroupingSeparator: message.mGroupingSeparator,
            mDecimalSeparator: message.mDecimalSeparator)?.toString();
        // 名义/成本价值按每档价格，档位价缺失才使用当前行情。
        // 不因缺少行情跳过币数量换算；无效输入始终显示未知，不伪装为零。
        final levelPrice = double.tryParse(data.price ?? '');
        final price = levelPrice != null && levelPrice > 0
            ? data.price : message.currentPrice;
        final value = MSXContractQuantityDisplay.convert(
          contracts: raw, contractSize: config?.contractSize.toString(),
          unit: unit, isUBased: message.marketType.isUBased,
          price: price, leverage: leverage,
        );
        return MSXDepthItemModel(
          price: data.price, amount: data.amount,
          showAmount: value?.toDouble().toAbbreviationString(
              mGroupingSeparator: message.mGroupingSeparator,
              mDecimalSeparator: message.mDecimalSeparator,
              isChineseLanguage: message.isChineseLang,
              isChineseLanguageSimple: message.isChineseSimple,
              scale: unit == MSXUnitType.cont || unit == MSXUnitType.amount
                  ? max(precision, value.scale) : precision, mode: MSXRoundingMode.floor) ?? '--',
          amountDecimal: value?.toString() ?? '',
          progress: progresses[index],
        );
      });
    }
    return [convertSide(message.bids, message.bidLeverage),
      convertSide(message.asks, message.askLeverage)];
  }

}

class MSXJCDepthComputeMessage {
  MSXKlineMarketType marketType;
  String? currentPrice;
  List<MSXDepthItemModel> asks;
  List<MSXDepthItemModel> bids;
  MSXFuturesSymbolModel? futuresMarketConfig;
  MSXUnitType futuresUnitType;
  // 买卖盘分别使用下单面板的多空杠杆，仅成本单位参与此换算。
  final int? bidLeverage;
  final int? askLeverage;
  bool isChineseLang;
  bool isChineseSimple;
  String mGroupingSeparator;
  String mDecimalSeparator;

  MSXJCDepthComputeMessage({
    required this.marketType,
    this.bidLeverage,
    this.askLeverage,
    this.currentPrice,
    required this.asks,
    required this.bids,
    this.futuresMarketConfig,
    required this.futuresUnitType,
    required this.isChineseLang,
    required this.isChineseSimple,
    required this.mGroupingSeparator,
    required this.mDecimalSeparator,
  });
}
