
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
///改变交易页面的下单类型
class MSXOrderTypeChangeController extends ChangeNotifier {

  MSXSpotDoOrderModel? orderType;

  changeOrderType(MSXSpotDoOrderModel mOrderType){
    orderType = mOrderType;
    notifyListeners();
    orderType = null;
  }
}