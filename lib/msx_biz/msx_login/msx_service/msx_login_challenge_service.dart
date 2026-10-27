import 'package:msx/msx_common/logger.dart';
import 'dart:async';

import 'package:gt4_flutter_plugin/gt4_flutter_plugin.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';

/// 登录页复用现有极验申请、SDK 配置和服务端核验，区分取消与验证成功。
class MSXLoginChallengeService {
  MSXLoginChallengeService({MSXGt4Utils? utils, this.onLoadingChanged})
      : _utils = utils ?? MSXGt4Utils();

  final MSXGt4Utils _utils;
  final void Function(bool loading)? onLoadingChanged;
  Completer<Map<String, dynamic>?>? _pending;
  bool _disposed = false;
  Gt4FlutterPlugin? _sdk;

  Future<MSXLoginChallenge?> verify() async {
    onLoadingChanged?.call(true);
    late final MSXCaptchaModel apply;
    try {
      apply = await _utils.getCaptchaApply();
    } finally {
      onLoadingChanged?.call(false);
    }
    if (_disposed) return null;
    // 仅记录开关和配置是否存在，便于排查未弹窗；禁止记录 SDK key 或验证凭证。
    logger.i(
        'Auth captcha config: available=${apply.available}, enabled=${apply.enabled}, hasSdkKey=${apply.sdkKey.isNotEmpty}');
    if (!apply.available) throw StateError('Captcha configuration unavailable');
    if (!apply.enabled) return const MSXLoginChallenge();
    if (apply.sdkKey.isEmpty) {
      throw StateError('Captcha configuration incomplete');
    }
    final sdk = _utils.getCaptcha(apply.sdkKey);
    _sdk = sdk;
    final result = Completer<Map<String, dynamic>?>();
    _pending = result;
    // 先注册监听再显示挑战；取消、失败和超时均不触发登录请求。
    sdk.addEventHandler(
      onShow: (_) => logger.i('Auth captcha SDK shown'),
      onResult: (event) {
        if (!result.isCompleted) {
          logger.i(
              'Auth captcha SDK completed: success=${event['status'].toString() == '1'}');
          final payload = event['result'];
          result.complete(event['status'].toString() == '1' && payload is Map
              ? Map<String, dynamic>.from(payload)
              : null);
        }
      },
      onError: (_) {
        if (!result.isCompleted) result.complete(null);
      },
    );
    try {
      sdk.verify();
      final payload = await result.future
          .timeout(const Duration(minutes: 2), onTimeout: () => null);
      if (_disposed || payload == null) return null;
      onLoadingChanged?.call(true);
      final validation = await _utils.validated2(payload);
      logger.i(
          'Auth captcha backend validation: passed=${validation?.passed == true}');
      if (_disposed ||
          validation?.passed != true ||
          validation?.certificate?.isNotEmpty != true) {
        return null;
      }
      return MSXLoginChallenge(certificate: validation!.certificate);
    } finally {
      onLoadingChanged?.call(false);
      sdk.close();
      _sdk = null;
      _pending = null;
    }
  }

  void dispose() {
    _disposed = true;
    if (_pending?.isCompleted == false) _pending!.complete(null);
    // 各页面只关闭自己创建的挑战，不能关闭上一页/下一页正在使用的全局实例。
    _sdk?.close();
  }
}

/// 登录和绑定共享平台能力判断，避免入口支持状态不一致。
Future<bool> msxLoginPasskeysSupported() => passkeysEnable();
