import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

typedef MSXLeverageLoader = Future<MSXJCLeverageMode?> Function(MSXKlineMarketType market);
final leverageLoaderProvider = Provider<MSXLeverageLoader>((ref) =>
    (market) => MSXFuturesRepository(type: market).getLeverageMode());
final leverageAccountProvider = Provider<String? Function()>((ref) => () {
  final manager = MSXUserInfoManager();
  // 会话标识只在内存比较，账号/凭据变化使旧请求失效，禁止记录。
  return manager.isLogin() ? manager.getUserInfo()?.token : null;
});

/// 杠杆/持仓模式按市场独立，避免 U 本位、RWA 与模拟盘互相覆盖。
final leverModelProvider = NotifierProvider.family<MSXFuturesLeverModelNotifier,
    MSXJCLeverageMode, MSXKlineMarketType>(MSXFuturesLeverModelNotifier.new);

class MSXFuturesLeverModelNotifier extends FamilyNotifier<MSXJCLeverageMode, MSXKlineMarketType> {
  late MSXKlineMarketType _market;
  int _generation = 0;
  String? _account;
  bool _disposed = false;

  @override
  MSXJCLeverageMode build(MSXKlineMarketType market) {
    _market = market;
    _disposed = false;
    ref.onDispose(() { _disposed = true; _generation++; });
    return MSXJCLeverageMode.fromJson({});
  }

  void clearData() {
    _generation++;
    _account = null;
    state = MSXJCLeverageMode.fromJson({});
  }

  /// 未登录不发私有请求；退出、切账号、较新请求及 WS 更新使旧响应失效。
  Future<void> getLeverageMode() async {
    final identity = ref.read(leverageAccountProvider);
    final account = identity();
    final generation = ++_generation;
    if (_account != null && account != _account) {
      state = MSXJCLeverageMode.fromJson({});
    }
    _account = account;
    if (account == null) return;
    bool current() => !_disposed && generation == _generation && identity() == account;
    try {
      final value = await ref.read(leverageLoaderProvider)(_market);
      if (current() && value != null) state = value;
    } catch (error) {
      if (!current()) return;
      if (error is MSXJCBizError && error.code == 'contract_not_open') {
        state = MSXJCLeverageMode.fromJson({});
      } else {
        logger.w('Leverage refresh failed: market=${_market.name}, error=${error.runtimeType}');
      }
    }
  }

  void updateWsData(MSXJCLeverageMode data) {
    _generation++;
    _account = ref.read(leverageAccountProvider)();
    if (_account != null) state = data;
  }
}
