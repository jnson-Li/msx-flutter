
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
///改变交易页面的买入卖出按钮
class MSXStateChangeController extends ChangeNotifier {

  String? side;

  changeSide(String? mSide){
    side = mSide;
    notifyListeners();
    side = null;
  }
}