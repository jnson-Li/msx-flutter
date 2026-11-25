import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';

class MSXSymbolCallbackModel {
  MSXSymbolCallbackModel._createSingleton();

  static final MSXSymbolCallbackModel _singleton =
  MSXSymbolCallbackModel._createSingleton();

  factory MSXSymbolCallbackModel() => _singleton;

  MSXSpotTabSelectEvent? _spotTabSelectEvent;

  void setSpotTabSelectEvent(MSXSpotTabSelectEvent? event){
    _spotTabSelectEvent = event;
  }

  MSXSpotTabSelectEvent? getSpotTabSelectEvent(){
    return _spotTabSelectEvent;
  }

  Map<String, dynamic> get(
      {String? symbol, required MSXBizType bizType, required bool isEtf}) {
    return {
      'symbol': symbol,
      'bizType': bizType,
      'isEtf': isEtf,
    };
  }

  String? getSymbol(Map<String, dynamic> map){
    return map['symbol'];
  }

  MSXBizType? getBizType(Map<String, dynamic> map){
    return map['bizType'];
  }

  bool? getEtf(Map<String, dynamic> map){
    return map['isEtf'];
  }
}



