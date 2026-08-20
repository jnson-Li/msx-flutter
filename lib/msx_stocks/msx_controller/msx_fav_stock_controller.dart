

import 'dart:async';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_favorite_prefs.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_stocks/msx_util/msx_stocks_sort_util.dart';
import 'package:get/get.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

MSXFavStockController get favStockController {
  if (Get.isRegistered<MSXFavStockController>()) {
    return Get.find();
  } else {
    return Get.put(MSXFavStockController(), permanent: true);
  }
}

class MSXFavStockController extends GetxController {
  static const String stockOptionalQuotaListUpdate = 'stockOptionalQuotaListUpdate';

  MSXFavStockController();

  List<MSXStocksMarketModel> listData = [];
  List<MSXStocksMarketModel> originListData = [];
  /// 自选接口本地都没有的时候，取前6个股票作为默认自选供选择
  List<MSXStocksMarketModel> top6StocksData = [];

  List<bool> selectedList = [];
  /// api数据请求节流标记
  bool inLoading = false;

  /// 是否正在等待数据，在数据到达之前显示骨架
  bool isWaiting = true;

  /// 排序方式
  MSXQuotaSortTypeEnum sortType = MSXQuotaSortTypeEnum.none;

  StreamSubscription? _loginEventSubscription;
  StreamSubscription? _appTabSubscription;

  MSXStocksDataController _stocksDataController = stocksDataController;

  @override
  void onInit() {
    // 用户登录状态
    _loginEventSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      loadData();
    });
    _appTabSubscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      //进入首页和行情页刷新自选数据
      if (event.index == 0 || event.index == 1) {
        loadData();
      }
    });
    super.onInit();
  }
  @override
  void onClose() {
    super.onClose();

    _loginEventSubscription?.cancel();
    _appTabSubscription?.cancel();
  }

  Future<void> loadData() async {
    if (inLoading) {
      return;
    }
    inLoading = true;

    List<String> result;
    if (MSXUserInfoManager().isLogin()) {
      result = await MSXStocksApi.getSymbolStar();
    } else {
      result = await MSXStocksFavoritePrefs.getSymbolOptional();
    }
    originListData.forEach((e) {
      e.isFavorite.value = false;
    });

    originListData.clear();
    // _stocksDataController.resetFavStatus();
    result.forEach((symbolCode) {
      MSXStocksMarketModel market = _stocksDataController.getMarketModel(symbolCode);
      if (market.symbol.symbol?.isNotEmpty == true) {
        market.isFavorite.value = true;
        originListData.add(market);
      }
    });

    listData
      ..clear()
      ..addAll(originListData);
    if (listData.isEmpty && top6StocksData.isEmpty) {
      getTop6StocksData();
    }
    inLoading = false;
    isWaiting = false;

    update([stockOptionalQuotaListUpdate]);
  }

  /// 批量添加自选
  Future patchAddFavorite(List<String> addToOptionalSymbolList) async {
    if (addToOptionalSymbolList.isNotEmpty) {
      if (MSXUserInfoManager().isLogin()) {
        await MSXStocksApi.editFavSymbolList(addToOptionalSymbolList);
      } else {
        MSXStocksFavoritePrefs.updateStockOptionalLists(addToOptionalSymbolList);
      }
    }
  }

  /// 加入收藏/取消收藏，未登录时加入本地缓存，登录状态时请求接口
  /// addFavorite: true -> 存储 ; false -> 移除
  Future setOptional(
      BuildContext context,
      String symbol,
      bool addFavorite,
      ) async {
    MSXStocksMarketModel market = stocksDataController.getMarketModel(symbol);

    market.isFavorite.value = addFavorite;
    if (!addFavorite) {
      listData.remove(market);
      originListData.remove(market);
    } else {
      listData.add(market);
      originListData.add(market);
    }
    update([stockOptionalQuotaListUpdate]);
    if (MSXUserInfoManager().isLogin()) {
      if (addFavorite) {
        await MSXStocksApi.addSymbolStar(symbol: symbol);
      } else {
        await MSXStocksApi.deleteSymbolStar(symbol: symbol);
      }
    } else {
       MSXStocksFavoritePrefs.setSymbolOptional(
        symbol,
        addFavorite,
      );
    }
    if (addFavorite) {
      XCMToast.success(context.l10n().collect_success);
    } else {
      XCMToast.success(context.l10n().cancel_collect_success);
    }
    loadData();
  }

  ///单条数据置顶功能
  Future setSingleDataTop(
      String symbol,
      ) async {
    MSXStocksMarketModel? market = stocksDataController.getMarketModel(symbol);

    originListData.remove(market);
    originListData.insert(0, market);
    listData.remove(market);
    listData.insert(0, market);
    if (MSXUserInfoManager().isLogin()) {
      if (originListData.isNotEmpty) {
        List<String> data = originListData.map((e) => e.symbol.symbol ?? '').toList();
        await MSXStocksApi.editFavSymbolList(data);
      }
    } else {
      await MSXStocksFavoritePrefs.setSingleDataTop(symbol,);
    }
    loadData();
    update([stockOptionalQuotaListUpdate]);
  }

  ///对传入的数据列表进行对应的排序,sortDefault:对默认列表是否进行权重排序
  Future<void> sortLists(MSXQuotaSortTypeEnum type) async {
    sortType = type;
    listData = await MSXStocksSortUtil.sortLists(type: type, sortList: originListData);
    update([stockOptionalQuotaListUpdate]);
  }

  /// 获取前6条股票数据作为默认自选
  void getTop6StocksData() {
    top6StocksData.clear();
    
    // displayWeight降序排序，然后取前6个
    final sortedSymbols = _stocksDataController.stockSymbolList
        .where((symbol) => symbol.symbol?.isNotEmpty == true)
        .toList()
        ..sort((a, b) => (b.displayWeight ?? 0).compareTo(a.displayWeight ?? 0));
    
    final symbolsToTake = sortedSymbols.take(6);

    for (var symbolData in symbolsToTake) {
      MSXStocksMarketModel stocksMarketModel = _stocksDataController.getMarketModel(symbolData.symbol!);
      top6StocksData.add(stocksMarketModel);
    }
    selectedList =
        List.generate(top6StocksData.length, (index) => true);
  }
}
//自选
extension MSXAction on MSXFavStockController{
  Future<void> addToFavorite() async {
    // 根据selectedList筛选被选中的股票symbol
    List<String> selectedSymbols = [];
    for (int i = 0; i < top6StocksData.length; i++) {
      if (i < selectedList.length && selectedList[i]) {
        String? symbol = top6StocksData[i].symbol.symbol;
        if (symbol != null && symbol.isNotEmpty) {
          selectedSymbols.add(symbol);
        }
      }
    }
    await patchAddFavorite(selectedSymbols);
    loadData();//重新加载刷新数据
  }
}