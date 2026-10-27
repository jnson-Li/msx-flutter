import 'dart:async';
import 'package:intercom_flutter/intercom_flutter.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_intercom_profile.dart';
import 'package:msx/msx_untils/msx_intercom_auth_diagnostics.dart';
export 'package:msx/msx_untils/msx_intercom_profile.dart';

/// 只保留 SDK 错误码，不输出可能包含身份信息的原生错误描述。
class MSXIntercomSdkException implements Exception {
  MSXIntercomSdkException(this.code, {this.reason = 'sdk_rejected'});
  final int code;
  final String reason;
}

/// 插件会捕获 PlatformException；必须检查回调，不能仅凭 Future 完成判断成功。
Future<void> intercomCheckedCall(
  Future<void> Function(IntercomStatusCallback) action,
) async {
  var success = false;
  var code = -1;
  var reason = 'callback_missing';
  await action(
    IntercomStatusCallback(
      onSuccess: () => success = true,
      onFailure: (error) {
        code = error.errorCode;
        reason = MSXIntercomAuthDiagnostics.reason(error.errorMessage);
      },
    ),
  );
  if (!success) throw MSXIntercomSdkException(code, reason: reason);
}

abstract class MSXIntercomGateway {
  Future<void> initialize();
  Future<void> setUserJwt(String jwt);
  Future<void> setUserHash(String hash);
  Future<void> loginIdentifiedUser(String userId);
  Future<void> loginUnidentifiedUser();
  Future<void> updateLanguage(String language);
  Future<void> updateProfile(MSXIntercomProfile profile);
  Future<void> displayMessages();
  Future<int> unreadConversationCount();
  Stream<dynamic> getUnreadStream();
  Future<void> logout();
}

class _NativeIntercomGateway implements MSXIntercomGateway {
  final Intercom _intercom = Intercom.instance;
  bool _initialized = false;
  @override
  Future<void> initialize() async {
    if (_initialized) return;
    // 原生已初始化 SDK；这里仅配置自定义入口，避免重复初始化。
    await _intercom.setLauncherVisibility(IntercomVisibility.gone);
    await _intercom.setInAppMessagesVisibility(IntercomVisibility.gone);
    _initialized = true;
  }

  @override
  Future<void> setUserJwt(String jwt) => _intercom.setUserJwt(jwt);
  @override
  Future<void> setUserHash(String hash) => _intercom.setUserHash(hash);
  @override
  Future<void> loginIdentifiedUser(String userId) => intercomCheckedCall(
    (callback) =>
        _intercom.loginIdentifiedUser(userId: userId, statusCallback: callback),
  );
  @override
  Future<void> loginUnidentifiedUser() => intercomCheckedCall(
    (callback) => _intercom.loginUnidentifiedUser(statusCallback: callback),
  );
  @override
  Future<void> updateLanguage(String language) => intercomCheckedCall(
    (callback) =>
        _intercom.updateUser(language: language, statusCallback: callback),
  );
  @override
  Future<void> updateProfile(MSXIntercomProfile profile) => intercomCheckedCall(
    (callback) => _intercom.updateUser(
      name: profile.name,
      email: profile.email,
      statusCallback: callback,
    ),
  );
  @override
  Future<void> displayMessages() => _intercom.displayMessages();
  @override
  Future<int> unreadConversationCount() => _intercom.unreadConversationCount();
  @override
  Stream<dynamic> getUnreadStream() => _intercom.getUnreadStream();
  @override
  Future<void> logout() => _intercom.logout();
}

class MSXIntercomService {
  static String formatUnreadCount(int count) => count > 99 ? '99+' : '$count';
  MSXIntercomService({
    MSXIntercomGateway? gateway,
    Future<String?> Function()? fetchServiceToken,
    String? Function()? currentUserId,
    MSXIntercomProfile? Function()? currentProfile,
  }) : _gateway = gateway ?? _NativeIntercomGateway(),
       _fetchServiceToken =
           fetchServiceToken ?? MSXHomeRepository().getIntercomServiceToken,
       _currentUserId = currentUserId,
       _currentProfile = currentProfile;
  final MSXIntercomGateway _gateway;
  final Future<String?> Function() _fetchServiceToken;
  final String? Function()? _currentUserId;
  final MSXIntercomProfile? Function()? _currentProfile;
  static final MSXIntercomService instance = MSXIntercomService(
    currentUserId: () {
      final user = MSXUserInfoManager();
      return user.isLogin() ? user.userId : null;
    },
    currentProfile: () => MSXIntercomProfile.current(
        MSXUserInfoManager().getUserInfo()),
  );

  Future<void> _queue = Future.value();
  Future<void>? _pendingOpen;
  int? _pendingGeneration;
  int _generation = 0;
  String? _requestedOwner;
  String? _sessionOwner;
  String? _activeUserId;
  bool _hasActiveSession = false;
  String? _lastSyncedLanguage;
  MSXIntercomProfile? _lastProfile;
  // 身份清理期间屏蔽旧 SDK 的未读事件，避免新账号暂时显示上一账号角标。
  Stream<dynamic> get unreadCountStream => _gateway.getUnreadStream().map(
    (count) =>
        _hasActiveSession &&
            _requestedOwner == _sessionOwner &&
            (_currentUserId == null || _currentUserId!() == _sessionOwner)
        ? count
        : 0,
  );

  // 所有 SDK 操作串行；账号变化立即使旧请求失效，清理等待旧 SDK 操作结束。
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final operation = _queue.then((_) => action());
    _queue = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        logger.w('Intercom operation failed: type=${error.runtimeType}');
      },
    );
    return operation;
  }

  String? _owner(bool loggedIn, String? userId) =>
      loggedIn && userId?.trim().isNotEmpty == true ? userId!.trim() : null;
  int _selectOwner(String? owner) {
    if (_requestedOwner != owner) {
      _requestedOwner = owner;
      _generation++;
    }
    return _generation;
  }

  bool _valid(int generation, String? owner) =>
      generation == _generation &&
      (_currentUserId == null || _currentUserId!() == owner);

  Future<int> refreshUnreadCount({
    required bool isLoggedIn,
    String? userId,
    required String language,
  }) {
    final owner = _owner(isLoggedIn, userId);
    final generation = _selectOwner(owner);
    return _enqueue(() async {
      if (!_valid(generation, owner)) return 0;
      await _prepareOwner(owner);
      if (!_valid(generation, owner) || !_hasActiveSession) return 0;
      // 后台未读刷新只复用会话，不请求 Token、不创建或降级身份。
      final count = await _gateway.unreadConversationCount();
      return _valid(generation, owner) ? count : 0;
    });
  }

  Future<void> showCustomerService({
    required bool isLoggedIn,
    String? userId,
    required String language,
    MSXIntercomProfile? profile,
  }) {
    final owner = _owner(isLoggedIn, userId);
    final generation = _selectOwner(owner);
    if (_pendingOpen != null && _pendingGeneration == generation) {
      return _pendingOpen!;
    }
    late final Future<void> operation;
    operation =
        _enqueue(() async {
          if (!_valid(generation, owner)) return;
          await _prepareOwner(owner);
          if (!_valid(generation, owner)) return;
          String? token;
          if (owner != null) {
            try {
              final receivedToken = await _fetchServiceToken();
              token = receivedToken == null ? null
                  : MSXIntercomAuthDiagnostics.normalize(receivedToken);
            } catch (error) {
              logger.w(
                'Intercom token request failed: type=${error.runtimeType}',
              );
            }
          }
          if (!_valid(generation, owner)) return;
          // 对齐 RN：请求失败保留当前账号的会话，首次失败才匿名登录。
          if (token?.isNotEmpty == true) {
            var authenticationStage = 'credential_set';
            try {
              if (token!.split('.').length == 3) {
                await _gateway.setUserJwt(token);
              } else {
                await _gateway.setUserHash(token);
              }
              if (!_valid(generation, owner)) return;
              if (!_hasActiveSession || _activeUserId != owner) {
                authenticationStage = 'identified_login';
                await _gateway.loginIdentifiedUser(owner!);
                _lastSyncedLanguage = null;
                _lastProfile = null;
              }
              if (!_valid(generation, owner)) return;
              _activeUserId = owner;
              _hasActiveSession = true;
            } catch (error) {
              if (!_valid(generation, owner)) return;
              logger.w(
                // 不输出原生错误原文、UID 或 Token，只保留错误码及安全诊断。
                'Intercom authentication failed: type=${error.runtimeType} '
                'stage=$authenticationStage '
                '${error is MSXIntercomSdkException ? 'code=${error.code} reason=${error.reason}' : ''} '
                '${MSXIntercomAuthDiagnostics.inspect(token!, owner)}',
              );
              // SDK 明确认证失败时清理凭证，然后尝试匿名；匿名失败向入口报告。
              await _gateway.logout();
              _resetSession();
            }
          }
          if (!_valid(generation, owner)) return;
          if (!_hasActiveSession) {
            await _gateway.loginUnidentifiedUser();
            if (!_valid(generation, owner)) return;
            _hasActiveSession = true;
            _activeUserId = null;
          }
          if (_lastSyncedLanguage != intercomLanguage(language)) {
            try {
              await _gateway.updateLanguage(intercomLanguage(language));
              if (!_valid(generation, owner)) return;
              _lastSyncedLanguage = intercomLanguage(language);
            } catch (error) {
              logger.w(
                'Intercom language update failed: type=${error.runtimeType}',
              );
            }
          }
          if (!_valid(generation, owner)) return;
          // 登录及 Token 请求期间资料可能刷新；同步前读取最新快照并校验 App 会话归属。
          // 未登录不使用残留资料，匿名降级不设置登录主键，失败下次重试。
          final currentProfile = (_currentProfile?.call() ?? profile)?.forSession(
              owner: owner, identified: _activeUserId != null);
          await _syncProfile(currentProfile, generation, owner, token: token);
          if (_valid(generation, owner)) await _gateway.displayMessages();
        }).whenComplete(() {
          if (identical(_pendingOpen, operation)) {
            _pendingOpen = null;
            _pendingGeneration = null;
          }
        });
    _pendingOpen = operation;
    _pendingGeneration = generation;
    return operation;
  }

  /// 用户资料晚于客服打开返回时补同步；只复用同账号现有会话，不创建 SDK 身份。
  Future<void> refreshProfile() {
    final owner = _currentUserId == null ? _requestedOwner : _currentUserId!();
    final generation = _generation;
    return _enqueue(() async {
      if (owner == null || !_hasActiveSession ||
          _sessionOwner != owner || _requestedOwner != owner ||
          !_valid(generation, owner)) {
        return;
      }
      final profile = _currentProfile?.call()?.forSession(
          owner: owner, identified: _activeUserId != null);
      await _syncProfile(profile, generation, owner);
    });
  }

  /// 资料同步串行并校验归属，空资料或重复内容不产生额外 SDK 更新。
  /// 更新失败不标记成功，后续资料刷新或再次打开客服可以重试。
  Future<void> _syncProfile(MSXIntercomProfile? profile, int generation,
      String? owner, {String? token}) async {
    if (!_valid(generation, owner) || profile == null ||
        profile.sameAs(_lastProfile)) {
      return;
    }
    // 后台刷新不再取 JWT，不能把“未检查凭据”误报成“JWT 没有 name”。
    final profileDiagnostics = token == null
        ? 'name_present=${profile.name != null} jwt_name_inspected=false'
        : MSXIntercomAuthDiagnostics.inspectProfile(token, profile.name);
    final diagnostics = 'identified=${_activeUserId != null} $profileDiagnostics';
    try {
      await _gateway.updateProfile(profile);
      if (!_valid(generation, owner)) return;
      _lastProfile = profile;
      logger.i('Intercom profile update succeeded: $diagnostics');
    } catch (error) {
      if (!_valid(generation, owner)) return;
      logger.w(
        'Intercom profile update failed: type=${error.runtimeType} '
        '${error is MSXIntercomSdkException ? 'code=${error.code} reason=${error.reason}' : ''} '
        '$diagnostics',
      );
    }
  }

  Future<void> _prepareOwner(String? owner) async {
    await _gateway.initialize();
    if (_sessionOwner != owner || !_hasActiveSession) {
      await _gateway.logout();
      _resetSession();
      _sessionOwner = owner;
    }
  }

  Future<void> clearSession() {
    _generation++;
    _requestedOwner = null;
    return _enqueue(() async {
      await _gateway.initialize();
      await _gateway.logout();
      _resetSession();
      _sessionOwner = null;
    });
  }

  void _resetSession() {
    _activeUserId = null;
    _hasActiveSession = false;
    _lastSyncedLanguage = null;
    _lastProfile = null;
  }
  static String intercomLanguage(String language) {
    switch (language) {
      case 'zh_CN':
        return 'zh-CN';
      case 'zh_TW':
        return 'zh-TW';
      case 'en':
      case 'ru':
      case 'ja':
      case 'ko':
      case 'pt':
      case 'es':
        return language;
      default:
        return 'en';
    }
  }
}
