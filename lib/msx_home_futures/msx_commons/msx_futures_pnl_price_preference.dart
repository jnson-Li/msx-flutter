import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 盈亏展示偏好独立于交易页生命周期；缺失或非法缓存统一使用标记价。
MSXJCCoinSelectedPrice readFuturesPnlPricePreference() {
  // 正式 App 在创建业务 ProviderScope 前初始化 MMKV；未启动存储的独立宿主使用默认值。
  final value = MSXMMKVUtil.isInitialized
      ? MSXMMKVUtil.getInt(kJCCoinSelectedPrice)
      : null;
  return MSXJCCoinSelectedPrice.fromInt(value) ?? MSXJCCoinSelectedPrice.MARK;
}
