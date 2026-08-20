import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

///资产变动更新提醒
class MSXAvailableChangeController extends ChangeNotifier {
  Map<String, MSXAvailable>? asset;

  updateAsset(Map<String, MSXAvailable>? value) {
    asset = value;
    notifyListeners();
    asset = null;
  }
}
