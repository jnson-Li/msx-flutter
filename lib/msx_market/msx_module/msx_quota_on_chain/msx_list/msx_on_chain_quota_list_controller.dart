import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_data_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_chain_list_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_plate_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_debug.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:get/get.dart';

class MSXOnChainQuotaListController extends GetxController {
  static const String onChainQuotaListUpdate = 'onChainQuotaListUpdate';
  static const String onChainCurrentPlateUpdate = 'onChainCurrentPlateUpdate';
  static const String onChainIntervalUpdate = 'onChainIntervalUpdate';

  final MSXChainListModel chainModel;
  final String tag;

  MSXOnChainQuotaListController(
    this.chainModel, {
    this.tag = "chain_quota_normal",
  });

  /// 当前选中的榜单
  MSXChainPlateModel? currentLevelOnePlateModel;
  MSXChainPlateModel? currentLevelTwoPlateModel;
  MSXChainPlateModel? _currentPlateModel;

  int get intervalSelectedIndex {
    if (_currentPlateModel == null) {
      return 0;
    }
    return _currentPlateModel!.intervalSelectedIndex;
  }

  /// 所有支持选择的时间间隔
  List<String> get allSelectTimes {
    if (_currentPlateModel == null ||
        _currentPlateModel!.allSelectTimes.isNullOrEmpty) {
      return [];
    }
    return (_currentPlateModel!.allSelectTimes ?? "").split(',').toList();
  }

  /// 是否正在请求数据
  RxBool isWaiting = false.obs;

  String? convertUnit;

  /// 数据源列表
  List<MSXOnChainMarketModel> listData = [];

  /// 分页起始索引
  int pageNo = 1;

  /// 分页大小
  int pageSize = 20;

  /// 是否还有下一页数据
  bool hasNext = true;

  String orderBy = '';
  String orderType = '';

  /// 重复请求取消
  CancelToken? _cancelToken;

  @override
  void onInit() {
    favOnChainController.addListenerId(
      MSXFavOnChainController.onChainOptionalQuotaListUpdate,
      onOptionListUpdate,
    );

    initCurrentPlate();
    loadData(true);
    super.onInit();
  }

  @override
  void onClose() {
    favOnChainController.removeListenerId(
      MSXFavOnChainController.onChainOptionalQuotaListUpdate,
      onOptionListUpdate,
    );
    super.onClose();
  }

  /// 间隔时间切换
  void onIntervalChange(int index) {
    if (_currentPlateModel == null) {
      return;
    }
    _currentPlateModel!.intervalSelectedIndex = index;
    update([onChainIntervalUpdate]);
    loadData(true);
  }

  /// 自选状态监听，刷新列表页面
  void onOptionListUpdate() {
    update([onChainQuotaListUpdate]);
  }

  /// 排序方式
  MSXQuotaSortTypeEnum sortType = MSXQuotaSortTypeEnum.none;

  /// 设置初始选中榜单
  void initCurrentPlate() {
    onChainApiLog("[OnChainQuotaListController] 开始处理默认初始选中榜单，${chainModel.dispChainName}的榜单列表数据为：${chainModel.plateList?.map((e) => e.displayName).toList().join(",")}");
    MSXChainPlateModel? initPlateModel;
    if (chainModel.plateList != null && chainModel.plateList!.isNotEmpty) {
      int levelOneMatchIndex = chainModel.plateList!.indexWhere((e) {
        return e.plateId == chainModel.selectedPlateId;
      });
      MSXChainPlateModel initLevelOne = levelOneMatchIndex >= 0
          ? chainModel.plateList![levelOneMatchIndex]
          : chainModel.plateList!.first;
      if (initLevelOne.subPlateList != null && initLevelOne.subPlateList!.isNotEmpty) {
        int levelTwoMatchIndex = initLevelOne.subPlateList!.indexWhere((e) {
          return e.plateId == initLevelOne.selectedSubPlateId;
        });
        MSXChainPlateModel initLevelTwo = levelTwoMatchIndex >= 0
            ? initLevelOne.subPlateList![levelTwoMatchIndex]
            : initLevelOne.subPlateList!.first;
        initPlateModel = initLevelTwo;
        currentLevelOnePlateModel = initLevelOne;
        currentLevelTwoPlateModel = initLevelTwo;
        onChainApiLog("[OnChainQuotaListController] 默认选中为二级板块：${initPlateModel.symbol}");
      } else {
        initPlateModel = initLevelOne;
        currentLevelOnePlateModel = initLevelOne;
        onChainApiLog("[OnChainQuotaListController] 默认选中为一级板块：${initPlateModel.symbol}");
      }
    }
    _currentPlateModel = initPlateModel;
  }

  /// 榜单切换
  void onPlateChange(MSXChainPlateModel plateModel) {
    MSXOnChainTracker.trackButtonClick(
      'OnChain榜单切换',
      extraData: {
        'plate': plateModel.displayName,
      },
    );
    onChainApiLog("[OnChainQuotaListController] 榜单切换，操作的榜单为：${plateModel.symbol}");
    if (plateModel.isTopLevel == true) {
      if (currentLevelOnePlateModel?.plateId == plateModel.plateId) {
        onChainApiLog("[OnChainQuotaListController] 无效操作，重复选中一级榜单，榜单未改变");
        return;
      }
      onChainApiLog("[OnChainQuotaListController] 选中的是一级榜单");
      currentLevelOnePlateModel = plateModel;
      chainModel.selectedPlateId = plateModel.plateId;
      if (plateModel.subPlateList != null && plateModel.subPlateList!.isNotEmpty) {
        onChainApiLog("[OnChainQuotaListController] 当前一级榜单下有二级榜单，开始匹配选中的二级榜单");
        currentLevelTwoPlateModel = plateModel.subPlateList!.firstWhereOrNull((e) {
          return plateModel.selectedSubPlateId == e.plateId;
        });
        if (currentLevelTwoPlateModel == null) {
          currentLevelTwoPlateModel = plateModel.subPlateList!.first;
          onChainApiLog("[OnChainQuotaListController] 之前未选中过二级榜单，默认使用第一个作为当前选中的二级榜单，最终选中榜单为：{ID: ${currentLevelTwoPlateModel?.plateId}, Symbol: ${currentLevelTwoPlateModel?.symbol}}");
        } else {
          onChainApiLog("[OnChainQuotaListController] 之前选中过二级榜单，内存中保存的二级榜单为{ID: ${plateModel.selectedSubPlateId}}，最终选中榜单为：{ID: ${currentLevelTwoPlateModel?.plateId}, Symbol: ${currentLevelTwoPlateModel?.symbol}}");
        }
        _currentPlateModel = currentLevelTwoPlateModel;
      } else {
        _currentPlateModel = currentLevelOnePlateModel;
      }
    } else {
      if (currentLevelTwoPlateModel?.plateId == plateModel.plateId) {
        onChainApiLog("[OnChainQuotaListController] 无效操作，重复选中二级榜单，榜单未改变");
        return;
      }
      onChainApiLog("[OnChainQuotaListController] 选中的是二级榜单");
      currentLevelTwoPlateModel = plateModel;
      currentLevelOnePlateModel!.selectedSubPlateId = plateModel.plateId;
      _currentPlateModel = currentLevelTwoPlateModel;
      onChainApiLog("[OnChainQuotaListController] 最终选中榜单为：{ID: ${currentLevelTwoPlateModel?.plateId}, Symbol: ${currentLevelTwoPlateModel?.symbol}}");
    }
    update([onChainCurrentPlateUpdate]);
    loadData(true);
  }

  /// 请求数据源
  /// isRefresh: 是否清空旧数据，请求数据作为新的数据源
  /// bWaitingRefresh: 请求数据作为新的数据源时是否显示loading状态，下拉刷新 & 排序场景不显示loading
  Future<void> loadData(
    bool isRefresh, {
    bool bWaitingRefresh = true,
  }) async {
    if (_currentPlateModel == null) {
      onChainApiLog("[OnChainQuotaListController] 没有选中的榜单");
      return;
    }

    // 取消之前的请求
    if (_cancelToken != null) {
      _cancelToken!.cancel('新的请求被发起');
      onChainApiLog("[OnChainQuotaListController] 代币列表接口请求手动取消，有最新的请求");
    }
    _cancelToken = CancelToken();

    isWaiting.value = isRefresh && bWaitingRefresh;
    if (isRefresh) {
      pageNo = 1;
    } else {
      pageNo++;
    }
    Map<String, dynamic> map = {};
    map['pageNum'] = pageNo;
    map['pageSize'] = pageSize;
    map['chain'] = chainModel.chainName;
    map['type'] = _currentPlateModel!.symbol;
    int intervalIndex = _currentPlateModel!.intervalSelectedIndex;
    if (intervalIndex < allSelectTimes.length) {
      map['interval'] = allSelectTimes[intervalIndex];
    }
    sortType.generateOnChainParams(map);
    onChainApiLog("[OnChainQuotaListController] 请求代币列表，请求参数为：$map");
    MSXOnChainQuotaList? response = await MSXOnChainQuotaApi.getQuotaLists(map);
    if (isRefresh) {
      listData.clear();
    }
    if (response?.items?.isNotEmpty ?? false) {
      listData.addAll(
        MSXOnChainDataManager().mapToMarketList(response!.items ?? []),
      );
    }
    hasNext =
        (response?.pageNum ?? 0) * (response?.pageSize ?? 0) < (response?.total ?? 0);
    if (isRefresh && isWaiting.value) {
      isWaiting.value = false;
    }
    update([onChainQuotaListUpdate]);
  }
}
