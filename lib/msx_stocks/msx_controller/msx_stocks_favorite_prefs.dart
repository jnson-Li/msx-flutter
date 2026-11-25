import 'dart:convert';



import 'package:msx/msx_untils/msx_mmkv_util.dart';

///股票 行情相关存储
class MSXStocksFavoritePrefs {

  static const String cacheKey = 'stocksOptionalSymbolList';

  ///获取自选交易对-现货数据
  static List<String> getSymbolOptional()  {
    
    var sp = MSXMMKVUtil.getString(cacheKey);
    if (sp == null) {
      return [];
    }
    return toProxyDataLists(sp);
  }

  ///设置用户未登录时，收藏的交易对列表-现货 type:0 -> 存储 ; 1 -> 移除
  static void setSymbolOptional(String symbol, bool addFavorite)  {

    var list =  getSymbolOptional();
    if (addFavorite) {
      if (!list.any((element) => element == symbol)) {
        list.insert(0, symbol);
      }
    } else {
      list.remove(symbol);
    }
    MSXMMKVUtil.setString(cacheKey, json.encode(list));
  }

  ///置顶单条数据
  static Future setSingleDataTop(String symbol) async {
    var originList =  getSymbolOptional();

    originList.remove(symbol);
    originList.insert(0, symbol);
    MSXMMKVUtil.setString(
      cacheKey, json.encode(originList),
    );
  }

  //将字符串转化为list
  static List<String> toProxyDataLists(String jsonString) {
    List<dynamic> jsonList = json.decode(jsonString);
    List<String> list = jsonList.map((json) => json.toString()).toList();
    return list;
  }

  ///更新本地自选列表-股票
  static void updateStockOptionalLists(List<String>? symbolList) {

     MSXMMKVUtil.setString(cacheKey, json.encode(symbolList));
  }
}
