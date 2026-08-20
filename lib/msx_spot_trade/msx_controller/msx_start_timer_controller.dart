import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXStartTimerController extends ChangeNotifier {
  bool? startTimer;

  start() {
    startTimer = true;
    notifyListeners();
    startTimer = null;
  }
}
