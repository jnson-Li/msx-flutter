import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import '../msx_model/msx_security_score.dart';
import '../msx_enum/msx_security_center_enum.dart';

class MSXSecurityLevelSnapshot {
  const MSXSecurityLevelSnapshot(
      {required this.user,
      required this.configs,
      required this.passkeySupported});
  final MSXUserInfoModel user;
  final MSXUserFaConfigs configs;
  final bool passkeySupported;

  int get score => securityScore(
        google: configs.ga.bind == 1,
        // 子账号的配置接口可能不提供邮箱项，沿用资料中的邮箱绑定状态。
        email: (configs.email.bind ?? user.emailAuth) == 1,
        password: user.isCreatLoginPwd,
        verified: !user.isNotAuth(),
        passkeySupported: passkeySupported,
        passkeyBound: configs.passkey.bind == 1,
        antiPhishing: user.hasAntiPhishingCode,
      );
}

/// 仅承载安全等级展示，不改变登录态或安全验证权限。
/// 首页预加载服务和页面共同持有；无观察者时释放订阅，同会话快照仅保留在内存。
class MSXSecurityLevelState extends ChangeNotifier {
  MSXSecurityLevelState({
    Future<MSXUserInfoModel?> Function()? fetchUser,
    Future<List<MSXFaUserConfig>?> Function()? fetchConfigs,
    Future<bool> Function()? deviceSupported,
    MSXUserInfoModel? Function()? currentUser,
    int Function()? sessionGeneration,
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        _fetchUser = fetchUser ?? MSXUserInfoManager().getUserInfoFromApi,
        _fetchConfigs = fetchConfigs ?? MSXSecurityCenterRepository().getUserFa,
        _deviceSupported = deviceSupported ?? passkeysDeviceSupported,
        _currentUser = currentUser ?? (() => MSXUserInfoCase().getUserInfoCase),
        _sessionGeneration =
            sessionGeneration ?? (() => MSXUserInfoCase().sessionGeneration);

  static final instance = MSXSecurityLevelState();
  final DateTime Function() _now;
  final Future<MSXUserInfoModel?> Function() _fetchUser;
  final Future<List<MSXFaUserConfig>?> Function() _fetchConfigs;
  final Future<bool> Function() _deviceSupported;
  final MSXUserInfoModel? Function() _currentUser;
  final int Function() _sessionGeneration;
  MSXSecurityLevelSnapshot? _snapshot;
  int? _snapshotSession;
  int _request = 0;
  Future<void>? _inFlight;
  int? _inFlightSession;
  int _clients = 0;
  bool _disposed = false;
  DateTime? _updatedAt;
  bool? _supported;
  Future<bool>? _supportInFlight;
  StreamSubscription<MSXUserInfoUpdateEvent>? _profileSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;

  MSXSecurityLevelSnapshot? get snapshot =>
      _currentUser()?.token?.isNotEmpty == true &&
              _snapshotSession == _sessionGeneration()
          ? _snapshot
          : null;

  void attach() {
    if (_clients++ != 0) return;
    _profileSubscription = eventBus
        .on<MSXUserInfoUpdateEvent>()
        .listen((_) => refresh(force: true));
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        refreshIfNeeded();
      } else {
        clear();
      }
    });
  }

  void detach() {
    if (--_clients != 0) return;
    _profileSubscription?.cancel();
    _loginSubscription?.cancel();
    _profileSubscription = null;
    _loginSubscription = null;
    // 快照不落盘；snapshot 的会话校验确保换账号后不会读到旧资料。
  }

  void clear() {
    _request++;
    _inFlight = null;
    _snapshot = null;
    _snapshotSession = null;
    _updatedAt = null;
    notifyListeners();
  }

  /// 首页已加载且仍新鲜时直接复用；在途请求由 refresh 合并。
  Future<void> refreshIfNeeded() {
    if (snapshot != null &&
        _updatedAt != null &&
        _now().difference(_updatedAt!) < const Duration(seconds: 30)) {
      return Future.value();
    }
    return refresh();
  }

  // 设备支持是应用运行期间的能力；失败或不支持仍可重试（如 GMS 恢复）。
  Future<bool> _getDeviceSupport() async {
    if (_supported == true) return true;
    final operation = _supportInFlight ??= _deviceSupported();
    try {
      final supported = await operation;
      if (supported) _supported = true;
      return supported;
    } finally {
      if (identical(_supportInFlight, operation)) _supportInFlight = null;
    }
  }

  // 同账号的并发展示合并请求；业务操作完成后强制刷新并使旧等级失效。
  Future<void> refresh({bool force = false}) {
    if (_disposed) return Future.value();
    if (force) {
      _snapshot = null;
      _snapshotSession = null;
      _updatedAt = null;
      notifyListeners();
    }
    final session = _sessionGeneration();
    if (!force && _inFlight != null && _inFlightSession == session) {
      return _inFlight!;
    }
    final operation = _refresh();
    _inFlight = operation;
    _inFlightSession = session;
    operation.whenComplete(() {
      if (identical(_inFlight, operation)) _inFlight = null;
    });
    return operation;
  }

  Future<void> _refresh() async {
    if (_disposed) return;
    if (_currentUser()?.token?.isNotEmpty != true) {
      clear();
      return;
    }
    final session = _sessionGeneration();
    final request = ++_request;
    if (_snapshotSession != session) {
      _snapshot = null;
      _snapshotSession = null;
      notifyListeners();
    }
    try {
      final values = await Future.wait<Object?>(
          [_fetchUser(), _fetchConfigs(), _getDeviceSupport()]);
      if (_disposed ||
          request != _request ||
          session != _sessionGeneration() ||
          _currentUser()?.token?.isNotEmpty != true) {
        return;
      }
      final user = values[0] as MSXUserInfoModel?;
      final configs = values[1] as List<MSXFaUserConfig>?;
      if (user == null || configs == null) {
        throw StateError('Missing security level data');
      }
      final fa = MSXUserFaConfigs.fromList(configs);
      if (fa.email.bind == null) {
        fa.email = MSXFaUserConfig(
            type: MSXSecurityFaType.email, bind: user.emailAuth);
      }
      _snapshot = MSXSecurityLevelSnapshot(
          user: user, configs: fa, passkeySupported: values[2] as bool);
      _snapshotSession = session;
      _updatedAt = _now();
      notifyListeners();
    } catch (error) {
      if (_disposed || request != _request || session != _sessionGeneration()) {
        return;
      }
      // 请求失败保留同账号上次确认的结果；首次失败仍为未知，不能按关闭计零分。
      logger.w('Security level refresh failed: ${error.runtimeType}');
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _snapshot = null;
    _inFlight = null;
    _profileSubscription?.cancel();
    _loginSubscription?.cancel();
    super.dispose();
  }
}
