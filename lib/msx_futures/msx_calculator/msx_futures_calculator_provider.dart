// 计算器-多空方向
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_futures/msx_enums.dart';

// 多空
final calcSideProvider = StateProvider((ref) => MSXLongShortDirection.LONG);
// 杠杆倍数

// 当前杠杆倍数最高可持有净头寸
final calcLeverMaxNominalProvider = StateProvider((ref) => 0.decimal);

class MSXFuturesCalculatorState {
  // final 
}

class MSXFuturesCalculatorNotifier extends Notifier<MSXFuturesCalculatorState> {
  @override
  MSXFuturesCalculatorState build() {
    return MSXFuturesCalculatorState();
  }
}