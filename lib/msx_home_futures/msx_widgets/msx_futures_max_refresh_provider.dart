import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXFuturesMaxRefreshInputs {
  final List<MSXFuturesBalanceModel> balances;
  final MSXFuturesPriceModel markPrice;

  const MSXFuturesMaxRefreshInputs(this.balances, this.markPrice);
}

// 单币余额更新后还会单独更新余额列表；Max 使用后者计算，必须在列表提交后
// 再刷新。市价单的标记价格独立到达，也必须触发重算，不能等待最新成交价。
final futuresMaxRefreshProvider = Provider.autoDispose
    .family<MSXFuturesMaxRefreshInputs, MSXKlineMarketType>((ref, type) {
  final balances = ref.watch(futuresStateProvider(type: type)
      .select((state) => state.balanceModelList));
  final markPrice = ref.watch(
      futuresStateProvider(type: type).select((state) => state.markPriceM));
  return MSXFuturesMaxRefreshInputs(balances, markPrice);
});
