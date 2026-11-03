import 'dart:async';

import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_overlay.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';

/// 认证链路人机验证服务：基于阿里云人机验证 2.0（type=3）申请配置、展示 WebView 弹窗并向服务端换取凭证，
/// 严格区分用户取消、配置不可用、后端关闭开关与核验成功，同时将签发凭证纳入 300s/2 次生命周期追踪。
class MSXLoginChallengeService {
  MSXLoginChallengeService(
      {MSXGt4Utils? utils, this.onLoadingChanged, this.bizType})
      : _utils = utils ?? MSXGt4Utils();

  final MSXGt4Utils _utils;
  final void Function(bool loading)? onLoadingChanged;
  final String? bizType;
  MSXAliyunCaptchaSession? _session;
  bool _disposed = false;

  Future<MSXLoginChallenge?> verify() async {
    onLoadingChanged?.call(true);
    late final MSXCaptchaModel apply;
    try {
      apply = await _utils.getCaptchaApply(bizType: bizType);
    } finally {
      onLoadingChanged?.call(false);
    }
    if (_disposed) return null;
    // 仅记录开关与服务端场景是否存在，便于排查未弹窗；禁止记录验证参数或服务端凭证原文。
    logger.i(
        'Auth captcha config: available=${apply.available}, enabled=${apply.enabled}, hasServerSceneId=${apply.sceneId.trim().isNotEmpty}');
    if (!apply.available) {
      throw StateError('Captcha configuration unavailable');
    }
    if (!apply.enabled) {
      return const MSXLoginChallenge();
    }
    final config = _utils.resolveConfig(serverSceneId: apply.sceneId);
    if (!config.isValid) {
      throw StateError('Captcha configuration incomplete');
    }

    final session = _utils.createSession(config);
    _session = session;
    try {
      final verifyParam = await session
          .verify()
          .timeout(const Duration(minutes: 2), onTimeout: () => null);
      if (_disposed || verifyParam == null || verifyParam.isEmpty) {
        return null;
      }
      onLoadingChanged?.call(true);
      final validation = await _utils.validated2({
        'captchaVerifyParam': verifyParam,
      });
      logger.i(
          'Auth captcha backend validation: passed=${validation?.passed == true}');
      if (_disposed ||
          validation?.passed != true ||
          validation?.certificate?.isNotEmpty != true) {
        return null;
      }
      MSXCaptchaCertificateTracker.instance
          .recordIssued(validation!.certificate);
      return MSXLoginChallenge(certificate: validation.certificate);
    } finally {
      onLoadingChanged?.call(false);
      session.close();
      if (identical(_session, session)) {
        _session = null;
      }
    }
  }

  void dispose() {
    _disposed = true;
    // 各页面只关闭自己创建的挑战会话，不能关闭上一页或下一页正在使用的实例。
    _session?.close();
    _session = null;
  }
}

/// 登录和绑定共享平台能力判断，避免入口支持状态不一致。
Future<bool> msxLoginPasskeysSupported() => passkeysEnable();
