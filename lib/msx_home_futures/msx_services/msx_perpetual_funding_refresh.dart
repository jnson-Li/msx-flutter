import 'package:msx/msx_futures/msx_models/msx_futures_fund_rate_model.dart';

/// 刷新当前市场资金费率：配置、生命周期或交易对身份变化时不得写入旧响应。
/// 接口异常继续交给倒计时组件限速重试，不能吞掉失败或写入其他市场状态。
Future<void> refreshCurrentPerpetualFundingRate({
  required String symbol,
  required Future<MSXFuturesFundRateModel> Function(String symbol)? fetch,
  required bool Function() isCurrent,
  required void Function(MSXFuturesFundRateModel value) apply,
}) async {
  if (fetch == null || !isCurrent()) return;
  final value = await fetch(symbol);
  // 不让缺失/非法结算时间覆盖有效周期；到期组件保留旧值并限速补查。
  if (isCurrent() && value.symbol == symbol && value.nextCollectionTime > 0) {
    apply(value);
  }
}

/// 页面首次加载、手动刷新和倒计时补查共用在途请求。
/// 切币或配置代次变化后允许新请求，并禁止旧请求写入或清除新请求锁。
class MSXPerpetualFundingRefreshCoordinator {
  String? _symbol;
  int? _generation;
  int _serial = 0;
  Future<void>? _pending;

  Future<void> run({
    required String symbol,
    required int generation,
    required Future<MSXFuturesFundRateModel> Function(String symbol)? fetch,
    required bool Function() isCurrent,
    required void Function(MSXFuturesFundRateModel value) apply,
  }) {
    if (symbol.isEmpty || fetch == null || !isCurrent()) {
      return Future<void>.value();
    }
    if (_symbol == symbol && _generation == generation && _pending != null) {
      return _pending!;
    }
    _symbol = symbol;
    _generation = generation;
    final serial = ++_serial;
    late final Future<void> pending;
    pending = refreshCurrentPerpetualFundingRate(
      symbol: symbol,
      fetch: fetch,
      isCurrent: () => serial == _serial && isCurrent(),
      apply: apply,
    ).whenComplete(() {
      if (identical(_pending, pending)) _pending = null;
    });
    _pending = pending;
    return pending;
  }
}
