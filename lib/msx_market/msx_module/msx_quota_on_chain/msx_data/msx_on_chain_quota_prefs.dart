import 'dart:convert';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_option_cache_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';


import 'package:msx/msx_untils/msx_mmkv_util.dart';

///onChain行情相关存储
class MSXOnChainQuotaPrefs {

  static const String cacheKey = 'onChainOptionalSymbolList';
  static const String cacheNewKey = 'onChainOptionalCacheNewKey';

  /// 设置用户未登录时，收藏的交易对列表-现货 type:0 -> 存储 ; 1 -> 移除
  static Future setOptionalSymbol(MSXOptionalSymbolCacheModel symbol, {required bool addFavorite}) async {

    var list = await getOptionalSymbol();
    if (addFavorite) {
      if (!list.any((element) => element.address == symbol.address)) {
        list.insert(0, symbol);
      }
    } else {
      list.removeWhere((e) => e.address == symbol.address);
    }
    MSXMMKVUtil.setString(cacheNewKey, json.encode(list));
  }

  ///获取自选交易对
  static List<MSXOptionalSymbolCacheModel> getOptionalSymbol()  {
    favLog("[FavOnChain] 非登录态下，开始获取自选数据");
    // 1.获取旧key值存储的数据
    
    bool hasOldData = MSXMMKVUtil.containsKey(cacheKey);
    List<MSXOnChainQuotaModel> oldData = [];
    if (hasOldData) {
      favLog("[FavOnChain] 非登录态下，有$cacheKey存储的旧自选数据，开始迁移旧数据");
      var sp = MSXMMKVUtil.getString(cacheKey);
      if (sp != null) {
        List<dynamic> jsonList = json.decode(sp);
        oldData = jsonList.map((e) => MSXOnChainQuotaModel.fromJson(e)).toList();
        // 2.将旧数据存储到新的key值
        List<MSXOptionalSymbolCacheModel> newData = [];
        oldData.forEach((MSXOnChainQuotaModel model) {
          newData.add(MSXOptionalSymbolCacheModel.fromQuotaModel(model));
        });
         updateOptionalList(newData);
        favLog("[FavOnChain] 非登录态下，旧数据迁移完毕，新的存储Key值为：$cacheNewKey");
        // 3.删除旧数据
         MSXMMKVUtil.remove(cacheKey);
        favLog("[FavOnChain] 非登录态下，删除$cacheKey存储的旧自选数据");
      }
    }
    // 3.返回新key值存储的数据
    favLog("[FavOnChain] 非登录态下，返回新Key值$cacheNewKey存储的自选数据");
    var sp = MSXMMKVUtil.getString(cacheNewKey);
    if (sp == null) {
      return [];
    }
    List<dynamic> jsonList = json.decode(sp);
    List<MSXOptionalSymbolCacheModel> list = jsonList.map((e) => MSXOptionalSymbolCacheModel.fromJson(e)).toList();
    return list;
  }

  ///置顶单条数据
  static void setSingleDataTopping(MSXOptionalSymbolCacheModel symbol)  {
    var originList =  getOptionalSymbol();

    originList.removeWhere((e) => e.address == symbol.address);
    originList.insert(0, symbol);
    MSXMMKVUtil.setString(cacheNewKey, json.encode(originList));
  }

  /// 更新本地自选数据
  static void updateOptionalList(List<MSXOptionalSymbolCacheModel>? symbolList) {

    MSXMMKVUtil.setString(cacheNewKey, json.encode(symbolList));
  }
}
