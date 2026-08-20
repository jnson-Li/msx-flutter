import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


/// onChain 的相关变量sp的存储
class MSXOnchainTradePrefs {
  ///设置用户上次点击选择的市场名称-现货:SPOT,杠杆:LEVER
  static void setOnchainTradeSymbol(Map symbol, ) async {
     
    await MSXMMKVUtil.setStringAsync('onChain-symbol', jsonEncode(symbol));
  }

  /// 获取用户上次onChain存储的市场名称
  static Future<Map<dynamic, dynamic>?> getOnchainTradeSymbol({MSXBizType? bizType}) async {
    
    var symbol = await MSXMMKVUtil.getStringAsync('onChain-symbol');
    if (symbol?.isNotEmpty ?? false) {
      return jsonDecode(symbol!);
    }
    return null;
  }

  ///设置【限价单】下单是否跳出确认弹窗
  static void setLimitOrderPopup(bool limitOrder) async {
     
    await MSXMMKVUtil.setBoolAsync('onChainLimitOrderPopup', limitOrder);
  }

  ///获取【限价单】下单是否跳出确认弹窗
  static Future<bool> getLimitOrderPopup() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('onChainLimitOrderPopup');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///设置【市价单】下单是否跳出确认弹窗
  static void setMarketOrderPopup(bool marketOrder) async {
     
    await MSXMMKVUtil.setBoolAsync('onChainMarketOrderPopup', marketOrder);
  }

  ///获取【市价单】下单是否跳出确认弹窗
  static Future<bool> getMarketOrderPopup() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('onChainMarketOrderPopup');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///设置下单布局 left,right
  static void setOnChainOrderLayout(String spotOrderLayout) async {
     
    await MSXMMKVUtil.setStringAsync('onChainTradeLayout', spotOrderLayout);
  }

  ///获取下单布局
  static Future<String> getOnChainOrderLayout() async {
     
    var sp = await MSXMMKVUtil.getStringAsync('onChainTradeLayout');
    if (sp == null) {
      return 'left';
    }
    return sp;
  }

  // ///设置点击k线填充价格
  // static void setClickInputPrice(bool clickInputPrice) async {
  //    
  //   await MSXMMKVUtil.setBool('clickInputPrice', clickInputPrice);
  // }

  // ///获取点击k线填充价格
  // static Future<bool> getClickInputPrice() async {
  //    
  //   var sp = MSXMMKVUtil.getBool('clickInputPrice');
  //   if (sp == null) {
  //     return true;
  //   }
  //   return sp;
  // }

  // ///点击深度带入数量
  // static void setDepthBringAmount(bool value) async {
  //    
  //   await MSXMMKVUtil.setBool('depthBringAmount', value);
  // }

  // ///获取点击深度带入数量
  // static Future<bool> getDepthBringAmount() async {
  //    
  //   var sp = MSXMMKVUtil.getBool('depthBringAmount');
  //   if (sp == null) {
  //     return true;
  //   }
  //   return sp;
  // }

  // ///连续下单
  // static void setContinuouslyPlacingOrders(bool value) async {
  //    
  //   await MSXMMKVUtil.setBool('continuouslyPlacingOrders', value);
  // }

  // ///获取连续下单
  // static Future<bool> getContinuouslyPlacingOrders() async {
  //    
  //   var sp = MSXMMKVUtil.getBool('continuouslyPlacingOrders');
  //   if (sp == null) {
  //     return false;
  //   }
  //   return sp;
  // }

  ///链上交易 当前委托，是否勾选隐藏当前币对
  static void setTradeSelectOrders({required bool select}) async {
     
    await MSXMMKVUtil.setBoolAsync('OnChainTradeOrdersSelect', select);
  }

  ///链上交易 当前委托，是否勾选隐藏当前币对
  static Future<bool> getTradeSelectOrders() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('OnChainTradeOrdersSelect');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  // ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  // static void setTradeSelectAssets({required bool select}) async {
  //    
  //   await MSXMMKVUtil.setBool('spotTradeAssetsSelect', select);
  // }

  // ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  // static Future<bool> getTradeSelectAssets() async {
  //    
  //   var sp = MSXMMKVUtil.getBool('spotTradeAssetsSelect');
  //   if (sp == null) {
  //     return false;
  //   }
  //   return sp;
  // }

  ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  static void setTradeHistorySelectCancelBtn({required bool select}) async {
     
    await MSXMMKVUtil.setBoolAsync('tradeHistorySelectCancelBtn', select);
  }

  ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  static Future<bool> getTradeHistorySelectCancelBtn() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('tradeHistorySelectCancelBtn');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///是否显示缩进数值展示
  static Future<void> setShowIndent({required bool show}) async {
     
    await MSXMMKVUtil.setBoolAsync('showIndent', show);
  }

  ///是否显示缩进数值展示
  static Future<bool> getShowIndent() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('showIndent');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  // ///现货/杠杆 委托价格高于/低于5%，1小时内不再提示
  // ///@param mostTrade:高于还是低于，time:时间
  // static void setMostTime(
  //     {required MSXBizType bizType,
  //     required MSXMostTrade mostTrade,
  //     required int time}) async {
  //    
  //   await MSXMMKVUtil.setInt('${bizType.value}-${mostTrade.value}', time);
  // }

  // static Future<int?> getMostTime(
  //     {required MSXBizType bizType, required MSXMostTrade mostTrade}) async {
  //    
  //   var sp = MSXMMKVUtil.getInt('${bizType.value}-${mostTrade.value}');
  //   return sp;
  // }
}
