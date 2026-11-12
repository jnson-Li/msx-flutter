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
  if (isCurrent() && value.symbol == symbol) apply(value);
}
