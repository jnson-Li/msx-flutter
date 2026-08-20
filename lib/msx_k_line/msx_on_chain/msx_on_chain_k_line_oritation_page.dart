import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_k_line/msx_k_line_fullscreen_page.dart';
import 'package:msx/msx_k_line/msx_k_line_main_page.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_on_chain_k_line_fullscreen_page.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_on_chain_k_line_main_page.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 支持横竖屏样式
class MSXOnChainKlineOrientationPage extends StatefulWidget {
  const MSXOnChainKlineOrientationPage({
    super.key,
    required this.chain,
    required this.symbol,
    required this.address,
    this.enterFrom,
  });

  final String chain;
  final String symbol;
  final String address;
  /// 来源
  final String? enterFrom;

  @override
  State<MSXOnChainKlineOrientationPage> createState() =>
      MSX_OnChainKlineOrientationPageState();
}

class MSX_OnChainKlineOrientationPageState
    extends State<MSXOnChainKlineOrientationPage> with
    LifecycleAware,
    LifecycleMixin,
    WidgetsBindingObserver {
  late MSXOnChainKLineController controller;

  ///是否首次，首次不订阅ws，由controller初始化完成自己订阅
  bool isFirst = true;

  @override
  void initState() {
    controller = Get.put(
      MSXOnChainKLineController(
        widget.chain,
        widget.symbol,
        widget.address,
      ),
    );
    WidgetsBinding.instance.addObserver(this);
    super.initState();
    hostAppRepository.disableNativePopGestureIOS();
  }

  @override
  void dispose() {
    Get.delete<MSXOnChainKLineController>();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
    hostAppRepository.enableNativePopGestureIOS();
  }

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (BuildContext context, Orientation orientation) {
        if (orientation == Orientation.portrait) {
          return MSXOnChainKLineMainPage(
            enterFrom: widget.enterFrom,
          );
        } else {
          return MSXOnChainKLineFullscreenPage();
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
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _stopWsFollow();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  /// 开始订阅
  void _startWsFollow() {
    controller.startWsFollow();
  }

  /// 停止订阅
  void _stopWsFollow() {
    controller.stopWsFollow();
  }
}
