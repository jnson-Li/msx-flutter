import 'package:flutter/cupertino.dart';

import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

class MSXNotityEventController extends ChangeNotifier{
  MSXPayLimitModel? limit;
  notityJudgePayLimit(MSXPayLimitModel? limit) {
    this.limit=limit;
    notifyListeners();
  }

}