import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_host/msx_host_event_obs.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_data_center.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:sensors_analytics_flutter_plugin/sensors_analytics_flutter_plugin.dart';

import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_apis/pigeon/app_host_api_impl.dart';

extension ios on MSXHostAppRepository {
  void enableNativePopGestureIOS() {
    hostAppInfoApi
        .sendNotification("jcflutter.nativePopEnable", {"enable": "true"});
  }

  void disableNativePopGestureIOS() {
    hostAppInfoApi
        .sendNotification("jcflutter.nativePopEnable", {"enable": "false"});
  }
}

class MSXHostAppRepository {
  static final _flutterHandler = MSXFlutterAppInfoHandler();

  // static final _flutterUserInfoHandle = FlutterUserInfoHandle();
  static final List<MSXHostEventObserver> _obs = [];
  static final List<MSXAppInfoEventObserver> _appInfoObs = [];

  MSXHostAppRepository._internal();

  static final MSXHostAppRepository _instance = MSXHostAppRepository._internal();

  factory MSXHostAppRepository() {
    return _instance;
  }

  // 0 -> 日间模式，1 -> 夜间模式
  themeChanged(int themeValue) {
    final themeMode = themeValue == 0 ? 'light' : 'dark';
    _flutterHandler.themeChanged(themeMode);
    syncNativeThemeAndStatusBar(themeMode);
  }

  /// 同步原生主题与状态栏：
  /// - iOS: 通知原生更新 MsxUI.theme（日间->深色状态栏内容，夜间->浅色状态栏内容）
  /// - Android: 更新 SystemChrome 状态栏/导航栏样式
  void syncNativeThemeAndStatusBar(String? themeMode) {
    final mode = themeMode ?? 'light';
    final isLight = mode != 'dark';
    if (Platform.isIOS) {
      hostAppInfoApi.sendNotification(
        MSXNativeEventNames.ThemeChangeEvent,
        {'themeMode': mode},
      );
    } else {
      SystemChrome.setSystemUIOverlayStyle(
        SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: isLight ? Colors.white : Colors.black,
          systemNavigationBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
        ),
      );
    }
  }

  languageChanged(String language) {
    _flutterHandler.languageChanged(language);
  }

  showCurrencyChanged(String currency) {
    _flutterHandler.showCurrencyChanged(currency);
  }

  ///添加观察着模式
  ///在 dispose 上一定要移除观察者
  addObserver(MSXHostEventObserver obs) {
    _obs.add(obs);
  }

  ///移除观察着模式
  removeObserver(MSXHostEventObserver obs) {
    _obs.remove(obs);
  }

  ///添加观察着模式
  ///在 dispose 上一定要移除观察者
  addAppInfoObserver(MSXAppInfoEventObserver obs) {
    _appInfoObs.add(obs);
  }

  ///移除观察着模式
  removeAppInfoObserver(MSXAppInfoEventObserver obs) {
    _appInfoObs.remove(obs);
  }

  AppHostApiImpl hostAppInfoApi = AppHostApiImpl();

  static setup() {
    FlutterAppInfoApi.setUp(_flutterHandler);
  }
}

class MSXFlutterAppInfoHandler extends FlutterAppInfoApi {
  static const String _riskTrace = '[RISK_TOKEN_TRACE]';
  @override
  void hostChanged(String? host) {
    MSXAppInfoUtils().getAppInfo().then((value) {
      MSXAppInfoManager().appInfo = value;
    });
    if (host != null) {
      // MSXRequest().baseHost = host;
      MSXAppInfoManager().appInfo?.rootHost = host;
      for (var element in MSXHostAppRepository._obs) {
        if (element is MSXHostLineEventObserver) {
          element.hostChanged(host);
        }
      }
    }
  }

  @override
  void streamHostChanged(String? host) {
    if (host != null) {
      MSXAppInfoManager().appInfo?.streamHost = host;
      for (var element in MSXHostAppRepository._obs) {
        if (element is MSXStreamHostEventObserver) {
          element.streamHostChanged(host);
        }
      }
    }
  }

  @override
  void fstreamHostChanged(String? host) {
    if (host != null) {
      MSXAppInfoManager().appInfo?.fstreamHost = host;
      for (var element in MSXHostAppRepository._obs) {
        if (element is MSXFstreamHostEventObserver) {
          element.fstreamHostChanged(host);
        }
      }
    }
  }

  @override
  void languageChanged(String? language) {
    if (MSXAppInfoManager().appInfo == null) {
      return;
    }
    MSXRequest().appInfo?.lang = language;
    MSXAppInfoManager().appInfo?.lang = language;
    MSXCountryCacheManager().refreshCountryCache();
    for (var element in MSXHostAppRepository._appInfoObs) {
      element.appInfoChanged(MSXAppInfoManager().appInfo!.copyNew());
    }
    SensorsAnalyticsFlutterPlugin.registerSuperProperties({'language_type': language,});
  }

  @override
  void showCurrencyChanged(String? currency) {
    if (MSXAppInfoManager().appInfo == null) {
      return;
    }
    MSXAppInfoManager().appInfo?.currency = currency;
    for (var element in MSXHostAppRepository._appInfoObs) {
      element.appInfoChanged(MSXAppInfoManager().appInfo!.copyNew());
    }
  }

  @override
  void themeChanged(String? themeMode) {
    if (MSXAppInfoManager().appInfo == null) {
      return;
    }
    MSXAppInfoManager().appInfo?.themeMode = themeMode;
    for (var element in MSXHostAppRepository._appInfoObs) {
      element.appInfoChanged(MSXAppInfoManager().appInfo!.copyNew());
    }
  }

  @override
  void futuresUnitTypeChanged() {
    for (var element in MSXHostAppRepository._obs) {
      if (element is MSXFuturesUnitTypeEventObserver) {
        element.futuresUnitTypeChanged();
      }
    }
  }

  final _hostEventBusEmitter = MSXHostEventBusEmitter();

  @override
  void emitEvent(String? event, Map<String?, String?>? params) {
    event?.also((self) {
      _hostEventBusEmitter.onReceivedHost(event, params);
    });
  }

  @override
  String getFuturesTickerPrice(String coinTypeValue, String? symbol) {
    if (symbol.isNullOrEmpty) {
      return "";
    }
    final coinType =
        MSXKlineMarketType.fromString(coinTypeValue) ?? MSXKlineMarketType.uType;
    final s =
        MSXFuturesDataCenter.getMathPrice(coinType: coinType, symbol: symbol!);
    return s;
  }

  @override
  void notifyUserInfoUpdate(String? accessToken) {
    MSXUserInfoManager().getUserInfoFromApi(token: accessToken).then((value) {});
  }

  @override
  void emitRiskToken(String? riskToken) {
    logger.i('$_riskTrace flutter_received => len=${riskToken?.length ?? 0}, token=$riskToken');
    MSXUserInfoCase().setRiskToken=riskToken;
  }
}
