import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 普通合约保持既有加载流程；RWA 私有数据必须等当前会话确认开户后再加载。
bool canLoadFuturesAccountData({
  required MSXKlineMarketType market,
  required bool loggedIn,
  required bool? opened,
}) =>
    loggedIn && (market != MSXKlineMarketType.rwaFutures || opened == true);

/// 开户查询/弹窗按市场和会话去重，普通合约的慢查询不能丢掉 RWA 的开户提示。
class MSXFuturesAccountValidationGate {
  final _pending = <MSXKlineMarketType, Set<String>>{};

  Future<void> run({
    required MSXKlineMarketType market,
    required String? account,
    required bool Function() isActive,
    required Future<void> Function() validate,
  }) async {
    if (account == null || !isActive()) return;
    final accounts = _pending.putIfAbsent(market, () => <String>{});
    if (!accounts.add(account)) return;
    // 在任何异步检查前占位；离页、查询失败或关闭表单后均释放，允许下次重新进入。
    // 会话标识仅在内存中比较，旧账号的在途校验不会阻塞新账号。
    try {
      await validate();
    } finally {
      accounts.remove(account);
      if (accounts.isEmpty) _pending.remove(market);
    }
  }
}
