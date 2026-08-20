import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXClearInputController extends ChangeNotifier {
  bool? toClearInput;

  clearInput() {
    toClearInput = true;
    notifyListeners();
    toClearInput = null;
  }
}
