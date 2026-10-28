import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 合约信息中的 RWA 固定展示币本位入口，数据请求仍使用独立的 RWA 市场类型。
bool shouldShowFuturesInfoContractTypeSelector(MSXKlineMarketType coinType) =>
    coinType != MSXKlineMarketType.rwaFutures;

int futuresInfoContractTypeIndex(MSXKlineMarketType coinType) {
  switch (coinType) {
    case MSXKlineMarketType.uType:
    case MSXKlineMarketType.deUType:
    case MSXKlineMarketType.forceType:
    case MSXKlineMarketType.simUType:
      return 0;
    default:
      return 1;
  }
}
