import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';

class MSXSpotTradeStaticData {
  MSXSpotTradeStaticData._internal();

  static final MSXSpotTradeStaticData _singleton = MSXSpotTradeStaticData._internal();

  factory MSXSpotTradeStaticData() => _singleton;

  bool showIndent = false; //是否展示缩进数值

  void getShowIndent() {
    MSXSpotTradePrefs.getShowIndent().then((value) {
      showIndent = value;
    });
  }

  void setShowIndent(bool value) async {
    var saveResult = await MSXSpotTradePrefs.setShowIndent(show: value);
    showIndent = value;
    return saveResult;
  }
}
