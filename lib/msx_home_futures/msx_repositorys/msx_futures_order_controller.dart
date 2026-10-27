
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXJCFuturesOrderController extends ChangeNotifier {
  bool? isSuccess;

  orderSuccessChangeNotifier(bool? value) {
    isSuccess = value;
    notifyListeners();
    isSuccess = null;
  }
}

class MSXJCFuturesOrderNotification extends Notification {
  final bool isSuccess;
  final bool clearOrderStopPL;

  const MSXJCFuturesOrderNotification({
    required this.isSuccess,
    this.clearOrderStopPL = false,
  });
}

class MSXJCFuturesFillValue {
  /// 是否是卖盘
  final bool isSell;
  ///
  final Decimal amountDecimal;
  ///
  final String? priceValue;

  const MSXJCFuturesFillValue({
    required this.isSell,
    required this.amountDecimal,
    required this.priceValue,
  });
}

class MSXJCFuturesPositionNotification extends Notification {
  final bool isSuccess;

  const MSXJCFuturesPositionNotification({
    required this.isSuccess
  });
}
