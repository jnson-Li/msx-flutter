import 'dart:convert';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';

///sp的存储
class MSXConfigPrefs {
  ///存储市场配置的sp
  static void setMarketConfig({required Map marketConfig}) {
    String ss = '';
    try {
      ss = jsonEncode(marketConfig);
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString('spotMarketConfig', ss);
  }

  ///获取存储市场配置的sp
  static Future<List<MSXSpotMarketConfig>?> getMarketConfig() async {
    String? jsonData = MSXMMKVUtil.getString('spotMarketConfig');

    if (jsonData == null || jsonData.isEmpty) {
      return null;
    }
    try {
      final version = MSXSpotMarketConfigVersion.fromJson(jsonDecode(jsonData));
      return version.symbols;
    } catch (e) {
      logger.e("$e");
      return null;
    }
  }

  ///存储币种配置的sp
  static void setCurrencyConfig({required Map currencyConfig}) {
    String ss = '';
    try {
      ss = jsonEncode(currencyConfig);
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString('currencyConfig', ss);
  }

  ///获取存储币种配置的sp
  static List<MSXCurrencyConfig>? getCurrencyConfig() {
    String? jsonData = MSXMMKVUtil.getString('currencyConfig');

    MSXCurrencyConfigVersion? version = jsonData != null
        ? MSXCurrencyConfigVersion.fromJson(jsonDecode(jsonData))
        : null;
    return version?.currencies;
  }

  ///存储市场配置的sp
  static void setLeverMarketConfig({required dynamic marketConfig}) {
    String ss = '';
    try {
      ss = jsonEncode(marketConfig);
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString('leverMarketConfig', ss);
  }

  ///获取存储市场配置的sp
  static List<MSXLeverMarketConfig>? getLeverMarketConfig() {
    String? jsonData = MSXMMKVUtil.getString('leverMarketConfig');

    List<MSXLeverMarketConfig>? leverList;
    if (jsonData != null) {
      var js = jsonDecode(jsonData);
      if (js is List) {
        leverList = js.map((e) => MSXLeverMarketConfig.fromJson(e)).toList();
      }
    }
    return leverList;
  }

  ///存储合约市场配置的sp
  static void setFuturesMarketConfig(
      {required List<MSXFuturesSymbolModel> marketList,
      required bool isUFutures,
      bool Function(String, String)? write}) {
    final snapshot = jsonEncode(marketList.map((item) => item.toMap()).toList());
    final key = isUFutures ? 'uFuturesMarketConfig' : 'bFuturesMarketConfig';
    if (!(write ?? MSXMMKVUtil.setString)(key, snapshot)) {
      throw StateError('Failed to persist futures market configuration');
    }
  }

  ///获取存储合约市场配置的sp
  static List<MSXFuturesSymbolModel>? getFuturesMarketConfig(
      {required bool isUFutures}) {
    final jsonData = MSXMMKVUtil.getString(
            isUFutures ? 'uFuturesMarketConfig' : 'bFuturesMarketConfig') ??
        '';
    MSXFuturesMarketConfigVersion? version = jsonData.isNotEmpty
        ? MSXFuturesMarketConfigVersion.fromJson(jsonDecode(jsonData))
        : null;
    return version?.symbols;
  }

  ///存储市场配置的sp
  static void setEtfMarketConfig({required dynamic marketConfig}) {
    String ss = '';
    try {
      ss = jsonEncode(marketConfig);
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString('etfMarketConfig', ss);
  }

  ///获取存储市场配置的sp
  static List<MSXETFMarketConfig>? getEtfMarketConfig() {
    String? jsonData = MSXMMKVUtil.getString('etfMarketConfig');

    List<MSXETFMarketConfig>? list;
    if (jsonData != null) {
      var js = jsonDecode(jsonData);
      if (js is List) {
        list = js.map((e) => MSXETFMarketConfig.fromJson(e)).toList();
      }
    }
    return list;
  }

  ///存储OTC市场配置的sp
  static void setP2pMarketConfig({required dynamic marketConfig}) {
    String ss = '';
    try {
      ss = jsonEncode(marketConfig);
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString('p2pMarketConfig', ss);
  }

  ///获取存储OTC市场配置的sp
  static List<MSXP2pMarketConfigModel>? getP2pMarketConfig() {
    String? jsonData = MSXMMKVUtil.getString('p2pMarketConfig');

    List<MSXP2pMarketConfigModel>? leverList;
    if (jsonData != null) {
      var js = jsonDecode(jsonData);
      if (js is List) {
        leverList = js.map((e) => MSXP2pMarketConfigModel.fromJson(e)).toList();
      }
    }
    return leverList;
  }

  ///存储折算价格的sp
  static void setCurrencyConvert({required Map currencyConvert}) {
    String ss = '';
    try {
      ss = jsonEncode(currencyConvert);
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString('currencyConvert', ss);
  }

  ///获取折算价格的sp
  static Map? getCurrencyConvert() {
    String? jsonData = MSXMMKVUtil.getString('currencyConvert');

    if (jsonData != null) {
      return jsonDecode(jsonData);
    }
    return null;
  }

  ///存储股票市场配置的sp
  static void setStocksMarketConfig({required Map marketConfig}) {
    String ss = '';
    try {
      ss = jsonEncode(marketConfig);
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString('stocksMarketConfig', ss);
  }

  ///获取存储市场配置的sp
  static List<MSXSpotMarketConfig>? getStocksMarketConfig() {
    String? jsonData = MSXMMKVUtil.getString('stocksMarketConfig');

    MSXSpotMarketConfigVersion? version = jsonData != null
        ? MSXSpotMarketConfigVersion.fromJson(jsonDecode(jsonData))
        : null;
    return version?.symbols;
  }
}
