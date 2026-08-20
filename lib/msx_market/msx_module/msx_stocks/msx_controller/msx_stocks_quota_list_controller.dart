import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_mixin/msx_fav_stocks_listener_mixin.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_stocks/msx_util/msx_stocks_sort_util.dart';

/// 股票行情列表Controller
class MSXStocksQuotaListController extends GetxController
    with MSXFavStocksListenerMixin {
  static const String stocksquotaListUpdate = 'stocksQuotaListUpdate';

  /// 构造函数参数
  final MSXQuotaItemModel tabBean;
  final MSXBizType bizType;
  final bool isPopup;
  final int index;

  MSXStocksQuotaListController({
    required this.tabBean,
    required this.index,
    this.bizType = MSXBizType.stock,
    this.isPopup = false,
  });

  /// 数据源（使用普通List，由显式的 update(id) 控制刷新）
  final List<MSXStocksMarketModel> listData = <MSXStocksMarketModel>[];

  /// 保存初始顺序的数据
  List<MSXStocksMarketModel> _originalOrderData = [];

  /// 状态管理
  RxBool isLoading = true.obs;
  final RxBool isRefreshing = false.obs;

  /// 排序方式
  final Rx<MSXQuotaSortTypeEnum> sortType = MSXQuotaSortTypeEnum.none.obs;

  /// Repository
  late RefreshController refreshController;

  /// 事件监听
  StreamSubscription<MSXQuotaEvent>? _quotaEventSubscription;
  StreamSubscription<MSXCollectEvent>? _collectEventSubscription;

  @override
  void onInit() {
    super.onInit();
    _initRepositories();
    _loadInitialData();
  }

  @override
  void onClose() {
    _cleanupResources();
    super.onClose();
  }

  void _initRepositories() {
    refreshController = RefreshController();
  }

  /// 加载初始数据
  void _loadInitialData() {
    refreshData();
  }

  @override
  void onFavStockListChanged() {
    if (tabBean.id == 'stocks_favorites_tab' || listData.isEmpty) {
      refreshData();
    }
  }

  /// 刷新数据
  Future<void> refreshData({bool isRefresh = false}) async {
    if (stocksDataController.stockSymbolList.isEmpty) {
      isRefreshing.value = false;
      isLoading.value = true;
      return;
    }

    try {
      isRefreshing.value = true;
      if (isRefresh) {
        if (tabBean.id == 'stocks_favorites_tab') {
          await favStockController.loadData();
        } else {
          await stocksDataController.updateStockSymbolList();
        }
      }
      _originalOrderData.clear();

      List<MSXStocksMarketModel> resultList = [];
      List<MSXStocksMarketModel> allMarketModels = [];

      if (tabBean.id == 'stocks_favorites_tab') {
        resultList = List.from(favStockController.listData);
        _originalOrderData.addAll(resultList);
      } else {
        // hk  us
        for (var e in stocksDataController.stockSymbolList) {
          if (e.symbol?.isNotEmpty == true) {
            MSXStocksMarketModel stocksMarketModel =
                stocksDataController.getMarketModel(e.symbol!);
            allMarketModels.add(stocksMarketModel);
          }
        }
        // 筛选对应分区的数据
        resultList = allMarketModels.filter((element) {
          return element.symbol.plates?.contains(tabBean.id!.toInt()) == true;
        }).toList();
        _originalOrderData.addAll(resultList);
      }

      // 应用排序
      final sortList =
          MSXStocksSortUtil.sortLists(type: sortType.value, sortList: _originalOrderData);

      listData
        ..clear()
        ..addAll(sortList);

      // 标记加载完成
      isLoading.value = false;
      refreshController.refreshCompleted();
      update([stocksquotaListUpdate]);
    } catch (e) {
      spotError('[StocksQuotaList] refreshData 异常', error: e);
      isLoading.value = false;
      refreshController.refreshFailed();
    } finally {
      isLoading.value = false;
      isRefreshing.value = false;
    }
  }

  /// 排序数据
  void sortData(MSXQuotaSortTypeEnum newSortType) {
    if (sortType.value == newSortType) {
      return;
    }

    spotApiLog('[StocksQuotaList] 开始排序 - 排序方式: ${newSortType.name}');
    sortType.value = newSortType;

    if (listData.isNotEmpty) {
      List<MSXStocksMarketModel> dataToSort = [];

      final sortList =
          MSXStocksSortUtil.sortLists(type: newSortType, sortList: _originalOrderData);
      listData
        ..clear()
        ..addAll(sortList);
      update([stocksquotaListUpdate]);
    }
  }

  /// 修改自选状态
  Future<void> changeOptional(BuildContext context, String symbol, {int type = 0}) async {
    favStockController.setOptional(context, symbol, type == 0);
  }

  /// 批量添加自选
  Future<void> add2SpotOptional(List<String> symbols) async {
    favStockController.patchAddFavorite(symbols);
  }

  /// 清理资源
  void _cleanupResources() {
    _quotaEventSubscription?.cancel();
    _collectEventSubscription?.cancel();
    refreshController.dispose();
  }
}
