import 'package:msx/msx_events_track/msx_events_track_util.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// K线埋点工具类
class MSXKLineEventsTracker {

  static const String _pageEnter = 'page_enter';
  static const String _clkEvent = 'clk_event';


  /// 页面
  static const String _pageId = 'page_id';

  /// 币对
  static const String _coinType = 'coin_type';

  /// 入口来源
  static const String _enterFrom = 'enter_from';
  /// 从 Spotlight 跳转
  static const String enterFromOfSpotlight = 'explore_spotlight_coin';

  static const String _objId = 'obj_id';
  static const String _buttonName = 'button_name';


  /// 根据市场类型设置不同的 pageId
  static String _getPageId(MSXKlineMarketType? klineMarketType){

    String chartPageId;

    if (klineMarketType == MSXKlineMarketType.spot) {
      chartPageId = 'spot_chart_detail';
    } if (klineMarketType == MSXKlineMarketType.stock) {
      chartPageId = 'stock_chart_detail';
    } else if (klineMarketType?.isFutures == true) {
      chartPageId = 'futures_chart_detail';
    } else if (klineMarketType == MSXKlineMarketType.onChainType) {
      chartPageId = 'onchain_chart_detail';
    } else {
      chartPageId = 'chart_detail'; // 默认值
    }
    return chartPageId;
  }

  /// MSXKLineMainPage  页面曝光
  static void trackKLineMainPageEnter({
    required MSXKlineMarketType klineMarketType,
    required String symbol,
    required String? enterFrom,
  }) {
    MSXEventsTrackUtil.track(_pageEnter, properties: {
      _pageId: _getPageId(klineMarketType),
      _coinType: symbol,
      _enterFrom: enterFrom
    });
  }

  /// MSXKLineMainPage  页面点击
  static void trackKLineMainPageClick({
    required MSXKlineMarketType klineMarketType,
    required String symbol,
    required String? enterFrom,
    required bool isBtnBuy,
  }) {
    String objId = '';
    String btnNamePre = '';
    if (klineMarketType == MSXKlineMarketType.spot) {
      objId = 'spot_trade_button';
      btnNamePre = 'spot_${isBtnBuy ? 'buy' : 'sell'}';
    } else if (klineMarketType == MSXKlineMarketType.stock) {
      objId = 'stock_trade_button';
      btnNamePre = 'stock_${isBtnBuy ? 'buy' : 'sell'}';
    } else if (klineMarketType.isFutures == true) {
      objId = 'futures_trade_button';
      btnNamePre = 'futures_${isBtnBuy ? 'open' : 'close'}';
    } else if (klineMarketType == MSXKlineMarketType.onChainType) {
      objId = 'onchain_trade_button';
      btnNamePre = 'onchain_${isBtnBuy ? 'buy' : 'sell'}';
    }
    MSXEventsTrackUtil.track(_clkEvent, properties: {
      _pageId: _getPageId(klineMarketType),
      _coinType: symbol,
      _enterFrom: enterFrom,
      _objId: objId,
      _buttonName: btnNamePre
    });
  }

  /// K先页面加载时长
  static void trackTradeLoadTime({
    required MSXKlineMarketType klineMarketType,
    required int loadTimeDiff,
  }) {
    String pageId = '';
    if(klineMarketType == MSXKlineMarketType.spot){
      pageId = 'spot_chart_detail';
    } else if (klineMarketType.isFutures == true) {
      pageId = 'future_chart_detail';
    } else {
      return;
    }
    MSXEventsTrackUtil.track(MSXCommonEvent.pageLoad.name, properties: {
      MSXCommonEvent.pageId.name: pageId,
      'load_time': loadTimeDiff,
    });
  }

  /// 交易页面停留时长
  static void trackTradeStayTime({
    required int visibleTime,
    required int leaveTime,
    required MSXKlineMarketType klineMarketType,
  }) {
    String pageId = '';
    if(klineMarketType == MSXKlineMarketType.spot){
      pageId = 'spot_chart_detail';
    } else if (klineMarketType.isFutures == true) {
      pageId = 'future_chart_detail';
    } else {
      return;
    }
    MSXEventsTrackUtil.track(MSXCommonEvent.stayPage.name, properties: {
      MSXCommonEvent.pageId.name: pageId,
      'stay_time': leaveTime - visibleTime,
    });
  }

}
