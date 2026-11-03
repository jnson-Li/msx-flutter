import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_overlay.dart';
import 'package:msx/msx_untils/msx_captcha_diagnostics.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

/// 阿里云人机验证 2.0 统一请求与弹窗入口（保留 MSXGt4Utils 类名以兼容既有模块调用签名）。
/// 统一通过 type=3 调用 /apply 与 /validateV2，拿到服务端签发的 certificate 后交由业务接口放入 puzzleValidateString。
class MSXGt4Utils {
  MSXGt4Utils._internal();

  static final MSXGt4Utils _singleton = MSXGt4Utils._internal();

  factory MSXGt4Utils() => _singleton;

  static const int aliyunCaptchaType = 3;

  String get _getCaptchaUrl => '/ex/app/public/captcha/apply';

  String get _validate2 => '/ex/app/public/captcha/validateV2';

  MSXAliyunCaptchaSession? _activeSession;

  Future<void> init() async {
    await getCaptchaApply();
  }

  /// 执行完整阿里云人机验证链路（apply -> 弹出滑块 -> validateV2）：
  /// 返回非 null 表示验证通过或后端明确关闭验证（enabled=false 时 certificate 为 null）；
  /// 返回 null 表示用户主动关闭弹窗、前端加载异常或服务端核验未通过，调用方应中止后续业务请求。
  Future<MSXLoginChallenge?> verifyChallenge({String? bizType}) async {
    MSXLoading.show();
    MSXCaptchaModel apply;
    try {
      apply = await getCaptchaApply(bizType: bizType);
    } catch (error) {
      logger.w('[AliyunCaptcha] apply failed: ${error.runtimeType}');
      return null;
    } finally {
      MSXLoading.dismiss();
    }

    if (!apply.available) {
      logger.w('[AliyunCaptcha] configuration unavailable');
      return null;
    }
    if (!apply.enabled) {
      return const MSXLoginChallenge();
    }

    final config = resolveConfig(serverSceneId: apply.sceneId);
    if (!config.isValid) {
      logger.w('[AliyunCaptcha] configuration incomplete');
      return null;
    }

    final session = createSession(config);
    _activeSession = session;
    try {
      final verifyParam = await session.verify();
      if (verifyParam == null || verifyParam.isEmpty) {
        return null;
      }
      MSXLoading.show();
      MSXAnalyzeModel? validateModel;
      try {
        validateModel = await validated2({
          'captchaVerifyParam': verifyParam,
        });
      } catch (error) {
        logger.w('[AliyunCaptcha] validateV2 failed: ${error.runtimeType}');
        return null;
      } finally {
        MSXLoading.dismiss();
      }

      if (validateModel?.passed == true &&
          validateModel?.certificate?.isNotEmpty == true) {
        MSXCaptchaCertificateTracker.instance
            .recordIssued(validateModel!.certificate);
        return MSXLoginChallenge(certificate: validateModel.certificate);
      }
      return null;
    } finally {
      session.close();
      if (identical(_activeSession, session)) {
        _activeSession = null;
      }
    }
  }

  /// 兼容旧回调签名：仅在验证通过或后端关闭验证时回调，用户取消时不触发后续业务请求。
  void verify(ValueChanged<String?> success) async {
    final challenge = await verifyChallenge();
    if (challenge != null) {
      success.call(challenge.certificate);
    }
  }

  void close() {
    _activeSession?.close();
    _activeSession = null;
  }

  MSXAliyunCaptchaConfig resolveConfig({String? serverSceneId}) {
    return MSXAliyunCaptchaConfig.resolve(serverSceneId: serverSceneId);
  }

  MSXAliyunCaptchaSession createSession(MSXAliyunCaptchaConfig config) {
    final rawLang = MSXAppInfoManager().appInfo?.lang;
    final fallbackLocale =
        WidgetsBinding.instance.platformDispatcher.locale.toString();
    final language = normalizeAliyunCaptchaLang(
      (rawLang != null && rawLang.trim().isNotEmpty) ? rawLang : fallbackLocale,
    );
    return MSXAliyunCaptchaOverlaySession(
      config: config,
      language: language,
    );
  }

  // 向服务端申请阿里云人机验证配置（显式携带 type=3）；返回日志仅输出开关与脱敏元数据。
  Future<MSXCaptchaModel> getCaptchaApply({String? bizType}) async {
    final query = <String, dynamic>{
      'type': aliyunCaptchaType,
      if (bizType != null && bizType.trim().isNotEmpty)
        'bizType': bizType.trim(),
    };
    logger.i('[Auth captcha apply] request: GET $_getCaptchaUrl?type=$aliyunCaptchaType');
    final dynamic resultJson;
    try {
      resultJson = await MSXRequest().get(
        path: _getCaptchaUrl,
        queryParameters: query,
      );
      logger.i(
          '[Auth captcha apply] response: ${jsonEncode(msxCaptchaResponseForLog(resultJson))}');
    } catch (error) {
      logger.w('[Auth captcha apply] request failed: ${error.runtimeType}');
      rethrow;
    }
    if (resultJson is Map) {
      return MSXCaptchaModel.fromJson(Map<String, dynamic>.from(resultJson));
    }
    return MSXCaptchaModel(
      code: '',
      enabled: false,
      sceneId: '',
      available: false,
    );
  }

  // 提交阿里云 SDK 单次回调参数 captchaVerifyParam 换取业务凭证 certificate（显式携带 type=3）。
  Future<MSXAnalyzeModel?> validated2(Map<String, dynamic> data) async {
    final resultJson = await MSXRequest().post(
      path: _validate2,
      queryParameters: {'type': aliyunCaptchaType},
      data: data,
    );
    if (resultJson is Map) {
      return MSXAnalyzeModel.fromJson(Map<String, dynamic>.from(resultJson));
    }
    return null;
  }
}

class MSXCaptchaModel {
  String code = '';
  String sceneId = '';
  bool enabled = false;
  // 空响应与后端明确关闭验证必须区分，登录流程不能把网络异常当成放行。
  bool available = true;

  MSXCaptchaModel({
    required this.code,
    required this.enabled,
    this.sceneId = '',
    this.available = true,
  });

  MSXCaptchaModel.fromJson(Map<String, dynamic> json) {
    code = json['code']?.toString() ?? '';
    sceneId = json['sceneId']?.toString() ?? '';
    enabled = json['enabled'] == true;
  }
}

class MSXAnalyzeModel {
  String? certificate;
  bool? passed;

  MSXAnalyzeModel.fromJson(Map<String, dynamic> json) {
    certificate = json['certificate']?.toString();
    passed = json['passed'] == true;
  }
}
