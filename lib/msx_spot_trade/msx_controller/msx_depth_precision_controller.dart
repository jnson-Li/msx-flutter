import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXDepthPrecisionController extends ChangeNotifier {
  String? currentPrecision;

  setCurrentPrecision(String? precision) {
    currentPrecision = precision;
    notifyListeners();
    currentPrecision = null;
  }
}
