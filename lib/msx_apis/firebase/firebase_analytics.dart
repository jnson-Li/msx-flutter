import 'dart:convert';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:msx/msx_apis/msx_2fa/msx_security_authentication_repository.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
export 'package:msx/msx_apis/firebase/firebase_event_enum.dart';

class FirebaseAnalyticsUtil {
  static FirebaseAnalytics _getInstance() {
    return FirebaseAnalytics.instance;
  }

  static logEvent(String eventName, {Map<String, Object>? parameters}) async {
    ///todo firebase上传暂时不做
    await _getInstance().logEvent(name: eventName, parameters: parameters);
  }
  
  // 設定並傳遞用戶的唯一ID，以追蹤用戶行為。
  static setUserId(int? uid) async {
    if (uid == null) return;
    await _getInstance().setUserId(id: uid.toString().md5String());
  }

  static String _getCurrency(String currency) {
    var sendCurrency = "";
    if (currency.toUpperCase() == "USDT") {
      sendCurrency = "USD";
    } else {
      sendCurrency = currency;
    }
    return sendCurrency;
  }

  /// 现货买卖行为
  /// 币种：currency 数量：num 金额：price 买卖行为：买、卖 委托单类型：市价、限价
  /// 币种：（BTC、ETH等） 数量：num 金额：price 买：buy   卖：sell 限价：limit 市价：market
  // static logBeginCheckout({
  //   required String currency,
  //   required String num,
  //   required String quoteQty,
  //   required String price,
  //   required String side,
  //   required String type,
  // }) async {
  //   await _getInstance().logEvent(
  //     name: FireBaseEnum.APP_Begin_Checkout,//'begin_checkout',
  //     parameters: {
  //       "currency": currency,
  //       "num": num,
  //       'quoteQty': quoteQty,
  //       "price": price,
  //       "side": side,
  //       "type": type,
  //     },
  //   );
  // }

    static double _caculator(String? num,String? price){
    if(num!=null&&price!=null&&num.isNotEmpty&&price.isNotEmpty){
      var doubleNum = double.parse(num);
      var priceNum = double.parse(price);
      return doubleNum*priceNum;
    }

    return 0.0;
  }

  // static logBeginCheckout({
  //   required String currency,
  //   required String num,
  //   required String price,
  //   required String items,
  // }) async {
  //
  //   var list = [];
  //   list.add(items);
  //   var map = {};
  //   map["item_id"] = items;
  //   list.add(map);
  //   await _getInstance().logEvent(
  //     name: FireBaseEnum.APP_Begin_Checkout,//'begin_checkout',
  //     parameters: {
  //       "currency": _getCurrency(currency),
  //       "value": _caculator(num,price),
  //       "items": toJsonStr(list),
  //     },
  //   );
  // }


  static logBeginCheckout({
    required String currency,
    required String amount,
    required String price,
    required String items,
  }) async {

    var list = [];
    list.add(items);
    await _getInstance().logBeginCheckout(
      currency: currency,
      value:_caculator(amount,price),
      items: sendItem(list)
    );
  }



  static String toJsonStr(List list){
    return jsonEncode(list);
  }



  /** 点击币对
   * 用户：UID 币对：currency 位置：position
    币对：（BTC、ETH等）
    位置：（
    首页-热门榜：home_hot
    首页-新币榜：home_newcoins
    首页-涨幅榜：home_increaserate
    首页-跌幅榜：home_decline
    行情-现货：market_spot
    行情-板块：market_zones
    现货-usd：spot_usd
    现货-btc：spot_btc
    交易-现货：trade_spot
    交易-现货-侧边栏：trade_spot_sidebar
    ）
  */
  // static logViewItem({
  //   required String currency,
  //   required String price,
  //   required String itemsName ,
  // }) async {
  //
  //   var map = {};
  //   var list = [];
  //   map["item_id"] = itemsName;
  //   list.add(map);
  //   await _getInstance().logEvent(
  //     name:FireBaseEnum.APP_VIEW_ITEM,//'view_item',
  //     parameters: {
  //       "currency": _getCurrency(currency),
  //       "value": price,
  //       "items": list,
  //     },
  //   );
  // }


  static logViewItem({
    required String currency,
    required String price,
    required String itemsName ,
}) async {

    var mPrice = 0.0;
    if(price!=null&&num.tryParse(price) != null){
      mPrice = double.parse(price);
    }

    var list = [];
    list.add(itemsName);

    await _getInstance().logViewItem(
      currency: _getCurrency(currency),
      value: mPrice,
      items: sendItem(list),
    );
  }


  /** 曝光某个列表
    用户：UID 列表名称：list 位置：position
    列表名称：（
    热门榜：hot
    新币榜：newcoins
    涨幅榜：increaserate
    跌幅榜：decline
    行情-现货：market_spot
    行情-板块：market_zones
    现货-usd：spot_usd
    现货-btc：spot_btc
    交易-现货：trade_spot
    ）
    位置：（
    首页-热门榜：home_hot
    首页-新币榜：home_newcoins
    首页-涨幅榜：home_increaserate
    首页-跌幅榜：home_decline
    行情-现货：market_spot
    行情-板块：market_zones
    现货-usd：spot_usd
    现货-btc：spot_btc
    交易-现货：trade_spot）
  */ 
//   static logViewItemList({
//     required String list,
//     required String position,
//     // required List<String> items,//曝光列表的前三个数据源
//   }) async {
//     await _getInstance().logEvent(
//       name: FireBaseEnum.APP_VIEW_ITEM_LIST,//以前是 'view_item', 应该是view_item_list
//       parameters: {
//         "list": list,
//         "position": position,
//         // "items":items,
//       },
//     );
//   }
// }


  static List<AnalyticsEventItem> sendItem(List list){
    var fbList = <AnalyticsEventItem>[];
    for (var value in list) {
      var bean = AnalyticsEventItem(itemId: value.toString()??"",currency: "USD");
      fbList.add(bean);
    }
    return fbList;
  }



  // static logViewItemList({
  //   required String currency,
  //   required String list,
  //   required List items,//曝光列表的前三个数据源
  // }) async {
  //   await _getInstance().logEvent(
  //     name: FireBaseEnum.APP_VIEW_ITEM_LIST,//以前是 'view_item', 应该是view_item_list
  //     parameters: {
  //       "currency":"USD",//这里写死usd
  //       "item_list_name": list,
  //       "items":   sendList(items),
  //     },
  //   );
  // }


  static List<AnalyticsEventItem> sendItemList(List list,String listName){
    var fbList = <AnalyticsEventItem>[];
    for (var value in list) {
      var bean = AnalyticsEventItem(itemId: value.toString()??"", itemListName:listName);
      fbList.add(bean);
    }
    return fbList;
  }

  static logViewItemList({
    required String currency,
    required String listName,
    required List items,//曝光列表的前三个数据源
  }) async {
    await _getInstance().logViewItemList(
      items:sendItemList(items,listName)
    );
  }

  // Future<void> logViewItemList({
//     List<AnalyticsEventItem>? items,
//     String? itemListId,
//     String? itemListName,
//   }) {
//     return _delegate.logEvent(
//       name: 'view_item_list',
//       parameters: filterOutNulls(<String, Object?>{
//         _ITEMS: _marshalItems(items),
//         _ITEM_LIST_ID: itemListId,
//         _ITEM_LIST_NAME: itemListName,
//       }),
//     );
//   }

}


class FireBaseEnum {
  /// JU 增加事件
  // 登录成功
  static String APP_Login_Success = 'login';
  // 注册成功
  static String APP_Register_Success = 'sign_up';
  // 打开入金页面
  static String APP_Begin_Deposit = 'begin_deposit';
  // 入金成功 (后端加)
  // static String APP_Deposit_Success_Server = 'deposit';
  // 现货买卖行为
  static String APP_Begin_Checkout = 'begin_checkout';
  // 买卖成功 (后端加)
  // static String APP_Purchase_Success = 'purchase';

  static String APP_VIEW_ITEM = "view_item";

  static String APP_VIEW_ITEM_LIST = "view_item_list";


  //-----首页
  //首页登录
  // static String APP_Personal_Login_click = 'APP_Personal_Login_click';
  //
  // //首页注册
  // static String APP_Personal_Signup_click = 'APP_Personal_Signup_click';
  //
  // //首页展示
  // static String APP_Home_view = 'APP_Home_view';
  //
  // //首页全屏广告的点击
  // static String APP_Home_Popup_click = 'APP_Home_Popup_click';
  //
  // //身份认证
  // static String APP_Personal_KYC_click = 'APP_Personal_KYC_click';
  //
  // //banner
  // static String APP_Home_Banner_click_Value = 'APP_Home_Banner_click_Value';
  //
  // //站内信
  // static String APP_Home_Mail_click = 'APP_Home_Mail_click';
  //
  // //首页充值
  // static String APP_Home_Deposit_click = 'APP_Home_Deposit_click';
  //
  // //p2p
  // static String APP_Home_Buy_P2P_click = 'APP_Home_Buy_P2P_click';
  // static String APP_Home_Buy_Third_click = 'APP_Home_Buy_Third_click';
  // static String APP_Home_Buy_Order_click = 'APP_Home_Buy_Order_click';
  // static String APP_Login_view = 'APP_Login_view';
  //
  // //-------登录，注册
  // //登录按钮
  // static String APP_Login_Loginbutton_click = 'APP_Login_Loginbutton_click';
  //
  // //忘记密码
  // static String APP_Login_Forget_click = 'APP_Login_Forget_click';
  //
  // //注册
  // static String APP_Login_Register_click = 'APP_Login_Register_click';
  // static String APP_Login_Verify_view = 'APP_Login_Verify_view';
  // static String APP_Register_view = 'APP_Register_view';
  // static String APP_Register_Register_click = 'APP_Register_Register_click';
  // static String APP_Register_Verify_view = 'APP_Register_Verify_view';
  // static String APP_Register_done_click = 'APP_Register_done_click';
  //
  // //-----交易
  // static String APP_Trade_view = 'APP_Trade_view';
  //
  // //侧边栏
  // static String APP_Trade_Side_click = 'APP_Trade_Side_click';
  //
  // //k线入口
  // static String APP_Trade_Kline_click = 'APP_Trade_Kline_click';
  // static String APP_Trade_Buy_click = 'APP_Trade_Buy_click';
  // static String APP_Trade_Sell_click = 'APP_Trade_Sell_click';
  //
  // //全部订单
  // static String APP_Trade_History_click = 'APP_Trade_History_click';
  //
  // // 现货
  // static String APP_Trade_Spot_click = 'APP_Trade_Spot_click';
  //
  // // ETF
  // static String APP_Trade_ETF_click = 'APP_Trade_ETF_click';
  //
  // // 杠杆
  // static String APP_Trade_Margin_click = 'APP_Trade_Margin_click';
  //
  // // 法币
  // static String APP_Trade_Fiat_click = 'APP_Trade_Fiat_click';
  //
  // // 跟单
  // static String APP_Trade_Copy_click = 'APP_Trade_Copy_click';
  //
  // //------k线
  // //收藏
  // static String APP_Trade_Kline_Collect_click = 'APP_Trade_Kline_Collect_click';
  //
  // //分享
  // static String APP_Trade_Kline_Share_click = 'APP_Trade_Kline_Share_click';
  // static String APP_Trade_Kline_Buy_click = 'APP_Trade_Kline_Buy_click';
  // static String APP_Trade_Kline_Sell_click = 'APP_Trade_Kline_Sell_click';
  //
  // //预警
  // static String APP_Trade_Kline_Alark_click = 'APP_Trade_Kline_Alark_click';
  //
  // //合约
  // static String APP_Trade_Kline_Futures_click = 'APP_Trade_Kline_Futures_click';
  //
  // //杠杆
  // static String APP_Trade_Kline_Margin_click = 'APP_Trade_Kline_Margin_click';
  //
  // //------合约
  // static String APP_Futures_Side_click = 'APP_Futures_Side_click';
  //
  // //开通合约
  // static String APP_Futures_Open_click = 'APP_Futures_Open_click';
  //
  // //风险确认
  // static String APP_Futures_Confirm_click = 'APP_Futures_Confirm_click';
  //
  // //TODO 以下未完成
  // //合约页面
  // static String APP_Futures_view = 'APP_Futures_view'; //
  // static String APP_Futures_Buy_click = 'APP_Futures_Buy_click'; //
  // static String APP_Futures_Sell_click = 'APP_Futures_Sell_click'; //
  // // U本位
  // static String APP_Futures_USDT_click = 'APP_Futures_USDT_click'; //
  // //币本位
  // static String APP_Futures_COIN_click = 'APP_Futures_COIN_click'; //
  // // 网格
  // static String APP_Futures_Grid_click = 'APP_Futures_Grid_click'; //
  // // 模拟盘
  // static String APP_Futures_Demo_click = 'APP_Futures_Demo_click'; //
  // // 跟单
  // static String APP_Futures_Copy_click = 'APP_Futures_Copy_click'; //
  // //全部订单
  // static String APP_Futures_History_click = 'APP_Futures_History_click'; //
  // //k线页面收藏
  // static String APP_Futures_Kline_Collect_click =
  //     'APP_Futures_Kline_Collect_click'; //
  // //k线页面分享
  // static String APP_Futures_Kline_Share_click =
  //     'APP_Futures_Kline_Share_click'; //
  // //k线页面买入卖出
  // static String APP_Futures_Kline_Buy_click = 'APP_Futures_Kline_Buy_click'; //
  // static String APP_Futures_Kline_Sell_click =
  //     'APP_Futures_Kline_Sell_click'; //
  // //k线页面预警
  // static String APP_Futures_Kline_Alark_click =
  //     'APP_Futures_Kline_Alark_click'; //
  // //非当前币对持仓-币对名称（跳转）
  // static String APP_Futures_Position_Jump_click =
  //     'APP_Futures_Position_Jump_click'; //
  // //持仓展开后-止盈止损
  // static String APP_Futures_Position_Detail_tpsl_click =
  //     'APP_Futures_Position_Detail_tpsl_click'; //
  // //持仓展开后-调整杠杆
  // static String APP_Futures_Position_Detail_Adjust_click =
  //     'APP_Futures_Position_Detail_Adjust_click'; //
  // //持仓展开后-平仓
  // static String APP_Futures_Position_Detail_Close_click =
  //     'APP_Futures_Position_Detail_Close_click'; //
}
