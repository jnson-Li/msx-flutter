import 'dart:async';
import 'package:msx/msx_apis/web_socket/on_chain_web_socket_manager.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_chain_list_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_plate_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_debug.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';

class MSXOnChainDataManager {
  static final MSXOnChainDataManager _manager = MSXOnChainDataManager._internal();

  factory MSXOnChainDataManager() {
    return _manager;
  }

  MSXOnChainDataManager._internal() {
   // OnChainPublicWsManager().addListener(this);
    timeZoneSettingController.timezoneRx.listen((value) {
      if (_lastTopicList.isNotEmpty) {
        subscribeTickers();
      }
    });
  }

  Map<String, MSXOnChainMarketModel> _marketMap = {};

  List<MSXOnChainTickerModel> _cacheList = [];

  List<OnChainPublicTopic> _lastTopicList = [];

  /// 接口返回的链配置数据，未经过业务逻辑的加工处理
  List<MSXChainListModel> _chainList = [];

  /// 接口返回的榜单配置数据，未经过业务逻辑的加工处理
  List<MSXChainPlateModel> _plateList = [];

  Timer? _updateTimer;

  MSXOnChainMarketModel _createMarketModel(MSXOnChainQuotaModel symbol,
      {bool isFavorite = false}) {
    if (_marketMap[symbol.contractAddress] != null) {
      final memery = _marketMap[symbol.contractAddress]!;
      memery.symbol = symbol;
      return memery;
    } else {
      MSXOnChainMarketModel market = MSXOnChainMarketModel(symbol);
      market.isFavorite.value = isFavorite;
      _marketMap[symbol.contractAddress ?? ''] = market;

      return market;
    }
  }

  MSXOnChainMarketModel mapToMarket(MSXOnChainQuotaModel symbol, {bool isFavorite = false}) {
    MSXOnChainMarketModel result = _createMarketModel(symbol);
    subscribeTickers();

    return result;
  }

  List<MSXOnChainMarketModel> mapToMarketList(List<MSXOnChainQuotaModel> symbolList,
      {bool isFavorite = false}) {
    List<MSXOnChainMarketModel> result = symbolList
        .map((e) => _createMarketModel(e, isFavorite: isFavorite))
        .toList();

    subscribeTickers();

    return result;
  }

  void subscribeTickers() {
    if (_marketMap.isNotEmpty) {
      unsubscribeTickers();

      List<OnChainPublicTopic> topicList = _marketMap.values
          .map((e) => OnChainPublicTopic(OnChainPublicEvent.market,
              args: [e.symbol.contractAddress ?? '', timeZoneSettingController.timezone]))
          .toList();

      _lastTopicList.clear();
      _lastTopicList.addAll(topicList);

      MSXOnChainTracker.trackUserWebSocketEvent(
        topic: 'OnChain订阅market',
        extraData: {
          'address': '批量操作，暂不记录',
          'timezone': timeZoneSettingController.timezone,
        },
      );
      //OnChainPublicWsManager().addChannels(topicList);
      _updateTimer = Timer.periodic(Duration(seconds: 3), (int) {
        _synCache();
      });
    }
  }

  void unsubscribeTickers() {
    if (_lastTopicList.isNotEmpty) {
      MSXOnChainTracker.trackUserWebSocketEvent(
        topic: 'OnChain取消订阅market',
        extraData: {
          'address': '批量操作，暂不记录',
          'timezone': timeZoneSettingController.timezone,
        },
      );
      //OnChainPublicWsManager().removeChannels(_lastTopicList);
      _lastTopicList.clear();
    }
    _updateTimer?.cancel();
    _updateTimer = null;
  }
  //
  // @override
  // void didReceiveMarketData(
  //     OnChainPublicWsManager manager, MSXOnChainTickerModel data) {
  //   _cacheList.add(data);
  // }

  void _synCache() {
    if (_cacheList.isNotEmpty) {
      _cacheList.forEach(
        (e) {
          MSXOnChainMarketModel? market = _marketMap[e.address ?? ''];
          if (market != null) {
            market.ticker.value = e;
          }
        },
      );
      _cacheList.clear();
    }
  }

  MSXOnChainMarketModel? getMarketModel(String address) {
    return _marketMap[address];
  }

  /// 获取链列表数据
  Future<List<MSXChainListModel>> getChainList() async {
    try {
      onChainApiLog("[OnChainQuotaDataManager] 获取chain配置数据");
      if (_chainList.isNotEmpty) {
        onChainApiLog("[OnChainQuotaDataManager] chain配置数据已缓存：${_chainList.map((e) => e.chainName).toList().join(', ')}");
        return _chainList;
      }
      onChainApiLog("[OnChainQuotaDataManager] 发起chain配置数据api请求");
      List<MSXChainListModel>? result = await MSXOnChainQuotaApi.getChainList();
      onChainApiLog("[OnChainQuotaDataManager] chain配置数据api请求返回结果：${result?.map((e) => e.chainName).toList().join(', ')}");
      if (result?.isNotEmpty ?? false) {
        _chainList.clear();
        _chainList.addAll(result!);
      }
      return _chainList;
    } catch(e) {
      return _chainList;
    }
  }

  /// 获取榜单列表数据
  Future<List<MSXChainPlateModel>> getPlateList() async {
    try {
      onChainApiLog("[OnChainQuotaDataManager] 获取榜单plate配置数据");
      if (_plateList.isNotEmpty) {
        onChainApiLog("[OnChainQuotaDataManager] plate配置数据已缓存：${_plateList.map((e) => e.symbol).toList().join(', ')}");
        return _plateList;
      }
      onChainApiLog("[OnChainQuotaDataManager] 发起plate配置数据api请求");
      List<MSXChainPlateModel>? result = await MSXOnChainQuotaApi.getPlateList();
      onChainApiLog("[OnChainQuotaDataManager] plate配置数据api请求返回结果：${result?.map((e) => e.symbol).toList().join(', ')}");
      if (result?.isNotEmpty ?? false) {
        _plateList.clear();
        _plateList.addAll(result!);
      }
      return _plateList;
    } catch(e) {
      return _plateList;
    }
  }
}
