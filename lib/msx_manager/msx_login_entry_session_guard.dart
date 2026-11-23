import 'dart:async';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// 登录入口会话校验守卫：
/// 当 H5 等外部入口在 App 仍持有本地 token 时拉起登录页（/account/login），
/// 在后台静默校验该 token 是否已在服务端失效；仅确认 401 且当前会话仍为同一份凭据时，
/// 才触发统一的会话失效清理，避免无条件踢出仍有效的 App 会话或阻塞登录页打开。
class MSXLoginEntrySessionGuard {
  MSXLoginEntrySessionGuard({
    required this.readCurrentToken,
    required this.readSessionGeneration,
    required this.probeTokenExpired,
    required this.onSessionExpiredConfirmed,
    this.onProbeError,
  });

  final String? Function() readCurrentToken;
  final int Function() readSessionGeneration;
  final Future<bool> Function(String token) probeTokenExpired;
  final void Function() onSessionExpiredConfirmed;
  final void Function(Object error)? onProbeError;

  static final MSXLoginEntrySessionGuard instance = MSXLoginEntrySessionGuard(
    readCurrentToken: () => MSXUserInfoManager().getUserInfo()?.token,
    readSessionGeneration: () => MSXUserInfoCase().sessionGeneration,
    probeTokenExpired: (token) => MSXRequest().isSessionTokenExpired(token),
    onSessionExpiredConfirmed: () => MSXDioWrapper.sessionExpiryHandler
        .handleConfirmedExpiryWithoutLoginPush(),
    onProbeError: (error) => logger.w('登录入口会话校验失败: type=${error.runtimeType}'),
  );

  Future<void>? _inFlight;
  String? _inFlightToken;
  int? _inFlightGeneration;

  /// 若当前存在本地登录 token，则在后台校验服务端是否已判定失效；同一会话在途探测去重。
  Future<void> verifyCurrentSessionIfLoggedIn() {
    final token = readCurrentToken();
    if (token == null || token.isEmpty) {
      return Future<void>.value();
    }
    final generation = readSessionGeneration();
    if (_inFlight != null &&
        _inFlightToken == token &&
        _inFlightGeneration == generation) {
      return _inFlight!;
    }
    _inFlightToken = token;
    _inFlightGeneration = generation;
    final probe = _runProbe(token, generation);
    _inFlight = probe;
    return probe;
  }

  Future<void> _runProbe(String expectedToken, int expectedGeneration) async {
    try {
      final expired = await probeTokenExpired(expectedToken);
      if (!expired) return;
      // 探测期间若已完成重登、切号或退出（token 或会话代数变化），丢弃过期探测结果。
      if (readCurrentToken() != expectedToken ||
          readSessionGeneration() != expectedGeneration) {
        return;
      }
      onSessionExpiredConfirmed();
    } catch (error) {
      onProbeError?.call(error);
    } finally {
      if (_inFlightToken == expectedToken &&
          _inFlightGeneration == expectedGeneration) {
        _inFlightToken = null;
        _inFlightGeneration = null;
        _inFlight = null;
      }
    }
  }
}
