
import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

///
final kJCFuturesSingleton = MSXJCFuturesSingleton.instance;

/// 合约的单利
class MSXJCFuturesSingleton {

  static MSXJCFuturesSingleton? _singleton;
  static MSXJCFuturesSingleton get instance => _singleton ??= MSXJCFuturesSingleton._();
  void dispose() => _singleton = null;
  MSXJCFuturesSingleton._();

  /// 当前选择的(U本位、币本位、U本位模拟、币本位模拟)
  MSXKlineMarketType currentCoinType = MSXKlineMarketType.simUType;

  void init() {
    _openDrawerIndex = MSXMMKVUtil.getInt(kJCOpenDrawerIndex) ?? 1;
  }

  int _openDrawerIndex = 1;
  int get openDrawerIndex => _openDrawerIndex;
  set openDrawerIndex(int value) {
    _openDrawerIndex = value;
    MSXMMKVUtil.setInt(kJCOpenDrawerIndex, value);
  }
}