import 'package:dartx/dartx.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


///股票相关变量sp的存储
class MSXStockTradePrefs {
  ///设置用户上次点击选择的市场名称-现货:SPOT,杠杆:LEVER
  static void setStockTradeSymbol(String symbol)  {

    MSXMMKVUtil.setString('stock-symbol', symbol);
  }

  ///获取用户上次存储的市场名称-现货:SPOT,杠杆:LEVER
  static String getStockTradeSymbol()  {

    var symbol = MSXMMKVUtil.getString('stock-symbol');
    if (symbol.isNullOrEmpty) {
      symbol = '00700_hkdj';
    }
    return symbol ?? '00700_hkdj';
  }

  /// 当前委托，是否勾选隐藏其他symbol
  static void setTradeSelectOrders(
      {required MSXBizType bizType, required bool select})  {

    MSXMMKVUtil.setBool(
        'stockTradeOrdersSelect',
        select,
    );
  }

  /// 当前委托，是否勾选隐藏其他symbol
  static bool getTradeSelectOrders({required MSXBizType bizType})  {

    var sp = MSXMMKVUtil.getBool('stockTradeOrdersSelect');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  ///是否勾选隐藏其他非0资产
  static void setTradeSelectAssets({required bool select})  {

    MSXMMKVUtil.setBool('stockTradeAssetsSelect', select);
  }

  ///是否勾选隐藏其他非0资产
  static bool getTradeSelectAssets()  {

    var sp = MSXMMKVUtil.getBool('stockTradeAssetsSelect');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  ///设置【限价单】下单是否跳出确认弹窗
  static void setLimitOrderPopup(bool limitOrder)  {

    MSXMMKVUtil.setBool('stockLimitOrderPopup', limitOrder);
  }

  ///获取【限价单】下单是否跳出确认弹窗
  static bool getLimitOrderPopup()  {

    var sp = MSXMMKVUtil.getBool('stockLimitOrderPopup');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///设置【市价单】下单是否跳出确认弹窗
  static void setMarketOrderPopup(bool limitOrder)  {

    MSXMMKVUtil.setBool('stockMarketOrderPopup', limitOrder);
  }

  ///获取【市价单】下单是否跳出确认弹窗
  static bool getMarketOrderPopup()  {

    var sp = MSXMMKVUtil.getBool('stockMarketOrderPopup');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///设置点击k线填充价格
  static void setClickInputPrice(bool clickInputPrice)  {

    MSXMMKVUtil.setBool('stockClickInputPrice', clickInputPrice);
  }

  ///获取点击k线填充价格
  static bool getClickInputPrice()  {

    var sp = MSXMMKVUtil.getBool('stockClickInputPrice');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///点击深度带入数量
  static void setDepthBringAmount(bool value)  {

    MSXMMKVUtil.setBool('stockDepthBringAmount', value);
  }

  ///获取点击深度带入数量
  static bool getDepthBringAmount()  {

    var sp = MSXMMKVUtil.getBool('stockDepthBringAmount');
    if (sp == null) {
      return true;
    }
    return sp;
  }

  ///连续下单
  static void setContinuouslyPlacingOrders(bool value)  {

    MSXMMKVUtil.setBool('stockContinuouslyPlacingOrders', value);
  }

  ///获取连续下单
  static bool getContinuouslyPlacingOrders()  {

    var sp = MSXMMKVUtil.getBool('stockContinuouslyPlacingOrders');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  ///设置下单布局 left,right
  static void setStockOrderLayout(String stockOrderLayout)  {

    MSXMMKVUtil.setString('stockOrderLayout', stockOrderLayout);
  }

  ///获取下单布局
  static String getStockOrderLayout()  {

    var sp = MSXMMKVUtil.getString('stockOrderLayout');
    if (sp == null) {
      return 'left';
    }
    return sp;
  }
}
