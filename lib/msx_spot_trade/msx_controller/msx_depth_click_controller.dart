import 'package:flutter/cupertino.dart';

class MSXDepthClickController extends ChangeNotifier {
  String? mLastPrice;
  String? mSymbol;
  String? mAmount;
  bool? mIsUserClick = false;

  setLastPrice(String? lastPrice, String? symbol,bool? isUserClick) {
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
