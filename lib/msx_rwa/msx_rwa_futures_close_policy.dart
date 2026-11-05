import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';

typedef MSXRwaFuturesSessionLoader = Future<MSXRwaSpotSession?> Function(
    int id);

/// 持仓操作按目标币对读取合约 session，不能借用交易页当前币对或现货的休市状态。
class MSXRwaFuturesClosePolicy {
  MSXRwaFuturesClosePolicy({MSXRwaFuturesSessionLoader? loader})
      : _loader = loader ?? _fetch;

  static final instance = MSXRwaFuturesClosePolicy();
  final MSXRwaFuturesSessionLoader _loader;

  static Future<MSXRwaSpotSession?> _fetch(int id) =>
      MSXFuturesRepository(type: MSXKlineMarketType.rwaFutures)
          .rwaContractSession(symbolId: id);

  // 全部平仓检查本次涉及的所有币对；任一休市即不能提交整批市价操作。
  // 去重后并行请求，不缓存旧开市结果；未知状态抛错交由入口提示重试，不能当作开市。
  Future<bool> requiresLimitPrice(MSXKlineMarketType market,
      Iterable<MSXFuturesSymbolModel> symbols) async {
    if (market != MSXKlineMarketType.rwaFutures) return false;
    final ids = symbols.map((symbol) => symbol.id).toSet();
    if (ids.any((id) => id <= 0)) {
      throw StateError('Missing RWA contract symbol id');
    }
    final states = await Future.wait(ids.map((id) async {
      final session = await _loader(id);
      final state = session?.state.toUpperCase();
      if (session == null ||
          session.symbolId != id ||
          !const {'CLOSED', 'HALTED', 'REGULAR', 'PRE_MARKET', 'POST_MARKET'}
              .contains(state)) {
        throw StateError('Invalid RWA contract session');
      }
      // 与交易页使用同一时钟和权限判断，不能因盘中标签而绕过 canPlaceOrder=false。
      return isRwaFuturesMarketOrderBlocked(session, session.now());
    }));
    return states.any((closed) => closed);
  }
}
