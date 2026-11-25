import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_dev_tool/msx_business_web_host.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:webview_flutter/webview_flutter.dart';

import 'package:msx/msx_apis/msx_config/msx_current_user_api_city_code_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_user_ip_config_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_service/msx_user_info_service.dart';
import 'package:msx/msx_notifications/msx_notifications_cache.dart';
import 'package:msx/msx_untils/msx_intercom_service.dart';
import 'package:msx/msx_untils/msx_push_device_service.dart';

class MSXUserInfoManager extends MSXIUserInfoService {
  MSXUserInfoManager({
    MSXIntercomService? intercom,
    MSXPushDeviceService? pushDeviceService,
    Future<Map<String, dynamic>?> Function(String token)? fetchProfile,
  })  : _intercom = intercom,
        _pushDeviceService = pushDeviceService,
        _fetchProfile = fetchProfile;
  final Future<Map<String, dynamic>?> Function(String token)? _fetchProfile;
  static int _profileRequestId = 0;
  final MSXIntercomService? _intercom;
  final MSXPushDeviceService? _pushDeviceService;
  final String _userInfoCacheName = 'jc-userinfo';

  @override
  MSXUserInfoModel? getUserInfo() {
    return MSXUserInfoCase().getUserInfoCase;
  }

  @override
  bool isLogin() {
    return MSXUserInfoCase().getUserInfoCase?.token?.isNotEmpty == true;
  }

  bool isSubAccount() {
    return MSXUserInfoCase().getUserInfoCase?.userAccountLevel == 2;
  }

  /// 是否是沙盒账户
  bool get isSandBoxAccount {
    return MSXUserInfoCase().getUserInfoCase?.isSandBoxAccount ?? false;
  }

  bool isMasterAccount() {
    return MSXUserInfoCase().getUserInfoCase?.userAccountLevel == 1;
  }

  static Future<void> _webViewCookieQueue = Future<void>.value();
  static Future<void> _webViewCleanup = Future<void>.value();
  static Future<void> Function()? _retryWebViewCleanup;

  static Future<void> get webViewSessionCleanup {
    final retry = _retryWebViewCleanup;
    return retry == null ? _webViewCleanup : _scheduleWebViewCleanup(retry);
  }

  // 会话清理排在已经发出的 token 写入之后，避免旧 token 被写回。
  static Future<void> queueWebViewSessionCookie(Future<void> Function() action) {
    final operation = _webViewCookieQueue.then((_) => action());
    _webViewCookieQueue = operation.then<void>((_) {}, onError: (Object _) {});
    return operation;
  }

  static Future<void> _scheduleWebViewCleanup(
      Future<void> Function() clearSession) {
    _retryWebViewCleanup = null;
    final cleanup = queueWebViewSessionCookie(clearSession);
    _webViewCleanup = cleanup;
    unawaited(cleanup.then<void>((_) {}, onError: (Object error) {
      if (identical(_webViewCleanup, cleanup)) {
        _retryWebViewCleanup = clearSession;
      }
      logger.e('WebView session cleanup failed: ${error.runtimeType}');
    }));
    return cleanup;
  }

  @protected
  Future<void> clearWebViewSession() async {
    await WebViewCookieManager().clearCookies();
    if (!Platform.isAndroid && !Platform.isIOS) return;

    final line = MSXLineSwitchManager();
    final activeHosts = [
      line.h5BaseUrl,
      line.appBaseUrl,
      line.webWalletBaseUrl,
    ].map((url) => Uri.tryParse(url)?.host ?? '').where((host) => host.isNotEmpty);
    final domains = {
      ...businessWebStorageDomains,
      ...activeHosts.where((host) => !isBusinessWebStorageHost(host)),
    };
    final storage = WebStorageManager.instance();
    final debugHosts = MSXDevToolConfig.isAvailable
        ? devToolWebSessionHosts
        : const <String>{};
    if (Platform.isAndroid) {
      const channel = MethodChannel('msx/webview_session');
      final cleared = await channel.invokeMethod<bool>(
        'clearBusinessSiteData',
        {...domains, ...debugHosts}.toList(),
      );
      if (cleared != true) await storage.deleteAllData();
    } else {
      final dataTypes = {
        WebsiteDataType.WKWebsiteDataTypeLocalStorage,
        WebsiteDataType.WKWebsiteDataTypeSessionStorage,
        WebsiteDataType.WKWebsiteDataTypeIndexedDBDatabases,
        WebsiteDataType.WKWebsiteDataTypeWebSQLDatabases,
      };
      final records = await storage.fetchDataRecords(dataTypes: dataTypes);
      final businessRecords = records.where((record) {
        final host = record.displayName?.toLowerCase() ?? '';
        return debugHosts.contains(host) ||
            isBusinessWebStorageHost(host) ||
            (host.contains('.') &&
                domains.any((domain) =>
                    domain == host || domain.endsWith('.$host')));
      }).toList();
      if (businessRecords.isNotEmpty) {
        await storage.removeDataFor(
            dataTypes: dataTypes, dataRecords: businessRecords);
      }
    }
  }

  @protected
  void clearCachedUserInfoStorage() =>
      MSXMMKVUtil.setString(_userInfoCacheName, '');

  @protected
  void refreshCityCodeAfterClear() =>
      MSXCurrentUserApiCityCodeRepository().refresh(); //切换账号，清除下缓存的cityCode

  @protected
  void clearCrashlyticsUserIdentifier() =>
      FirebaseCrashlytics.instance.setUserIdentifier('');

  @override
  Future clearUserInfo({bool skipPushUnbind = false}) async {
    if (!skipPushUnbind) {
      final logoutToken = getUserInfo()?.token ?? getCachedUserInfo()?.token;
      unawaited((_pushDeviceService ?? MSXPushDeviceService.instance)
          .unbindDevice(authorizationToken: logoutToken));
    }
    MSXUserInfoCase().invalidateSession();
    MSXNotificationsCache.clear();
    final webCleanup = _scheduleWebViewCleanup(clearWebViewSession);
    final intercomCleanup =
        (_intercom ?? MSXIntercomService.instance).clearSession();
    clearCachedUserInfoStorage();
    updateUserInfo(userInfo: null);
    refreshCityCodeAfterClear();
    try {
      await intercomCleanup;
    } catch (error) {
      logger.e('Intercom logout failed during user cleanup: ${error.runtimeType}');
    }
    // 清理错误由队列记录。下次打开业务 H5 时再尝试，成功后才导航。
    await webCleanup.then<void>((_) {}, onError: (Object _) {});
    if (!isLogin()) clearCrashlyticsUserIdentifier();
  }

  @override
  void updateUserInfo({MSXUserInfoModel? userInfo}) {
    final userCase = MSXUserInfoCase();
    final replacingLogin = isLogin() && userInfo?.token?.isNotEmpty == true;
    final previousSession = userCase.sessionGeneration;
    userCase.setUserInfoCase = userInfo;
    if (replacingLogin && userCase.sessionGeneration != previousSession) {
      _scheduleWebViewCleanup(clearWebViewSession);
    }
    // 昵称可能在客服打开后才加载或修改；补同步同账号已建立的 Intercom 会话。
    // 无客服会话、退出或换账号时由 Service 拦截，异步同步不阻塞业务资料更新。
    unawaited((_intercom ?? MSXIntercomService.instance).refreshProfile().catchError(
      (Object error) {
        logger.w('Intercom profile refresh failed: type=${error.runtimeType}');
      },
    ));
  }

  String? get userId => getUserInfo()?.userId?.toString();

  @override
  Future<MSXUserInfoModel?> getUserInfoFromApi({String? token}) async {
    final userCase = MSXUserInfoCase();
    final accessToken = token.isNullOrEmpty
        ? (getUserInfo()?.token ?? getCachedUserInfo()?.token)
        : token;
    if (accessToken == null || accessToken.isEmpty) return null;
    final session = userCase.sessionGeneration;
    final requestId = ++_profileRequestId;
    final request = MSXRequest();
    if (request.userInfo?.token != accessToken) {
      request.userInfo = MSXUserInfoModel(token: accessToken);
    }
    final resultJson = await (_fetchProfile?.call(accessToken) ??
        request.get(
          path: "/ex/user/user/getUserInfo",
          headers: {'Authorization': 'Bearer $accessToken'},
        ));
    if (session != userCase.sessionGeneration ||
        requestId != _profileRequestId ||
        request.userInfo?.token != accessToken) {
      return null;
    }
    if (resultJson == null) return null;

    final model = MSXUserInfoModel.fromJson(resultJson);
    if (model.token.isNullOrEmpty) model.token = accessToken;
    request.userInfo = model;
    saveUserInfoCache(userInfo: model);
    updateUserInfo(userInfo: model);
    userCase.setUserAccessToken = accessToken;
    syncProfileIntegrations(model);
    return model;
  }

  @protected
  void syncProfileIntegrations(MSXUserInfoModel profile) {
    unawaited((_pushDeviceService ?? MSXPushDeviceService.instance)
        .syncDevice(force: true));
    MSXUserIpConfigRepository().setCityCode();
    unawaited(FirebaseCrashlytics.instance
        .setUserIdentifier(profile.getUID()?.toString() ?? '')
        .catchError((Object error) {
      logger.w('Crashlytics profile sync failed: ${error.runtimeType}');
    }));
  }

  @override
  void saveUserInfoCache({required MSXUserInfoModel userInfo}) {
    String user = '';
    try {
      user = jsonEncode(userInfo.toJson());
    } catch (e) {
      logger.e('User info cache serialization failed: type=${e.runtimeType}');
    }
    MSXMMKVUtil.setString(_userInfoCacheName, user);
  }

  @override
  MSXUserInfoModel? getCachedUserInfo() {
    String? jsonData = MSXMMKVUtil.getString(_userInfoCacheName);
    if (jsonData.isNotNullOrEmpty) {
      return MSXUserInfoModel.fromJson(jsonDecode(jsonData!));
    } else {
      return null;
    }
  }
}
