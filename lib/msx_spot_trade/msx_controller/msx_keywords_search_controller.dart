import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

///行情弹窗内的搜索通知
class MSXKeywordsSearchController extends ChangeNotifier {
  String keywords = '';

  void updateKeywords(String words) {
    keywords = words;
    notifyListeners();
  }
}
