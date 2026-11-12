import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// RWA 固定展示 U 本位，继续使用独立的 RWA 市场类型请求数据。
bool shouldShowFuturesInfoContractTypeSelector(MSXKlineMarketType coinType) =>
    coinType != MSXKlineMarketType.rwaFutures;

/// 只限制信息页中的可选入口，不重写当前市场、持仓、资产或历史记录。
List<MSXKlineMarketType> futuresInfoSelectableContractTypes(
    MSXKlineMarketType coinType) {
  if (coinType == MSXKlineMarketType.rwaFutures) return const [];
  return coinType.isDemoFutures()
      ? const [MSXKlineMarketType.simUType]
      : const [MSXKlineMarketType.uType];
}

int futuresInfoContractTypeIndex(MSXKlineMarketType coinType) {
  switch (coinType) {
    case MSXKlineMarketType.rwaFutures:
    case MSXKlineMarketType.uType:
    case MSXKlineMarketType.deUType:
    case MSXKlineMarketType.forceType:
    case MSXKlineMarketType.simUType:
      return 0;
    default:
      return 1;
  }
}
