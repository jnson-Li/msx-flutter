import 'package:flutter/material.dart';

class MSXFuturesTypeSelectController extends ChangeNotifier {

  int? popupItem;

  select(int mIndex) {
    popupItem = mIndex;
    notifyListeners();
  }
}