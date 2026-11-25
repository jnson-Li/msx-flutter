import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_k_line/msx_k_line_fullscreen_page.dart';
import 'package:msx/msx_k_line/msx_k_line_main_page.dart';
import 'package:msx/main.dart';

class MSXKlineSymbolController extends ChangeNotifier {
  String? symbol;

  /// 更新数据
  void updateSymbol({required String symbol}) {
    this.symbol = symbol;
    notifyListeners();
  }

  @override
  void dispose() {
    symbol = null;
    super.dispose();
  }
}

/// 显式切换详情与全屏；窗口旋转和折叠不替代用户的模式选择。
class MSXKlineOrientationPage extends StatefulWidget {
  const MSXKlineOrientationPage({
    super.key,
    required this.marketType,
    required this.symbol,
    this.initPrice,
    this.enterFrom,
    this.mainPageBuilder,
    this.fullscreenPageBuilder,
  });

  /// 页面组合边界：测试保留真实模式切换，隔离行情及原生绘图依赖。
  final Widget Function(VoidCallback enterFullscreen)? mainPageBuilder;
  final Widget Function(VoidCallback exitFullscreen)? fullscreenPageBuilder;

  /// 市场类型 1:现货、2:U本位、3:U本位交割、4:预测合约、5:币本位、6:币本位交割、7:U本位模拟、8:币本位模拟、9:杠杆
  final String marketType;

  /// 市场名
  final String symbol;

  final String? initPrice;

  /// 来源
  final String? enterFrom;

  @override
  State<MSXKlineOrientationPage> createState() => MSX_KlineOrientationPageState();
}

class MSX_KlineOrientationPageState extends State<MSXKlineOrientationPage> {
  final MSXKlineSymbolController _symbolController = MSXKlineSymbolController();
  bool _fullscreen = false;

  @override
  void initState() {
    super.initState();
    hostAppRepository.disableNativePopGestureIOS();
  }

  @override
  void dispose() {
    _symbolController.dispose();
    hostAppRepository.enableNativePopGestureIOS();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Duo 的窗口可能始终宽于高。全屏是用户选择，进入/退出均不依赖系统旋转成功。
    void enter() => setState(() => _fullscreen = true);
    void exit() => setState(() => _fullscreen = false);
    if (_fullscreen) {
      return widget.fullscreenPageBuilder?.call(exit) ??
          MSXKLineFullscreenPage(
            marketType: widget.marketType,
            symbol: widget.symbol,
            klineSymbolController: _symbolController,
            onExitFullscreen: exit,
          );
    }
    return widget.mainPageBuilder?.call(enter) ??
        MSXKLineMainPage(
          marketType: widget.marketType,
          symbol: widget.symbol,
          initPrice: widget.initPrice,
          enterFrom: widget.enterFrom,
          klineSymbolController: _symbolController,
          onEnterFullscreen: enter,
        );
  }
}
