import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'dart:convert';

import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

///合约行情相关存储
class MSXFuturesQuotaPrefs {
  /// U 本位继续读取既有收藏；其它市场独立存储，禁止隐式迁移 U 收藏。
  static String optionalKey(MSXKlineMarketType marketType) =>
      marketType == MSXKlineMarketType.uType ? 'optionalSymbolListFutures'
          : 'optionalSymbolListFutures-${marketType.value}';


  ///获取自选交易对-合约数据
  static List<MSXOptionalFuturesSymbol> getSymbolOptional({MSXKlineMarketType marketType = MSXKlineMarketType.uType})  {
    
    var sp = MSXMMKVUtil.getString(optionalKey(marketType));
    if (sp == null) {
      return [];
    }
    return toProxyDataLists(sp);
  }

  ///设置用户未登录时，收藏的交易对列表-合约 type:0 -> 存储 ; 1 -> 移除
  static void setSymbolOptional(String symbol,
      {MSXKlineMarketType marketType = MSXKlineMarketType.uType, required int type, String? contractType,String? cnName,String? enName})  {

    var list =  getSymbolOptional(marketType: marketType);
    var bean =
        MSXOptionalFuturesSymbol(symbol: symbol, contractType: contractType,cnName: cnName,enName: enName);
    if (type == 0) {
      if (!list.any((element) => element.symbol == symbol)) {
        list.insert(0, bean);
      }
    } else {
      list.removeWhere((e) => e.symbol == symbol);
    }
    List<Map<String, String?>> jsonList =
        list.map((person) => person.toJson()).toList();
    MSXMMKVUtil.setString(optionalKey(marketType), json.encode(jsonList));
  }

  //将字符串转化为list
  static List<MSXOptionalFuturesSymbol> toProxyDataLists(String jsonString) {
    List<dynamic> jsonList = json.decode(jsonString);
    List<MSXOptionalFuturesSymbol> list = jsonList
        .map((json) => MSXOptionalFuturesSymbol(
            symbol: json['symbol'],
            contractType: json['contractType'],
            cnName: json['cnName'],
            enName: json['enName']))
        .toList();
    return list;
  }

  ///更新本地自选列表-合约
  static void updateFuturesOptionalLists(
      List<MSXOptionalFuturesSymbol>? symbolList, {MSXKlineMarketType marketType = MSXKlineMarketType.uType})  {

     MSXMMKVUtil.setString(optionalKey(marketType), json.encode(symbolList));
  }

  ///置顶单条数据
  static void setSingleDataTop(
      String symbol, String? contractType, {MSXKlineMarketType marketType = MSXKlineMarketType.uType})  {
    var originList =  getSymbolOptional(marketType: marketType);

    var bean = MSXOptionalFuturesSymbol(
      symbol: symbol,
      contractType: contractType,
    );
    originList.removeWhere((e) => e.symbol == bean.symbol);
    originList.insert(0, bean);
    MSXMMKVUtil.setString(optionalKey(marketType), json.encode(originList));
  }

}
