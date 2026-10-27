import 'dart:async';

import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

class MSXSpotTradeController extends GetxController
    with GetTickerProviderStateMixin {
  MSXSpotTradeController({Future<void> Function()? refreshAuctionTicker})
      : _refreshAuctionTicker = refreshAuctionTicker;

  final Future<void> Function()? _refreshAuctionTicker;
  final _spotRepository = MSXSpotRepository();

  /// 是否是集合竞价的币对
  RxBool isListing = false.obs;

  ///当前币对的配置
  Rxn<MSXSpotMarketConfig> currentSymbolConfig = Rxn();

  /// 获取集合竞价最新价格（每3秒执行一次）
  Timer? _preOrderTickerPriceTimer;

  @override
  Future<void> onInit() async {
    super.onInit();
  }

  /// 获取最新价格
  void getPreOrderTickerPrice() {
    // 先执行一次
    final request = _refreshAuctionTicker?.call() ??
        _spotRepository.getCallAuctionOrderTickerPrice();
    request.then((value) {
      // 这里可以处理返回值
    }).onError((error, stackTrace) {
      debugPrint('Spot auction ticker refresh failed');
    });
  }

  void startPreOrderTickerPriceTimer() {
    _preOrderTickerPriceTimer?.cancel();
    if (!isListing.value) {
      return;
    }
    getPreOrderTickerPrice();
    // 启动新的定时器，每3秒执行一次
    _preOrderTickerPriceTimer =
        Timer.periodic(const Duration(seconds: 3), (timer) {
      getPreOrderTickerPrice();
    });
  }

  void stopPreOrderTickerPriceTimer() {
    _preOrderTickerPriceTimer?.cancel();
    _preOrderTickerPriceTimer = null;
  }

  @override
  void onClose() {
    // 页面销毁时取消定时器，防止内存泄漏
    _preOrderTickerPriceTimer?.cancel();
    super.onClose();
  }
}
