import 'dart:math';

import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';

class MSXJCFuturesWSHelper {
  /// 合约首页盘口，重新计算显示数量
  Future<List> recalculateDepthAmount(MSXJCDepthComputeMessage message) async {
    final currentPrice = message.currentPrice;
    final bids = message.bids;
    final asks = message.asks;
    List<MSXDepthItemModel> listBuy = [];
    List<MSXDepthItemModel> listSell = [];
    for (var i = 0; i < max(bids.length, asks.length); i++) {
      MSXDepthItemModel? buyModel;
      if (i < bids.length) {
        final data = bids[i];
        var amountDecimal = "";
        var showAmount = data.amount;
        switch (message.marketType) {
          case MSXKlineMarketType.spot:
          case MSXKlineMarketType.margin:
            break;
          default:
            final futuresConfig = message.futuresMarketConfig;
            final futuresType = message.marketType.futuresType;
            if (futuresConfig != null && futuresType != null) {
              final precisoin = MSXUnitHelper.contUnitPrecision(
                  message.futuresUnitType,
                  futuresType: futuresType,
                  config: message.futuresMarketConfig!);
              if (currentPrice != null) {
                final amount = MSXUnitHelper.contToUnit(message.futuresUnitType,
                    contNum: data.amount
                            ?.reverseFormat(
                                mGroupingSeparator: message.mGroupingSeparator,
                                mDecimalSeparator: message.mDecimalSeparator)
                            ?.toInt() ??
                        0,
                    price: double.tryParse(currentPrice) ?? 0,
                    futuresSize: futuresConfig.contractSize,
                    futuresType: futuresType);
                showAmount = amount.toAbbreviationString(
                    mGroupingSeparator: message.mGroupingSeparator,
                    mDecimalSeparator: message.mDecimalSeparator,
                    isChineseLanguage: message.isChineseLang,
                    isChineseLanguageSimple: message.isChineseSimple,
                    scale: precisoin,
                    mode: MSXRoundingMode.floor);
                amountDecimal = amount
                        .toDecimalString(
                          minDigits: precisoin,
                          mDecimalSeparator: message.mDecimalSeparator,
                          mGroupingSeparator: message.mGroupingSeparator,
                          scale: precisoin,
                        )
                        ?.removeGroupingSeparator() ??
                    "";
              }
            }
            break;
        }
        buyModel = MSXDepthItemModel(
          price: data.price,
          amount: data.amount,
          showAmount: showAmount,
          progress: data.progress,
          amountDecimal: amountDecimal,
        );
        listBuy.add(buyModel);
      }

      MSXDepthItemModel? sellModel;
      if (i < asks.length) {
        final data = asks[i];
        var amountDecimal = "";
        var showAmount = data.amount;
        switch (message.marketType) {
          case MSXKlineMarketType.spot:
          case MSXKlineMarketType.margin:
            break;
          default:
            final futuresConfig = message.futuresMarketConfig;
            final futuresType = message.marketType.futuresType;
            if (futuresConfig != null && futuresType != null) {
              final precisoin = MSXUnitHelper.contUnitPrecision(
                  message.futuresUnitType,
                  futuresType: futuresType,
                  config: message.futuresMarketConfig!);
              if (currentPrice != null) {
                final amount = MSXUnitHelper.contToUnit(message.futuresUnitType,
                    contNum: data.amount
                            ?.reverseFormat(
                                mGroupingSeparator: message.mGroupingSeparator,
                                mDecimalSeparator: message.mDecimalSeparator)
                            ?.toInt() ??
                        0,
                    price: double.tryParse(currentPrice) ?? 0.0,
                    futuresSize: futuresConfig.contractSize,
                    futuresType: futuresType);
                showAmount = amount.toAbbreviationString(
                    mGroupingSeparator: message.mGroupingSeparator,
                    mDecimalSeparator: message.mDecimalSeparator,
                    isChineseLanguage: message.isChineseLang,
                    isChineseLanguageSimple: message.isChineseSimple,
                    scale: precisoin,
                    mode: MSXRoundingMode.floor);
                amountDecimal = amount
                        .toDecimalString(
                          minDigits: precisoin,
                          mDecimalSeparator: message.mDecimalSeparator,
                          mGroupingSeparator: message.mGroupingSeparator,
                          scale: precisoin,
                        )
                        ?.removeGroupingSeparator() ??
                    "";
              }
            }
            break;
        }
        sellModel = MSXDepthItemModel(
          price: data.price,
          amount: data.amount,
          showAmount: showAmount,
          progress: data.progress,
          amountDecimal: amountDecimal,
        );
        listSell.add(sellModel);
      }
    }
    return [listBuy, listSell];
  }
}

class MSXJCDepthComputeMessage {
  MSXKlineMarketType marketType;
  String? currentPrice;
  List<MSXDepthItemModel> asks;
  List<MSXDepthItemModel> bids;
  MSXFuturesSymbolModel? futuresMarketConfig;
  MSXUnitType futuresUnitType;
  bool isChineseLang;
  bool isChineseSimple;
  String mGroupingSeparator;
  String mDecimalSeparator;

  MSXJCDepthComputeMessage({
    required this.marketType,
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
