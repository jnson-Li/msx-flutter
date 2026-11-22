import 'package:flutter/foundation.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';

///资产变动更新提醒
class MSXAvailableChangeController extends ChangeNotifier {
  Map<String, MSXAvailable>? asset;

  updateAsset(Map<String, MSXAvailable>? value) {
    asset = value;
    notifyListeners();
    asset = null;
  }
}

///tickers更新
class MSXTickersChangeController extends ChangeNotifier {
  String? mNewPrice;

  updateNewPrice(String? newPrice) {
    mNewPrice = newPrice;
    notifyListeners();
    mNewPrice = null;
  }
}

class MSXStartTimerController extends ChangeNotifier {
  bool? startTimer;

  start() {
    startTimer = true;
    notifyListeners();
    startTimer = null;
  }
}
