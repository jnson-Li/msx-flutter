import 'dart:async';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_data_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_fav_recommend_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_option_cache_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';

import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_quota_prefs.dart';

MSXFavOnChainController get favOnChainController {
  if (Get.isRegistered<MSXFavOnChainController>()) {
    return Get.find<MSXFavOnChainController>();
  } else {
    return Get.put(MSXFavOnChainController(), permanent: true);
  }
}

class MSXFavOnChainController extends GetxController {
  static const String onChainOptionalQuotaListUpdate =
      'onChainOptionalQuotaListUpdate';
  static const String multiAddButtonStatusUpdate =
      'multiAddButtonStatusUpdate';

  MSXFavOnChainController();

  List<MSXOnChainMarketModel> listData = [];
  List<MSXOnChainMarketModel> originListData = [];
  final Map<String, MSXOnChainMarketModel> _optionMap = {};
  /// 批量添加列表
  List<MSXOnChainMarketModel> addToOptionalSymbolList = [];

  /// 批量添加列表备份数据，当删除最后一个自选时立即展示此份数据
  final List<MSXOnChainMarketModel> _addToOptionalSymbolListBackup = [];

  /// api数据请求节流标记
  bool inLoading = false;

  /// 是否正在等待数据，在数据到达之前显示骨架
  bool isWaiting = true;

  /// 排序方式
  MSXQuotaSortTypeEnum sortType = MSXQuotaSortTypeEnum.none;

  /// 收藏是否为空
  bool isOptionalEmpty = true;

  /// 事件监听
  StreamSubscription? _loginEventSubscription;
  StreamSubscription? _loadFavDataSubscription;

  @override
  void onInit() {
    // 用户登录状态
    _loginEventSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      loadDatas();
    });
    // app底部tab切换事件监听
    _loadFavDataSubscription = eventBus.on<MSXOnChainFavLoadEvent>().listen((event) {
      loadDatas();
    });

    loadDatas();
    super.onInit();
  }

  @override
  void onClose() {
    super.onClose();

    _loginEventSubscription?.cancel();
    _loadFavDataSubscription?.cancel();
  }

  /// 更新一键添加的按钮状态，没有选中的代币时按钮置灰
  void updateMultiAddButtonStatus() {
    update([multiAddButtonStatusUpdate]);
  }

  ///判断币对是否已收藏，返回true为已收藏
  bool checkOptionStatus(String address) {
    return _optionMap[address]?.isFavorite.value ?? false;
  }

  Future<void> loadDatas() async {
    favApiLog("[FavOnChain] 获取自选数据，开始");
    if (inLoading) {
      favApiLog("[FavOnChain] 获取自选数据，重复请求");
      return;
    }
    inLoading = true;

    originListData.clear();
    if (MSXUserInfoManager().isLogin()) {
      Map<String, dynamic> map = {};
      map['chain'] = 'all';
      sortType.generateOnChainParams(map);

      List<MSXOnChainQuotaModel>? result =
          await MSXOnChainQuotaApi.getOptionalQuotaLists(map);
      favApiLog("[FavOnChain] 用户已登录，从接口获取自选数据，result：${result?.map((e) => "${e.symbol}: ${e.contractAddress}").toList().join(', ')}");
      if (result?.isNotEmpty ?? false) {
        originListData.addAll(MSXOnChainDataManager()
            .mapToMarketList(result!, isFavorite: true));
      }
    } else {
      // 1. 从本地取出未登录状态下的自选代币数据
      List<MSXOptionalSymbolCacheModel> cacheList = MSXOnChainQuotaPrefs.getOptionalSymbol();
      favApiLog("[FavOnChain] 未登录，从本地获取自选数据，result：${cacheList.map((e) => "${e.symbol}: ${e.address}").toList().join(', ')}");

      // // 2. 通过代币的网络、地址、代币名称（可选），获取代币最新的数据
      // List<Map<String, dynamic>> tokens = [];
      // cacheList.forEach((e) {
      //   Map<String, dynamic> token = e.toJson();
      //   tokens.add(token);
      // });
      // List<MSXOnChainQuotaModel>? result = await MSXOnChainQuotaApi.getBatchQuotaLists(
      //   params: {"tokens": tokens},
      // );
      // if (result != null && result.isNotEmpty) {
      //   favApiLog("[FavOnChain] 未登录，通过本地自选数据获取最新的代币信息，result：${result.map((e) => "${e.symbol}: ${e.contractAddress}").toList().join(', ')}");
      //   originListData.addAll(MSXOnChainDataManager()
      //       .mapToMarketList(result, isFavorite: true));
      // }

      // 2. 通过代币的网络、地址、代币名称（可选），分批获取代币最新的数据，接口端批处理最多条数为50
      if (cacheList.isNotEmpty) {
        // 2.1 将缓存数据转换为token列表
        List<Map<String, dynamic>> tokens = cacheList.map((e) => e.toJson()).toList();
        // 2.2 分批处理，每批最多50条数据
        const int batchSize = 30;
        List<MSXOnChainQuotaModel> allResults = [];
        for (int i = 0; i < tokens.length; i += batchSize) {
          int end = i + batchSize;
          if (end > tokens.length) {
            end = tokens.length;
          }
          List<Map<String, dynamic>> batchTokens = tokens.sublist(i, end);
          favApiLog("[FavOnChain] 处理批次 ${(i ~/ batchSize) + 1}/${(tokens.length / batchSize).ceil()}，数据量：${batchTokens.length}");
          List<MSXOnChainQuotaModel>? batchResult = await MSXOnChainQuotaApi.getBatchQuotaLists(
            params: {"tokens": batchTokens},
          );
          if (batchResult != null && batchResult.isNotEmpty) {
            allResults.addAll(batchResult);
            favApiLog("[FavOnChain] 批次 ${(i ~/ batchSize) + 1} 成功获取 ${batchResult.length} 条数据");
          } else {
            favApiLog("[FavOnChain] 批次 ${(i ~/ batchSize) + 1} 获取数据为空或失败");
          }
          // 2.3 添加短暂延迟避免请求过于频繁
          if (end < tokens.length) {
            await Future.delayed(const Duration(milliseconds: 100));
          }
        }
        if (allResults.isNotEmpty) {
          favApiLog("[FavOnChain] 未登录，通过本地自选数据获取最新的代币信息，总计：${allResults.length} 条，result：${allResults.map((e) => "${e.symbol}: ${e.contractAddress}").toList().join(', ')}");
          originListData.addAll(MSXOnChainDataManager()
              .mapToMarketList(allResults, isFavorite: true));
        } else {
          favApiLog("[FavOnChain] 所有批次请求均未获取到有效数据");
        }
      }
    }
    favApiLog("[FavOnChain] 获取自选数据，结束，已添加的自选代币数量为：${originListData.length}");

    /// 自选为空，请求默认推荐的代币列表
    if (originListData.isEmpty) {
      favApiLog("[FavOnChain] 开始请求默认推荐的自选代币信息");
      isOptionalEmpty = true;
      List<MSXOnChainFavRecommendModel> result = await MSXOnChainQuotaApi.getOptionRecommend();
      List<MSXOnChainQuotaModel> wrapperRes = result.map((e) {
        return e.toQuotaModel();
      }).toList();
      if (wrapperRes.isNotEmpty) {
        originListData.addAll(MSXOnChainDataManager().mapToMarketList(
          wrapperRes,
          isFavorite: false,
        ));
      }
      addToOptionalSymbolList.clear();
      addToOptionalSymbolList.addAll(originListData);
      _addToOptionalSymbolListBackup.clear();
      _addToOptionalSymbolListBackup.addAll(originListData);
      _optionMap.clear();
      for (var e in originListData) {
        _optionMap[e.symbol.contractAddress ?? ''] = e;
      }
      favApiLog("[FavOnChain] 推荐的自选代币：${originListData.map((e) => "\n${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(', ')}");
    } else {
      isOptionalEmpty = false;
      _optionMap.clear();
      for (var e in originListData) {
        e.isFavorite.value = true;
        _optionMap[e.symbol.contractAddress ?? ''] = e;
      }
      favApiLog("[FavOnChain] 已添加的自选代币：${originListData.map((e) => "\n${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(', ')}");
    }
    isWaiting = false;

    listData.clear();
    listData.addAll(originListData);

    inLoading = false;

    update([onChainOptionalQuotaListUpdate]);
  }

  /// 跳转到链上行情一级板块All页面
  void gotoOnChainAllTab() {
    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: "onChain", secondTab: "all"),
      sticky: true,
    );
  }

  /// 批量添加自选
  void mutiAddFavorite() async {
    MSXLoading.show();
    try {
      if (addToOptionalSymbolList.isNotEmpty) {
        if (MSXUserInfoManager().isLogin()) {
          favLog("[FavOnChain] 已登录，调用api批量添加：${addToOptionalSymbolList.map((e) => "${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(", ")}");
          List<Map<String, dynamic>> symbols = [];
          for (var e in addToOptionalSymbolList) {
            Map<String, dynamic> map = {};
            map['chain'] = e.symbol.chain;
            map['address'] = e.symbol.contractAddress;
            map['symbol'] = e.symbol.symbol;
            symbols.add(map);
          }
          Map<String, dynamic> params = {'items': symbols};
          await MSXOnChainQuotaApi.addOptionList(params);
        } else {
          favLog("[FavOnChain] 未登录，调用api批量添加：${addToOptionalSymbolList.map((e) => "${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(", ")}");
          List<MSXOptionalSymbolCacheModel> symbolList = [];
          for (var e in addToOptionalSymbolList) {
            symbolList.add(MSXOptionalSymbolCacheModel.fromQuotaModel(e.symbol));
          }
           MSXOnChainQuotaPrefs.updateOptionalList(symbolList);
        }
        await loadDatas();
      } else {
        favLog("[FavOnChain] 待批量添加的代币为空");
      }
    } finally {
      MSXLoading.dismiss();
    }
  }

  /// 设置
  Future setOptionalBySymbol(
    MSXOnChainQuotaModel data,
    bool addFavorite,
  ) async {
    MSXOnChainMarketModel? market = _optionMap[data.contractAddress ?? ''];
    if (market != null) {
      setOptional(market, addFavorite);
    } else if (addFavorite) {
      MSXOnChainMarketModel option = MSXOnChainDataManager().mapToMarket(
        data,
      );
      _optionMap[data.contractAddress ?? ''] = option;
      setOptional(option, true);
    }
  }

  /// 加入收藏/取消收藏，未登录时加入本地缓存，登录状态时请求接口
  /// addFavorite: true -> 存储 ; false -> 移除
  Future setOptional(
    MSXOnChainMarketModel data,
    bool addFavorite,
  ) async {
    if (!addFavorite) {
      favLog("[FavOnChain] 取消自选操作：${data.symbol.symbol}: ${data.symbol.contractAddress}");
      data.isFavorite.value = false;
      listData.remove(data);
      originListData.remove(data);
    } else {
      favLog("[FavOnChain] 添加自选操作：${data.symbol.symbol}: ${data.symbol.contractAddress}");
      data.isFavorite.value = true;
      listData.add(data);
      originListData.add(data);
    }
    favLog("[FavOnChain] 操作后页面上展示的列表数据：${listData.map((e) => "\n${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(', ')}");
    // 删除最后一个自选代币时，看是否有备份的推荐代币列表
    // 有备份：直接使用备份数据刷新页面
    // 没有备份：接口请求
    bool shouldLoadRecommend = false;
    if (listData.isEmpty) {
      if (_addToOptionalSymbolListBackup.isNotEmpty) {
        favLog("[FavOnChain] 取消最后一个自选，请求过推荐自选的代币列表，使用内存中的推荐列表回显页面");
        isOptionalEmpty = true;
        addToOptionalSymbolList.clear();
        addToOptionalSymbolList.addAll(_addToOptionalSymbolListBackup);
        listData.addAll(_addToOptionalSymbolListBackup);
      } else {
        favLog("[FavOnChain] 取消最后一个自选，没有请求过推荐自选的代币列表");
        isWaiting = true;
        shouldLoadRecommend = true;
      }
    }
    update([onChainOptionalQuotaListUpdate]);
    if (MSXUserInfoManager().isLogin()) {
      Map<String, dynamic> map = {};
      map['chain'] = data.symbol.chain;
      map['address'] = data.symbol.contractAddress;
      await MSXOnChainQuotaApi.editOptionalQuota(map);
    } else {
      await MSXOnChainQuotaPrefs.setOptionalSymbol(
        MSXOptionalSymbolCacheModel.fromQuotaModel(data.symbol),
        addFavorite: addFavorite,
      );
    }
    // 删除最后一个自选代币并且没有备份时，等删除接口完成后需要请求新的推荐数据
    if (shouldLoadRecommend) {
      await loadDatas();
    }
  }

  /// 单条数据置顶功能
  Future setSingleDataTop(
    MSXOnChainMarketModel data,
  ) async {
    originListData.remove(data);
    originListData.insert(0, data);
    if (MSXUserInfoManager().isLogin()) {
      if (originListData.isNotEmpty) {
        List<dynamic> data = [];
        for (var e in originListData) {
          Map<String, dynamic> map = {};
          map['chain'] = e.symbol.chain;
          map['address'] = e.symbol.contractAddress;

          data.add(map);
        }
        Map<String, dynamic> params = {'items': data};
        await MSXOnChainQuotaApi.editOptionalQuotaLists(params);
      }
    } else {
       MSXOnChainQuotaPrefs.setSingleDataTopping(
        MSXOptionalSymbolCacheModel.fromQuotaModel(data.symbol),
      );
    }
    // loadDatas();
  }

  ///对传入的数据列表进行对应的排序,sortDefault:对默认列表是否进行权重排序
  Future<void> sortLists(MSXQuotaSortTypeEnum type) async {
    switch (type) {
      case MSXQuotaSortTypeEnum.none:
        listData.clear();
        listData.addAll(originListData);
        break;
      case MSXQuotaSortTypeEnum.nameUp:
        listData.sort((i, j) {
          MSXOnChainQuotaModel a = i.symbol;
          MSXOnChainQuotaModel b = j.symbol;

          if (a.symbol == null && b.symbol == null) {
            return 0;
          } else if (a.symbol == null) {
            return 1;
          } else if (b.symbol == null) {
            return -1;
          } else {
            return a.symbol!.compareTo(b.symbol!);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.volUp:
        listData.sort((i, j) {
          double? aTradingVolume =
              i.ticker.value?.originVol ?? i.symbol.tradingVolume;
          double? bTradingVolume =
              j.ticker.value?.originVol ?? j.symbol.tradingVolume;

          if (aTradingVolume == null && bTradingVolume == null) {
            return 0;
          } else if (aTradingVolume == null) {
            return 1;
          } else if (bTradingVolume == null) {
            return -1;
          } else {
            return aTradingVolume.compareTo(bTradingVolume);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.lastUp:
        listData.sort((i, j) {
          double? aPrice =
              i.ticker.value?.originPrice ?? i.symbol.latestPriceInUsdF;
          double? bPrice =
              j.ticker.value?.originPrice ?? j.symbol.latestPriceInUsdF;

          if (aPrice == null && bPrice == null) {
            return 0;
          } else if (aPrice == null) {
            return 1;
          } else if (bPrice == null) {
            return -1;
          } else {
            return aPrice.compareTo(bPrice);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.crUp:
        listData.sort((i, j) {
          double? aPriceChange =
              i.ticker.value?.priceChange ?? i.symbol.priceChange;
          double? bPriceChange =
              j.ticker.value?.priceChange ?? j.symbol.priceChange;

          if (aPriceChange == null && bPriceChange == null) {
            return 0;
          } else if (aPriceChange == null) {
            return 1;
          } else if (bPriceChange == null) {
            return -1;
          } else {
            return aPriceChange.compareTo(bPriceChange);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.nameDown:
        listData.sort((i, j) {
          MSXOnChainQuotaModel a = i.symbol;
          MSXOnChainQuotaModel b = j.symbol;
          if (a.symbol == null && b.symbol == null) {
            return 0;
          } else if (a.symbol == null) {
            return 1;
          } else if (b.symbol == null) {
            return -1;
          } else {
            return b.symbol!.compareTo(a.symbol!);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.volDown:
        listData.sort((i, j) {
          double? aTradingVolume =
              i.ticker.value?.originVol ?? i.symbol.tradingVolume;
          double? bTradingVolume =
              j.ticker.value?.originVol ?? j.symbol.tradingVolume;

          if (aTradingVolume == null && bTradingVolume == null) {
            return 0;
          } else if (aTradingVolume == null) {
            return 1;
          } else if (bTradingVolume == null) {
            return -1;
          } else {
            return bTradingVolume.compareTo(aTradingVolume);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.lastDown:
        listData.sort((i, j) {
          double? aPrice =
              i.ticker.value?.originPrice ?? i.symbol.latestPriceInUsdF;
          double? bPrice =
              j.ticker.value?.originPrice ?? j.symbol.latestPriceInUsdF;

          if (aPrice == null && bPrice == null) {
            return 0;
          } else if (aPrice == null) {
            return 1;
          } else if (bPrice == null) {
            return -1;
          } else {
            return bPrice.compareTo(aPrice);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.crDown:
        listData.sort((i, j) {
          double? aPriceChange =
              i.ticker.value?.priceChange ?? i.symbol.priceChange;
          double? bPriceChange =
              j.ticker.value?.priceChange ?? j.symbol.priceChange;

          if (aPriceChange == null && bPriceChange == null) {
            return 0;
          } else if (aPriceChange == null) {
            return 1;
          } else if (bPriceChange == null) {
            return -1;
          } else {
            return bPriceChange.compareTo(aPriceChange);
          }
        });
        break;
    }
    update([onChainOptionalQuotaListUpdate]);
  }
}
