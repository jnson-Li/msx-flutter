import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

///tickers更新
class MSXTickersChangeController extends ChangeNotifier {

  String? mNewPrice;

  updateNewPrice(String? newPrice) {
    mNewPrice = newPrice;
    notifyListeners();
    mNewPrice = null;
  }

}
