import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

//筛选弹窗打开哪一个
class MSXScreenController extends ChangeNotifier {

  int? tabIndex;

  void requestOrderFilter(int value) {
    tabIndex = value;
    notifyListeners();
    tabIndex = null;
  }
}