/// 搜索热门行要能展示成「标的 / 报价」。
/// 缺配置或任一侧为空时，标题会变成单独的 `/`，这种交易对不进列表。
/// 现货、杠杆、合约和 RWA 都按各自市场配置使用同一规则。
bool msxSearchPairIsDisplayable({String? base, String? quote}) {
  final baseText = base?.trim() ?? '';
  final quoteText = quote?.trim() ?? '';
  return baseText.isNotEmpty && quoteText.isNotEmpty;
}
