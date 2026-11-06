/// 仅用于允许近似的币对行情展示排序，不用于金额文案、交易校验或提交。
/// 缺失、非法及非有限输入按零值比较；不改写 Model/缓存中的原始字符串。
double msxReadOnlySortValue(String? raw) {
  final value = double.tryParse(raw ?? '');
  return value != null && value.isFinite ? value : 0;
}
