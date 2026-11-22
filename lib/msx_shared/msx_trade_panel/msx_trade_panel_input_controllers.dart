import 'package:flutter/foundation.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

///改变交易页面的下单类型
class MSXOrderTypeChangeController extends ChangeNotifier {
  MSXSpotDoOrderModel? orderType;

  changeOrderType(MSXSpotDoOrderModel mOrderType) {
    orderType = mOrderType;
    notifyListeners();
    orderType = null;
  }
}

///改变交易页面的买入卖出按钮
class MSXStateChangeController extends ChangeNotifier {
  String? side;

  changeSide(String? mSide) {
    side = mSide;
    notifyListeners();
    side = null;
  }
}

class MSXClearInputController extends ChangeNotifier {
  bool? toClearInput;

  clearInput() {
    toClearInput = true;
    notifyListeners();
    toClearInput = null;
  }
}

class MSXDepthClickController extends ChangeNotifier {
  String? mLastPrice;
  String? mSymbol;
  String? mAmount;
  bool? mIsUserClick = false;

  setLastPrice(String? lastPrice, String? symbol, bool? isUserClick) {
    mLastPrice = lastPrice;
    mSymbol = symbol;
    mIsUserClick = isUserClick;
    notifyListeners();
    mLastPrice = null;
    mSymbol = null;
    mIsUserClick = false;
  }

  setAmountValue(String? amount, String? symbol) {
    mSymbol = symbol;
    mAmount = amount;
    notifyListeners();
    mAmount = null;
    mSymbol = null;
  }
}
