import 'dart:ui';

import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:get/get.dart';

/// 股票交易对列表监听Mixin
/// 用于统一管理StocksDataController.stockSymbolsUpdate的监听逻辑
mixin MSXStocksSymbolListenerMixin on GetxController {

  /// 添加股票交易对列表变化监听
  void addStockSymbolListListener() {
    stocksDataController.addListenerId(
      MSXStocksDataController.stockSymbolsUpdate,
      onStockSymbolListChanged,
    );
  }

  /// 股票交易对列表变化回调
  /// 子类需要重写此方法来处理具体的业务逻辑
  void onStockSymbolListChanged();

  /// 移除股票交易对列表监听
  void removeStockSymbolListListener() {
    stocksDataController.removeListenerId(
      MSXStocksDataController.stockSymbolsUpdate,
      onStockSymbolListChanged,
    );
  }

  /// 在onInit中自动添加监听
  @override
  void onInit() {
    super.onInit();
    addStockSymbolListListener();
  }

  /// 在onClose中自动移除监听
  @override
  void onClose() {
    removeStockSymbolListListener();
    super.onClose();
  }
}
