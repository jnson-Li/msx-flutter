import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

///OTC市场本地缓存类
class MSXP2pMarketConfigRepository {
  MSXP2pMarketConfigRepository._internal();

  static final MSXP2pMarketConfigRepository _singleton =
      MSXP2pMarketConfigRepository._internal();

  factory MSXP2pMarketConfigRepository() => _singleton;

  bool _isLoading = false;
  final Map<String, MSXP2pMarketConfigModel> _cacheSymbolDatas =
      <String, MSXP2pMarketConfigModel>{};

  ///从本地缓存中拿一下市场配置
  void getSPP2pMarketConfig() {

    final value = MSXConfigPrefs.getP2pMarketConfig();
    if (value != null) {
      _disposalData(value);
    }
  }

  /// 更新市场配置
  void updateMarketConfig() {
    _isLoading = true;
    MSXP2pRepository().getP2pMarketConfig().then((value) {
      _isLoading = false;

      List<MSXP2pMarketConfigModel>? p2pList;
      if (value != null) {
        if (value is List) {
          try {
            p2pList =
                value.map((e) => MSXP2pMarketConfigModel.fromJson(e)).toList();
          } catch (e) {
            logger.e('$e');
          }
        }
      }

      if (p2pList != null) {
        MSXConfigPrefs.setP2pMarketConfig(marketConfig: value);
        _disposalData(p2pList);
      }
    }).onError((error, stackTrace) {
      _isLoading = false;
      logger.e(error.toString());
    });
  }

  ///有缓存读缓存更新，无缓存走接口逻辑
  void updateMarketConfigFromNativeOrServer() {

    final value = MSXConfigPrefs.getP2pMarketConfig();
    if (value != null) {
      _disposalData(value);
    } else {
      updateMarketConfig();
    }
  }
  // 整理数据
  void _disposalData(List<MSXP2pMarketConfigModel> symbols) {
    for (var config in symbols) {
      final market = config.market;
      if (market != null) {
        _cacheSymbolDatas[market] = config;
      }
    }
  }

  bool _detectCacheDataIsAvailable() {
    if (_cacheSymbolDatas.isEmpty) {
      if (_isLoading == false) {
        updateMarketConfig();
      }
      return false;
    } else {
      if (_isLoading == false) {
        updateMarketConfig();
      }
      return true;
    }
  }

  /// 获取市场配置
  MSXP2pMarketConfigModel? getP2pMarketConfig({required String market}) {
    _detectCacheDataIsAvailable();
    return _cacheSymbolDatas[market];
  }

  ///接口获取
  Future<List<MSXP2pMarketConfigModel>> getP2pMarketConfigFromApi() async {
    final result = await MSXP2pRepository().getP2pMarketConfig();
    _isLoading = false;

    List<MSXP2pMarketConfigModel>? p2pList;
    if (result != null) {
      if (result is List) {
        p2pList = result.map((e) => MSXP2pMarketConfigModel.fromJson(e)).toList();
      }
    }

    if (p2pList != null) {
      MSXConfigPrefs.setP2pMarketConfig(marketConfig: result);
      _disposalData(p2pList);
    }

    return p2pList ?? [];
  }

  /// 获取全部市场配置
  List<MSXP2pMarketConfigModel> getAllMarketConfig() {
    _detectCacheDataIsAvailable();
    return _cacheSymbolDatas.values.toList();
  }
}
