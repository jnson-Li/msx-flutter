// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_user_balance_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';

class MSXSpotApiRepository {

  int get usdtCoinId => 11;

  /// 默认币种精度
  int get defaultCoinPrecision => 16;

  ///获取现货余额
  Future<List<MSXWalletUserBalanceModel?>?> getSpotBalance() async {
    return await MSXSpotUserBalanceRepositor().getSpotBalance();
  }

  ///获取现货余额通过币种名称
  Future<MSXWalletUserBalanceModel?> getSpotBalanceBy(
      {required String coinName}) async {
    final balances = await MSXSpotUserBalanceRepositor().getSpotBalance();
    if (balances.isNotEmpty) {
      return balances.firstWhere((element) => element.coinName == coinName);
    }

    return null;
  }

  /// 数字币种进行计价币种转换
  String? calculatePricingCurrency(String coinName, String coinAmount) {
    return MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: coinName, amount: coinAmount, fiat: MSXConvertRepository().currency);
  }

  ///获取币种配置通过币种ID
  Future<MSXCurrencyConfig?> getSpotCoinBy({required int coinId}) async {
    final coins = await MSXCurrencyConfigRepository()
        .getCurrencyConfigByIdSync(currencyId: coinId);
    return coins;
  }

  ///获取杠杆币种配置列表
  Future<List<MSXLeverMarketConfig>?> getMarginMarketConfigList(
      {bool noCache = false}) async {
    return (await MSXLeverMarketConfigRepository().getLeverMarketConfigFromApi())
        .filterNotNull()
        .toList();
  }

  /// 通过现货市场名称 获取 24h tickers 和市场配置
  /// @params tickers 为null的话会请求接口获取
  /// @param spotMarketConfigs 为null的话会请求配置信息
  Future<List<MSXMarketConfigAndTickers>> getSpotMarketTickers(
    List<String> marketNames, {
    required List<MSXSpotTicker24h>? tickers,
    required List<MSXSpotMarketConfig>? spotMarketConfigs,
  }) async {
    tickers ??= await MSXSpotRepository().ticker24h();
    spotMarketConfigs ??= MSXSpotMarketConfigRepository().getAllMarketConfig();

    spotMarketConfigs = spotMarketConfigs
        .filter((element) => element.isFullDisplay() && !element.isDelisted())
        .sortedByDescending((element) => element.displayWeight ?? 0);
    List<MSXMarketConfigAndTickers> results = [];
    for (var market in marketNames) {
      final mConfig = spotMarketConfigs
          .firstWhereOrNull((config) => config.symbol == market);
      final mTicker = tickers?.firstWhereOrNull((t) => t.symbol == market);
      results.add(MSXMarketConfigAndTickers(
          marketName: market, marketConfig: mConfig, ticker: mTicker));
    }
    return results;
  }
}

class MSXMarketConfigAndTickers {
  String marketName;
  MSXSpotTicker24h? ticker;
  MSXSpotMarketConfig? marketConfig;

  MSXMarketConfigAndTickers({
    required this.marketName,
    required this.ticker,
    required this.marketConfig,
  });
}
