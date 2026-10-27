import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';

import 'package:msx/msx_market/msx_module/msx_stocks/msx_model/msx_stocks_plate.dart';

/// 股票行情页面Controller - 负责WebSocket数据管理和分发
class MSXStocksQuotaPageController extends GetxController {
  final RxList<MSXQuotaItemModel> tabs = <MSXQuotaItemModel>[].obs;

  /// 是否已完成初始数据加载
  final RxBool isInitialDataLoaded = false.obs;

  /// 当前选中的Tab索引与对象
  final RxInt currentTabIndex = 0.obs;
  final Rxn<MSXQuotaItemModel> currentTab = Rxn<MSXQuotaItemModel>();

  /// 侧滑栏需要自选
  bool needFav = false;

  /// 重试配置
  final int _maxRetryCount = 3;
  final Duration _retryDelay = const Duration(seconds: 3);

  /// 防止并发加载的标志
  bool _isLoading = false;

  MSXStocksQuotaPageController();

  @override
  void onInit() {
    super.onInit();
    Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      // Check if mobile or wifi connection is available
      if (results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi)) {
        final navigatorContext = Global.navigatorKey.currentState?.context;
        if (navigatorContext != null && navigatorContext.mounted) {
          loadInitialData(navigatorContext);
        }
      }
    });
    // Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
    //   if (result == ConnectivityResult.mobile ||
    //       result == ConnectivityResult.wifi) {
    //     final navigatorContext = Global.navigatorKey.currentState?.context;
    //     loadInitialData(navigatorContext!);
    //   }
    // });
  }


  /// 带重试机制的获取股票分区列表
  Future<List<MSXStocksPlate>> _getStocksPlateListWithRetry(
      {int retryCount = 0}) async {
    try {
      return await MSXStocksApi.getStocksPlateList();
    } catch (e) {
      if (retryCount < _maxRetryCount - 1) {
        await Future.delayed(_retryDelay);
        return await _getStocksPlateListWithRetry(retryCount: retryCount + 1);
      } else {
        rethrow;
      }
    }
  }

  /// 加载初始数据（带并发控制）
  Future<void> loadInitialData(BuildContext context) async {
    if (_isLoading) {
      return;
    }
    final favoritesName = context.l10n().futures_favorites;

    // 设置加载状态
    _isLoading = true;

    try {
      isInitialDataLoaded.value = false;

      // 获取股票分区列表
      List<MSXStocksPlate> plateList = await _getStocksPlateListWithRetry();
      final List<MSXQuotaItemModel> tabList = [];

      // 添加自选tab到列表开头
      if (needFav) {
        tabList.add(MSXQuotaItemModel(
            name: favoritesName,
            id: 'stocks_favorites_tab'));
      }

      for (var element in plateList) {
        tabList.add(
            MSXQuotaItemModel(name: element.plate, id: element.id.toString()));
      }

      tabs.clear();
      tabs.addAll(tabList);
      spotApiLog('[MSXStocksQuotaPage] tabs 最终数量: ${tabs.length}');
      isInitialDataLoaded.value = true;
      update();
    } catch (e, stackTrace) {
      logger.e('股票行情页初始数据加载失败', error: e, stackTrace: stackTrace);
    } finally {
      _isLoading = false;
    }
  }
}
