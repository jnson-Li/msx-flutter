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

/// 支持横竖屏样式
class MSXKlineOrientationPage extends StatefulWidget {
  const MSXKlineOrientationPage(
      {super.key, required this.marketType, required this.symbol, this.initPrice, this.enterFrom});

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

  @override
  void initState() {
    super.initState();
    hostAppRepository.disableNativePopGestureIOS();
  }

  @override
  void dispose() {
    super.dispose();
    hostAppRepository.enableNativePopGestureIOS();
  }

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (BuildContext context, Orientation orientation) {
        if (orientation == Orientation.portrait) {
          return MSXKLineMainPage(
              marketType: widget.marketType,
              symbol: widget.symbol,
              initPrice: widget.initPrice,
              enterFrom: widget.enterFrom,
              klineSymbolController: _symbolController,
          );
        } else {
          return MSXKLineFullscreenPage(
              marketType: widget.marketType,
              symbol: widget.symbol,
              klineSymbolController: _symbolController);
        }
      },
    );
  }
}
