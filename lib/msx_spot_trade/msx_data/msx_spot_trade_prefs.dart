import 'package:dartx/dartx.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:mmkv/mmkv.dart';


import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_depth_type_dialog.dart';

///现货，杠杆的相关变量sp的存储
class MSXSpotTradePrefs {
  static String spotTradeSymbolKey({required MSXBizType? bizType,
      bool isEtf = false, MSXSpotProduct product = MSXSpotProduct.spot}) {
    if (product == MSXSpotProduct.rwa) return 'rwa-spot-symbol';
    if (isEtf) return 'etf-symbol';
    return bizType == MSXBizType.spot ? 'spot-symbol' : 'margin-symbol';
  }

  ///设置用户上次点击选择的市场名称-现货:SPOT,杠杆:LEVER
  static void setSpotTradeSymbol(String symbol,
      {required MSXBizType? bizType, bool isEtf = false,
      MSXSpotProduct product = MSXSpotProduct.spot}) async {
     
    await MSXMMKVUtil.setStringAsync(
        spotTradeSymbolKey(bizType: bizType, isEtf: isEtf, product: product),
        symbol);
  }

  ///获取用户上次存储的市场名称-现货:SPOT,杠杆:LEVER
  static Future<String?> getSpotTradeSymbol(
      {required MSXBizType? bizType, bool isEtf = false,
      MSXSpotProduct product = MSXSpotProduct.spot}) async {
    
    var symbol = await MSXMMKVUtil.getStringAsync(
        spotTradeSymbolKey(bizType: bizType, isEtf: isEtf, product: product));
    if (symbol.isNullOrEmpty) {
      if (product == MSXSpotProduct.rwa) return null;
      return isEtf ? 'btc3l_usdt' : 'btc_usdt';
    }
    return symbol;
  }

  ///设置auscm市场的弹窗展示时间
  static void setAuscmShowTime(String time) async {
     
    await MSXMMKVUtil.setStringAsync('auscmShowTime', time);
  }

  ///获取auscm市场的弹窗展示时间
  static Future<String?> getAuscmShowTime() async {
    
    var sp = await MSXMMKVUtil.getStringAsync('auscmShowTime');
    return sp;
  }

  ///设置auscm市场今日不再展示
  static void setAuscmTodayNotShow(bool notShow) async {
     
    await MSXMMKVUtil.setBoolAsync('auscmNotShow', notShow);

  }

  ///获取auscm市场今日不再展示
  static Future<bool?> getAuscmTodayNotShow() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('auscmNotShow');
    return sp;
  }

  ///设置xfr市场的弹窗展示时间
  static void setXfrShowTime(String time) async {
     
    await MSXMMKVUtil.setStringAsync('xfrShowTime', time);
  }

  ///获取xfr市场的弹窗展示时间
  static Future<String?> getXfrShowTime() async {
    
    var sp = await MSXMMKVUtil.getStringAsync('xfrShowTime');
    return sp;
  }

  ///设置xfr市场今日不再展示
  static void setXfrTodayNotShow(bool notShow) async {
     
    await MSXMMKVUtil.setBoolAsync('xfrNotShow', notShow);
  }

  ///获取xfr市场今日不再展示
  static Future<bool?> getXfrTodayNotShow() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('xfrNotShow');
    return sp;
  }

  ///设置【限价单】下单是否跳出确认弹窗
  static void setLimitOrderPopup(bool limitOrder) async {
     
    await MSXMMKVUtil.setBoolAsync('limitOrderPopup', limitOrder);
  }

  ///获取【限价单】下单是否跳出确认弹窗
  static Future<bool> getLimitOrderPopup() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('limitOrderPopup');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///设置【市价单】下单是否跳出确认弹窗
  static void setMarketOrderPopup(bool limitOrder) async {
     
    await MSXMMKVUtil.setBoolAsync('marketOrderPopup', limitOrder);
  }

  ///获取【市价单】下单是否跳出确认弹窗
  static Future<bool> getMarketOrderPopup() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('marketOrderPopup');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///设置【止盈止损单】下单是否跳出确认弹窗
  static void setProfitOrderPopup(bool limitOrder) async {
     
    await MSXMMKVUtil.setBoolAsync('profitOrderPopup', limitOrder);
  }

  ///获取【止盈止损单】下单是否跳出确认弹窗
  static Future<bool> getProfitOrderPopup() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('profitOrderPopup');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///设置【跟踪委托单】下单是否跳出确认弹窗
  static void setTrackOrderPopup(bool limitOrder) async {
     
    await MSXMMKVUtil.setBoolAsync('trackOrderPopup', limitOrder);
  }

  ///获取【跟踪委托单】下单是否跳出确认弹窗
  static Future<bool> getTrackOrderPopup() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('trackOrderPopup');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///设置下单布局 left,right
  static void setSpotOrderLayout(String spotOrderLayout) async {
     
    await MSXMMKVUtil.setStringAsync('spotOrderLayout', spotOrderLayout);
  }

  ///获取下单布局
  static Future<String> getSpotOrderLayout() async {
     
    var sp = await MSXMMKVUtil.getStringAsync('spotOrderLayout');
    if (sp == null) {
      return 'left';
    }
    return sp;
  }

  ///设置点击k线填充价格
  static void setClickInputPrice(bool clickInputPrice) async {
     
    await MSXMMKVUtil.setBool('clickInputPrice', clickInputPrice);
  }

  ///获取点击k线填充价格
  static Future<bool> getClickInputPrice() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('clickInputPrice');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///点击深度带入数量
  static void setDepthBringAmount(bool value) async {
     
    await MSXMMKVUtil.setBool('depthBringAmount', value);
  }

  ///获取点击深度带入数量
  static Future<bool> getDepthBringAmount() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('depthBringAmount');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///连续下单
  static void setContinuouslyPlacingOrders(bool value) async {
     
    await MSXMMKVUtil.setBoolAsync('continuouslyPlacingOrders', value);
  }

  ///获取连续下单
  static Future<bool> getContinuouslyPlacingOrders() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('continuouslyPlacingOrders');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  static void setTradeSelectOrders(
      {required MSXBizType bizType, required bool select}) async {
     
    await MSXMMKVUtil.setBoolAsync(
        bizType == MSXBizType.spot
            ? 'spotTradeOrdersSelect'
            : 'leverTradeOrdersSelect',
        select);
  }

  ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  static Future<bool> getTradeSelectOrders({required MSXBizType bizType}) async {
     
    var sp = await MSXMMKVUtil.getBoolAsync(bizType == MSXBizType.spot
        ? 'spotTradeOrdersSelect'
        : 'leverTradeOrdersSelect');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  static void setTradeSelectAssets({required bool select}) async {
     
    await MSXMMKVUtil.setBoolAsync('spotTradeAssetsSelect', select);
  }

  ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  static Future<bool> getTradeSelectAssets() async {
     
    var sp = await MSXMMKVUtil.getBoolAsync('spotTradeAssetsSelect');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  ///现货/杠杆 当前委托，是否勾选隐藏其他非0资产
  static void setTradeHistorySelectCancelBtn({required bool select}) async {
     
    await MSXMMKVUtil.setBool('tradeHistorySelectCancelBtn', select);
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

  ///现货/杠杆 委托价格高于/低于5%，1小时内不再提示
  ///@param mostTrade:高于还是低于，time:时间
  static void setMostTime(
      {required MSXBizType bizType,
      required MSXMostTrade mostTrade,
      required int time}) async {
     
    await MSXMMKVUtil.setIntAsync('${bizType.value}-${mostTrade.value}', time);
  }

  static Future<int?> getMostTime(
      {required MSXBizType bizType, required MSXMostTrade mostTrade}) async {
     
    var sp = await MSXMMKVUtil.getIntAsync('${bizType.value}-${mostTrade.value}');
    return sp;
  }

  /// 隐藏现货理财提示的截止时间（时间戳）
  static Future<void> setTradeFinancialTipsHideUntil(int timestamp) async {
    final mmkv = MMKV.defaultMMKV();
    mmkv.encodeInt('tradeFinancialTipsHideUntil', timestamp);
  }

  static Future<int?> getTradeFinancialTipsHideUntil() async {
    final mmkv = MMKV.defaultMMKV();
    return mmkv.decodeInt('tradeFinancialTipsHideUntil');
  }

  ///设置盘口类型
  static void setSpotDepthType({required MSXDepthType depthType}) async {
     
    var index = 0;
    switch (depthType) {
      case MSXDepthType.countBase:
        index = 0;
        break;
      case MSXDepthType.accumulateBase:
        index = 1;
        break;
      case MSXDepthType.countQuote:
        index = 2;
        break;
      case MSXDepthType.accumulateQuote:
        index = 3;
        break;
      default:
        index = 0;
    }
    await MSXMMKVUtil.setIntAsync('spotDepthType', index);
  }

  ///获取盘口类型
  static Future<MSXDepthType> getSpotDepthType() async {
     
    var sp = await MSXMMKVUtil.getIntAsync('spotDepthType');
    if (sp == null) {
      return MSXDepthType.countBase;
    }
    switch (sp) {
      case 0:
        return MSXDepthType.countBase;
      case 1:
        return MSXDepthType.accumulateBase;
      case 2:
        return MSXDepthType.countQuote;
      case 3:
        return MSXDepthType.accumulateQuote;
      default:
        return MSXDepthType.countBase;
    }
  }
}

enum MSXMostTrade {
  most('most'),
  less('less');

  final String value;

  const MSXMostTrade(this.value);
}
