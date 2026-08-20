import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_favorite_prefs.dart';
import 'package:msx/msx_stocks/msx_mixin/msx_fav_stocks_listener_mixin.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_stocks/msx_util/msx_stocks_sort_util.dart';
import 'package:get/get.dart';

import 'package:msx/msx_stocks/msx_mixin/msx_stocks_symbol_listener_mixin.dart';

class MSXFavStocksListController extends GetxController with MSXFavStocksListenerMixin {
  static const String favStocksListUpdate = 'favStocksListUpdate';

  MSXFavStocksListController();

  /// 收藏股票列表数据
  List<MSXStocksMarketModel> listData = [];
  List<MSXStocksMarketModel> originListData = [];

  /// 数据加载状态
  bool inLoading = true;

  /// 排序方式
  MSXQuotaSortTypeEnum sortType = MSXQuotaSortTypeEnum.none;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      loadData();
    });
  }

  @override
  void onFavStockListChanged() {
    loadData();
  }

  @override
  void onClose() {
    super.onClose();
  }

  /// 加载收藏股票数据
  Future<void> loadData({bool isRefresh = false}) async {
    inLoading = true;

    try {
      if(stocksDataController.stockSymbolList.isEmpty) {
        inLoading = true;
      } else {
        if(isRefresh) {
          await favStockController.loadData();
        }
        originListData
          ..clear()
          ..addAll(favStockController.originListData);

        sortStocksList(sortType);

        if(listData.isEmpty && favStockController.top6StocksData.isEmpty){
          favStockController.getTop6StocksData();
          if(favStockController.top6StocksData.isEmpty){
            update([favStocksListUpdate]);
            return;
          }
        }

        inLoading = false;
      }
    } catch (e) {
      inLoading = true;
    }
    update([favStocksListUpdate]);
  }


  /// 排序股票列表
  void sortStocksList(MSXQuotaSortTypeEnum type) {
    sortType = type;
    final sortList = MSXStocksSortUtil.sortLists(type: type, sortList: originListData);
    listData
      ..clear()
      ..addAll(sortList);
    update([favStocksListUpdate]);
  }

  /// 检查股票是否已收藏
  bool isStockFavorited(String symbol) {
    return originListData.any((stock) => stock.symbol.symbol == symbol);
  }
}