import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';

/// RWA 自选所属市场。现货和合约分开保存，避免串到原来的自选列表。
enum MSXRwaOptionalMarket { spot, futures }

/// 自选顺序操作。新收藏插到最前面，置顶把已有项移到最前面。
List<String> addRwaOptionalSymbol(List<String> symbols, String symbol) {
  if (symbol.isEmpty || symbols.contains(symbol)) {
    return List<String>.from(symbols);
  }
  return [symbol, ...symbols];
}

List<String> removeRwaOptionalSymbol(List<String> symbols, String symbol) {
  return symbols.where((item) => item != symbol).toList();
}

List<String> topRwaOptionalSymbol(List<String> symbols, String symbol) {
  if (!symbols.contains(symbol)) {
    return List<String>.from(symbols);
  }
  return [symbol, ...symbols.where((item) => item != symbol)];
}

/// 弹层里的自选只保留当前市场已经收藏的交易对，并按收藏顺序排列。
List<T> filterCurrentTypeOptional<T>({
  required List<String> favoriteSymbols,
  required List<T> catalog,
  required String Function(T item) symbolOf,
}) {
  if (favoriteSymbols.isEmpty) {
    return [];
  }
  final bySymbol = <String, T>{
    for (final item in catalog)
      if (symbolOf(item).isNotEmpty) symbolOf(item): item,
  };
  return [
    for (final symbol in favoriteSymbols)
      if (bySymbol[symbol] != null) bySymbol[symbol] as T,
  ];
}

/// 自选页展示结果。没有收藏时展示推荐列表，有收藏时按收藏顺序排列。
class MSXRwaFavoriteView<T> {
  const MSXRwaFavoriteView({
    required this.isOptionalEmpty,
    required this.items,
  });

  final bool isOptionalEmpty;
  final List<T> items;
}

/// 把推荐交易对收成和目录相同的键，兼容大小写和短横线。
String msxRwaRecommendSymbolKey(String symbol) {
  return symbol.replaceAll('-', '_').trim().toLowerCase();
}

/// 按推荐顺序从目录取出交易对。目录里没有的推荐项跳过，避免空卡片。
List<T> pickRwaRecommendSymbols<T>({
  required List<String> recommendSymbols,
  required List<T> catalog,
  required String Function(T item) symbolOf,
}) {
  final bySymbol = <String, T>{
    for (final item in catalog)
      if (symbolOf(item).isNotEmpty) symbolOf(item): item,
  };
  return [
    for (final symbol in recommendSymbols)
      if (bySymbol[msxRwaRecommendSymbolKey(symbol)] != null)
        bySymbol[msxRwaRecommendSymbolKey(symbol)] as T,
  ];
}

/// 没有收藏时：传入 [recommendSymbols] 就按该顺序推荐，不传则展示整个目录。
MSXRwaFavoriteView<T> resolveRwaFavoriteView<T>({
  required List<String> favoriteSymbols,
  required List<T> catalog,
  required String Function(T item) symbolOf,
  required MSXQuotaSortTypeEnum sortType,
  required List<T> Function(List<T> items, MSXQuotaSortTypeEnum type) sort,
  List<String>? recommendSymbols,
}) {
  if (favoriteSymbols.isEmpty) {
    final items = recommendSymbols == null
        ? catalog
        : pickRwaRecommendSymbols(
            recommendSymbols: recommendSymbols,
            catalog: catalog,
            symbolOf: symbolOf,
          );
    return MSXRwaFavoriteView(isOptionalEmpty: true, items: items);
  }
  final bySymbol = <String, T>{
    for (final item in catalog)
      if (symbolOf(item).isNotEmpty) symbolOf(item): item,
  };
  final ordered = <T>[
    for (final symbol in favoriteSymbols)
      if (bySymbol[symbol] != null) bySymbol[symbol] as T,
  ];
  final items =
      sortType == MSXQuotaSortTypeEnum.none ? ordered : sort(ordered, sortType);
  return MSXRwaFavoriteView(isOptionalEmpty: false, items: items);
}
