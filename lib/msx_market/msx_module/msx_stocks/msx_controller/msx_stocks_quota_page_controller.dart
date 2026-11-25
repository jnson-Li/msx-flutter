import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';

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

      final List<MSXQuotaItemModel> tabList = [];

      // 添加自选tab到列表开头
      if (needFav) {
        tabList.add(MSXQuotaItemModel(
            name: favoritesName,
            id: 'stocks_favorites_tab'));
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
