import 'package:get/get.dart';


enum MSXLoadState {
  loading,     // 初始加载
  loadingMore, // 加载更多
  success,     // 加载成功
  empty,       // 空数据
  error        // 加载失败
}


enum MSXLoadState2 {
  loading,     // 初始加载
  loadingMore, // 加载更多
  success,     // 加载成功
  empty,       // 空数据
  error,      // 加载失败
  refresh,
  loadFail,
}

abstract class MSXBaseController extends GetxController {
  final RxString _error = ''.obs;

  String get error => _error.value;

  void setError(String value) {
    _error.value = value;
    update();
  }




  @override
  void onClose() {
    _error.close();
    super.onClose();
  }
}