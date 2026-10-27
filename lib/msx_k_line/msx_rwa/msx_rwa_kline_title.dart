/// 弹层选中时返回交易对。行情页点击返回 null，继续走详情跳转。
String? msxRwaPopupSymbol(bool isPopup, String? symbol) {
  if (!isPopup || symbol == null || symbol.isEmpty) {
    return null;
  }
  return symbol;
}

/// RWA 详情标题。现货在配置未到时，直接把 `gld_usdt` 显示成 `GLD.M/USDT`。
/// 已有 displayName 时仍用配置名。合约不使用现货 displayName，也不加 `.M`。
String msxRwaKlineTitle(
  String symbol, {
  required bool showSlash,
  String? displayName,
}) {
  if (showSlash) {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
  }
  final parts = symbol.split('_').where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) {
    return symbol.toUpperCase();
  }
  var base = parts.first.toUpperCase();
  final quote = parts.length > 1 ? parts.last.toUpperCase() : '';
  // 纯字母标的的现货展示名带 .M。数字或短横线代码保持原样，例如 1023-001/USDT。
  if (showSlash && RegExp(r'^[A-Z]+$').hasMatch(base)) {
    base = '$base.M';
  }
  if (showSlash && quote.isNotEmpty) {
    return '$base/$quote';
  }
  return '$base$quote';
}

/// 盘口括号里的标的名。用交易对 displayName，带斜杠时只取前一段，例如 AAPL.M。
String? msxRwaSpotDepthUnitName(String? displayName) {
  final name = displayName?.split('/').first.trim() ?? '';
  if (name.isEmpty) {
    return null;
  }
  return name;
}
