import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:get/get.dart';

/// 股票侧边栏搜索
class MSXStocksDrawerSeachController extends GetxController {
  static const String searchListUpdate = 'searchListUpdate';

  /// 搜索结果
  final RxList<MSXStocksMarketModel> searchResults = <MSXStocksMarketModel>[].obs;

  /// 加载状态
  final RxBool isLoading = false.obs;
  
  /// 当前搜索关键词
  String _currentKeyword = '';
  
  /// 防抖
  Timer? _debounceTimer;
  
  /// 防抖延迟时间（毫秒）
  static const int _debounceDelay = 300;

  @override
  void onInit() {
    super.onInit();
  }

  @override
  void onClose() {
    _debounceTimer?.cancel();
    super.onClose();
  }

  /// 搜索股票
  void searchStocks(String keyword) {
    if (keyword.trim().isEmpty) {
      clearSearch();
      return;
    }

    _currentKeyword = keyword.trim();
    
    _debounceTimer?.cancel();
    
    _debounceTimer = Timer(const Duration(milliseconds: _debounceDelay), () {
      _performSearch(_currentKeyword);
    });
  }

  /// 执行搜索
  void _performSearch(String keyword) {
    if (keyword.isEmpty) return;
    
    isLoading.value = true;
    
    try {
      final results = _fetchStocksByKeywords(keyword);
      searchResults.assignAll(results);
    } catch (e) {
      searchResults.clear();
    } finally {
      isLoading.value = false;
    }
  }

  /// 根据关键词搜索股票
  List<MSXStocksMarketModel> _fetchStocksByKeywords(String keyword) {
    if (keyword.isBlank) {
      return [];
    }

    final allStocks = stocksDataController.stockSymbolList;
    final filteredStocks = allStocks.where((stock) {
      final symbol = stock.symbol?.toUpperCase() ?? '';
      final displayName = stock.displayName?.toUpperCase() ?? '';
      final baseCurrency = stock.baseCurrency?.toUpperCase() ?? '';
      final searchKey = keyword.toUpperCase();
      
      return symbol.contains(searchKey) ||
             displayName.contains(searchKey) ||
             baseCurrency.contains(searchKey);
    }).toList();

    final results = <MSXStocksMarketModel>[];
    for (final stock in filteredStocks) {
      if (stock.symbol?.isNotEmpty == true) {
        final marketModel = stocksDataController.getMarketModel(stock.symbol!);
        results.add(marketModel);
      }
    }

    // 按照匹配度排序：完全匹配 > 开头匹配 > 包含匹配
    results.sort((a, b) {
      final aSymbol = a.symbol.symbol?.toUpperCase() ?? '';
      final bSymbol = b.symbol.symbol?.toUpperCase() ?? '';
      final searchKey = keyword.toUpperCase();
      
      // 完全匹配优先
      if (aSymbol == searchKey && bSymbol != searchKey) return -1;
      if (bSymbol == searchKey && aSymbol != searchKey) return 1;
      
      // 开头匹配优先
      final aStartsWith = aSymbol.startsWith(searchKey);
      final bStartsWith = bSymbol.startsWith(searchKey);
      if (aStartsWith && !bStartsWith) return -1;
      if (bStartsWith && !aStartsWith) return 1;
      
      // 按字母顺序排序
      return aSymbol.compareTo(bSymbol);
    });

    return results.take(50).toList(); // 限制结果数量
  }

  /// 清空搜索
  void clearSearch() {
    _currentKeyword = '';
    searchResults.clear();
    isLoading.value = false;
    _debounceTimer?.cancel();
    // 移除这行：update([searchListUpdate]);
  }


}
