import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 详情页标题旁的合约标签文案。返回 null 表示不展示。
/// U 本位沿用合约类型名；RWA 合约固定用行情列表的永续文案；RWA 现货和其他市场不展示。
String? msxKlinePerpetualBadgeTitle({
  required MSXKlineMarketType marketType,
  required String contractTypeName,
  required String rwaPerpetualName,
}) {
  switch (marketType) {
    case MSXKlineMarketType.uType:
      return contractTypeName;
    case MSXKlineMarketType.rwaFutures:
      return rwaPerpetualName;
    default:
      return null;
  }
}
