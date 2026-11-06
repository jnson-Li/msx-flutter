import 'package:msx/msx_home_futures/msx_futures_config_recovery.dart';

class MSXRwaSpotInitialLoad {
  final _recovery = MSXFuturesConfigRecovery();
  bool _forceRefresh = false;

  Future<void> run({
    required bool forceRefresh,
    required bool Function() isActive,
    required bool Function() hasUsableConfig,
    required Future<void> Function(bool refresh) bindConfig,
    required void Function() startMarketData,
  }) {
    if (!isActive()) return Future.value();
    // 在途普通加载失败时，合约恢复器会再调用绑定；把显式重试的刷新意图留给那一轮。
    _forceRefresh |= forceRefresh;
    return _recovery
        .run(
          isActive: isActive,
          hasUsableConfig: hasUsableConfig,
          loadConfig: () async {
            final refresh = _forceRefresh;
            _forceRefresh = false;
            await bindConfig(refresh);
          },
          onReady: startMarketData,
        )
        .whenComplete(() => _forceRefresh = false);
  }
}
