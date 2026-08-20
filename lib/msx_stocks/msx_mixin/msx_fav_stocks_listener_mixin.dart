import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:get/get.dart';

/// 股票收藏列表监听Mixin
mixin MSXFavStocksListenerMixin on GetxController {


  /// 添加股票收藏列表变化监听
  void addFavStockListListener() {
    favStockController.addListenerId(
      MSXFavStockController.stockOptionalQuotaListUpdate,
      onFavStockListChanged,
    );
  }

  /// 股票收藏列表变化回调
  void onFavStockListChanged();

  /// 移除股票收藏列表监听
  void removeFavStockListListener() {
    favStockController.removeListenerId(
      MSXFavStockController.stockOptionalQuotaListUpdate,
      onFavStockListChanged,
    );
  }

  /// 在onInit中自动添加监听
  @override
  void onInit() {
    super.onInit();
    addFavStockListListener();
  }

  /// 在onClose中自动移除监听
  @override
  void onClose() {
    removeFavStockListListener();
    super.onClose();
  }
}