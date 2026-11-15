import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_base/msx_base_controller.dart';

import 'msx_open_platform_repository.dart';
import 'msx_web_game_bridge.dart';
import 'msx_web_game_link_policy.dart';
import 'msx_web_game_models.dart';
import 'msx_web_game_texts.dart';

/// OAuth 弹窗模式：授权确认或隐私协议。
enum MSXOAuthModalMode { oauth, privacy }

/// OAuth 弹窗状态。
class MSXOAuthModalState {
  const MSXOAuthModalState({
    this.visible = false,
    this.mode = MSXOAuthModalMode.oauth,
    this.appInfo,
    this.loading = false,
  });

  final bool visible;
  final MSXOAuthModalMode mode;
  final MSXWebGameAppInfo? appInfo;
  final bool loading;

  MSXOAuthModalState copyWith({bool? loading}) => MSXOAuthModalState(
        visible: visible,
        mode: mode,
        appInfo: appInfo,
        loading: loading ?? this.loading,
      );
}

/// 一次进行中的授权请求。
class _PendingOAuth {
  const _PendingOAuth(this.request, this.id, {this.appInfo});

  final MSXOAuthRequest request;

  /// 请求身份：异步回调返回后用它判断本次请求是否仍是当前请求。
  final int id;
  final MSXWebGameAppInfo? appInfo;
}

/// OAuth 授权流程控制器，对应 RN `useOAuth.ts`。
///
/// 流程：H5 `requestOAuth` → 拉取应用详情 → 校验 redirectUri 域名 →
/// （`autoLogin` 为 true 时跳过确认弹窗）检查隐私协议 → 换取授权码并回调 H5。
/// 同一时间只保留一次授权请求，新请求会覆盖未完成的旧请求，与 RN 行为一致；
/// 旧请求的异步结果通过请求身份丢弃，不会改写新请求的弹窗，也不会给 H5 回传旧结果。
class MSXWebGameOAuthController extends MSXBaseController {
  MSXWebGameOAuthController({
    required this.repository,
    required this.getSession,
    required this.getAppInfo,
    required this.texts,
    required this.runScript,
    this.onCancelled,
  });

  final MSXOpenPlatformRepository repository;

  /// 读取当前登录 token 作为开放平台 session。
  final String Function() getSession;

  /// 拉取应用详情（含权限说明）。
  final Future<MSXWebGameAppInfo> Function(String appId) getAppInfo;
  final MSXWebGameTexts texts;

  /// 在 H5 页面执行回调脚本。
  final Future<void> Function(String script) runScript;

  /// 用户取消授权后通知页面（RN 中用于关闭页面）。
  final void Function()? onCancelled;

  final Rx<MSXOAuthModalState> modal = const MSXOAuthModalState().obs;
  _PendingOAuth? _pending;

  /// 请求序号与当前有效请求的身份；取消、关闭和流程结束后置 0，使所有在途回调失效。
  int _requestSeq = 0;
  int _activeId = 0;

  /// 请求是否仍是当前请求，且控制器未销毁。
  bool _isActive(int id) => !isClosed && _activeId == id;

  void _closeModal() {
    modal.value = const MSXOAuthModalState();
    _pending = null;
    _activeId = 0;
  }

  void _rejectOAuth(String message) {
    _closeModal();
    runScript(makeOAuthErrorScript(message: message, code: 403));
  }

  /// redirectUri 必须落在应用授权域名内，否则拒绝授权。
  bool _validateRedirectUri(MSXOAuthRequest request, String? webAuthDomain) {
    final redirectUri = request.redirectUri;
    if (redirectUri == null || redirectUri.isEmpty) return true;
    final check = validateUrlAgainstWebAuthDomain(redirectUri, webAuthDomain);
    if (check.ok) return true;
    _rejectOAuth(check.error == MSXWebAuthDomainError.invalidUrl
        ? texts.invalidUrl
        : texts.domainUnauthorized(check.hostname ?? ''));
    return false;
  }

  /// 用授权码回调 H5；失败时关闭弹窗并把错误回传给 H5。
  Future<void> _authorizeAndCallback(_PendingOAuth pending) async {
    final MSXAuthorizeResult result;
    try {
      result = await repository.fetchAuthorizeCode(
        appId: pending.request.appId,
        session: getSession(),
        redirectUri: pending.request.redirectUri,
      );
    } catch (error) {
      // 请求已被取消或被新请求取代：丢弃旧结果，不动新请求的弹窗。
      if (!_isActive(pending.id)) return;
      modal.value = modal.value.copyWith(loading: false);
      debugPrint(
          '[WebGame] 授权码换取失败 appId=${pending.request.appId}: ${error is MSXOpenPlatformError ? 'status=${error.statusCode} message=${error.message}' : error.runtimeType}');
      final isPlatformError = error is MSXOpenPlatformError;
      final message = isPlatformError ? error.message : texts.oauthFailed;
      final statusCode = isPlatformError ? error.statusCode : 0;
      _closeModal();
      await runScript(makeOAuthErrorScript(message: message, code: statusCode));
      return;
    }
    // 旧请求换到的授权码不能回传给 H5，否则会和当前请求错配。
    if (!_isActive(pending.id)) return;
    debugPrint('[WebGame] 授权码换取成功 appId=${pending.request.appId}');
    _closeModal();
    await runScript(makeOAuthSuccessScript(
      code: result.code,
      autoLogin: result.autoLogin,
    ));
  }

  /// 检查隐私协议：未启用或已同意时直接授权，未同意时弹出协议确认。
  Future<void> _checkPrivacyAgreementAndContinue(
    _PendingOAuth pending,
    MSXWebGameAppInfo info,
  ) async {
    final rawAgreement = info.extraInfo?['privacyAgreement'];
    final privacyAgreement = rawAgreement is Map ? rawAgreement : null;
    if (privacyAgreement == null || privacyAgreement['enabled'] != true) {
      await _authorizeAndCallback(pending);
      return;
    }

    try {
      final status = await repository.fetchPrivacyAgreementStatus(
        appId: pending.request.appId,
        session: getSession(),
      );
      if (!_isActive(pending.id)) return;
      if (status.agreed) {
        await _authorizeAndCallback(pending);
        return;
      }

      // 协议内容以接口返回为准，缺失时回退应用配置里的内容。
      final mergedContent =
          _firstNonEmpty(status.content, privacyAgreement['content']);
      // 没有可展示的协议正文时不能让用户"同意"一份看不到的协议：按失败关闭处理。
      if (mergedContent == null || mergedContent.trim().isEmpty) {
        _rejectOAuth(texts.privacyStatusFailed);
        return;
      }
      _pending = _PendingOAuth(pending.request, pending.id, appInfo: info);
      final mergedAgreement = <String, dynamic>{
        'enabled': true,
        'title': _firstNonEmpty(status.title, privacyAgreement['title']),
        'content': mergedContent,
      };
      modal.value = MSXOAuthModalState(
        visible: true,
        mode: MSXOAuthModalMode.privacy,
        appInfo: info.copyWith(extraInfo: {
          ...?info.extraInfo,
          'privacyAgreement': mergedAgreement,
        }),
      );
    } catch (error) {
      if (!_isActive(pending.id)) return;
      _rejectOAuth(error is MSXOpenPlatformError
          ? error.message
          : texts.privacyStatusFailed);
    }
  }

  /// JS 的 `a || b`：a 为空串或 null 时取 b。
  String? _firstNonEmpty(String? a, Object? b) {
    if (a != null && a.isNotEmpty) return a;
    return b is String ? b : null;
  }

  /// 拿到应用详情后继续授权：校验 redirectUri、按 autoLogin 决定是否弹确认框。
  void _proceedWithAppInfo(
    MSXOAuthRequest request,
    int id,
    MSXWebGameAppInfo info,
  ) {
    if (!_validateRedirectUri(request, getWebAuthDomain(info.extraInfo))) {
      return;
    }

    final autoLoginValue = info.extraInfo?['autoLogin'];
    final autoLogin = autoLoginValue is bool ? autoLoginValue : true;
    final pending = _PendingOAuth(request, id, appInfo: info);
    _pending = pending;

    if (autoLogin) {
      modal.value = const MSXOAuthModalState();
      _checkPrivacyAgreementAndContinue(pending, info);
      return;
    }
    modal.value = MSXOAuthModalState(visible: true, appInfo: info);
  }

  /// 处理 H5 发来的 `requestOAuth` 消息，其他消息忽略。
  void handleBridgeMessage(String rawData) {
    final message = parseBridgeMessage(rawData);
    if (message is! MSXOAuthBridgeMessage) return;

    final request = message.request;
    // 每个请求分配新的身份，之后任何一次 await 返回都要先确认自己仍是当前请求。
    final id = ++_requestSeq;
    _activeId = id;
    _pending = _PendingOAuth(request, id);

    getAppInfo(request.appId).then((info) {
      if (!_isActive(id)) return;
      _proceedWithAppInfo(request, id, info);
    }).catchError((Object error) {
      if (!_isActive(id)) return;
      // 应用配置加载失败：无法校验域名，也无法得知是否需要隐私协议，
      // 一律失败关闭，不再退回直接授权。
      debugPrint('[WebGame] 应用配置加载失败 appId=${request.appId}: '
          '${error.runtimeType}');
      _rejectOAuth(texts.oauthConfigLoadFailed);
    });
  }

  /// 用户点击确认：隐私协议模式先提交同意，再继续授权流程。
  Future<void> onConfirm() async {
    final pending = _pending;
    if (pending == null || !_isActive(pending.id)) return;

    modal.value = modal.value.copyWith(loading: true);

    if (modal.value.mode == MSXOAuthModalMode.privacy) {
      try {
        await repository.agreePrivacyAgreement(
          appId: pending.request.appId,
          session: getSession(),
        );
      } catch (error) {
        if (!_isActive(pending.id)) return;
        final isPlatformError = error is MSXOpenPlatformError;
        final message =
            isPlatformError ? error.message : texts.privacyAgreeFailed;
        final statusCode = isPlatformError ? error.statusCode : 0;
        _closeModal();
        await runScript(
            makeOAuthErrorScript(message: message, code: statusCode));
        return;
      }
      // 提交同意期间请求可能已被取消或取代，此时不再继续换码。
      if (!_isActive(pending.id)) return;
      await _authorizeAndCallback(pending);
      return;
    }

    final info = pending.appInfo;
    if (info != null) {
      await _checkPrivacyAgreementAndContinue(pending, info);
      return;
    }
    await _authorizeAndCallback(pending);
  }

  /// 用户取消：关闭弹窗，通知 H5 取消，再通知页面。
  void onCancel() {
    final pending = _pending;
    _closeModal();
    if (pending != null) {
      runScript(makeOAuthCancelScript());
    }
    onCancelled?.call();
  }

  @override
  void onClose() {
    // 使所有在途请求失效，避免销毁后继续回调 H5。
    _activeId = 0;
    modal.close();
    super.onClose();
  }
}
