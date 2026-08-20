import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_k_line/msx_k_line_fullscreen_page.dart';
import 'package:msx/msx_k_line/msx_k_line_main_page.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_on_chain_k_line_fullscreen_page.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_on_chain_k_line_main_page.dart';
import 'package:msx/msx_k_line/msx_stock/msx_controller/msx_stock_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_stock/msx_stock_k_line_fullscreen_page.dart';
import 'package:msx/msx_k_line/msx_stock/msx_stock_k_line_main_page.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_state_controller.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 支持横竖屏样式
class MSXStockKlineOrientationPage extends StatefulWidget {
  const MSXStockKlineOrientationPage({
    super.key,
    required this.symbol,
  });

  final String symbol;

  @override
  State<MSXStockKlineOrientationPage> createState() =>
      MSX_StockKlineOrientationPageState();
}

class MSX_StockKlineOrientationPageState
    extends State<MSXStockKlineOrientationPage> with
    LifecycleAware,
    LifecycleMixin,
    WidgetsBindingObserver {
  late MSXStockKLineController controller;
  late MSXStockStateController stateController;

  ///是否首次，首次不订阅ws，由controller初始化完成自己订阅
  bool isFirst = true;

  @override
  void initState() {
    controller = Get.put(MSXStockKLineController(widget.symbol),);
    stateController = Get.put(MSXStockStateController(widget.symbol), tag: 'kline');
    stateController.startTask();
    WidgetsBinding.instance.addObserver(this);
    super.initState();
    hostAppRepository.disableNativePopGestureIOS();
  }

  @override
  void dispose() {
    Get.delete<MSXStockKLineController>();
    Get.delete<MSXStockStateController>(tag: 'kline');
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
    hostAppRepository.enableNativePopGestureIOS();
  }

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (BuildContext context, Orientation orientation) {
        if (orientation == Orientation.portrait) {
          return MSXStockKLineMainPage();
        } else {
          return MSXStockKLineFullscreenPage();
        }
      },
    );
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        if (isFirst) {
          isFirst = false;
          return;
        }
        _startWsFollow();
        stateController.startTask();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _stopWsFollow();
        stateController.stopTask();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  /// 开始订阅
  void _startWsFollow() {
    controller.stopWsFollow();
    controller.startWsFollow();
  }

  /// 停止订阅
  void _stopWsFollow() {
    controller.stopWsFollow();
  }
}
