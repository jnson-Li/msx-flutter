import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_common/msx_base/msx_base_controller.dart';

import 'msx_open_platform_repository.dart';
import 'msx_web_game_bridge.dart';
import 'msx_web_game_models.dart';
import 'msx_web_game_texts.dart';

/// 资金划转弹窗状态。
class MSXTransferModalState {
  const MSXTransferModalState({
    this.visible = false,
    this.request,
    this.displayInfo,
    this.precheckLoading = false,
    this.loading = false,
    this.precheckResult,
    this.verificationCode = '',
    this.errorMessage = '',
  });

  final bool visible;
  final MSXTransferRequest? request;
  final MSXTransferDisplayInfo? displayInfo;
  final bool precheckLoading;
  final bool loading;
  final MSXTransferPrecheck? precheckResult;
  final String verificationCode;
  final String errorMessage;

  MSXTransferModalState copyWith({
    bool? visible,
    bool? precheckLoading,
    bool? loading,
    MSXTransferPrecheck? precheckResult,
    String? verificationCode,
    String? errorMessage,
  }) {
    return MSXTransferModalState(
      visible: visible ?? this.visible,
      request: request,
      displayInfo: displayInfo,
      precheckLoading: precheckLoading ?? this.precheckLoading,
      loading: loading ?? this.loading,
      precheckResult: precheckResult ?? this.precheckResult,
      verificationCode: verificationCode ?? this.verificationCode,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

/// 资金划转授权控制器，对应 RN `useTransferAuth.ts`。
///
/// 流程：H5 `requestTransferAuth` → 防重 → 弹窗 + 预检 → 用户确认（提现自动确认）→
/// 提交划转 → 把成功、取消、失败结果回调给 H5。
class MSXWebGameTransferController extends MSXBaseController {
  MSXWebGameTransferController({
    required this.repository,
    required this.getSession,
    required this.getAppInfo,
    required this.texts,
    required this.runScript,
    DateTime Function()? clock,
    Future<MSXXCard2FaExchangeResult> Function(String code)? exchangeGoogleCode,
  })  : _clock = clock ?? DateTime.now,
        _exchangeGoogleCode = exchangeGoogleCode ?? _defaultExchangeGoogleCode;

  /// 默认换票：复用 XCard 统一二次验证，业务类型为 `faBizType=21`。
  static Future<MSXXCard2FaExchangeResult> _defaultExchangeGoogleCode(
          String code) =>
      MSXXCard2FaService().exchangeGoogleCode(code);

  /// 防重窗口：1 秒内相同请求直接返回 429。
  static const Duration debounceWindow = Duration(seconds: 1);

  final MSXOpenPlatformRepository repository;

  /// 读取当前登录 token 作为开放平台 session。
  final String Function() getSession;

  /// 当前应用详情，用于展示应用名称；尚未加载时返回 null。
  final MSXWebGameAppInfo? Function() getAppInfo;
  final MSXWebGameTexts texts;

  /// 在 H5 页面执行回调脚本。
  final Future<void> Function(String script) runScript;
  final DateTime Function() _clock;

  /// 把用户输入的 6 位 Google 验证码换成一次性 `faResultId`，由 `confirm` 的
  /// `verificationCode` 字段提交；可注入以便单测隔离网络。
  final Future<MSXXCard2FaExchangeResult> Function(String code)
      _exchangeGoogleCode;

  final Rx<MSXTransferModalState> modal = const MSXTransferModalState().obs;

  MSXTransferRequest? _pending;

  /// 弹窗从打开到完全关闭的生命周期标记，期间不接受新的划转请求。
  bool _modalLifecycle = false;
  String? _lastRequestKey;
  DateTime? _lastRequestTime;
  String? _autoSubmittedOrder;

  /// 应用名称：`extraInfo.displayName` > 应用名 > appId。
  String _appName(MSXTransferRequest request) {
    final info = getAppInfo();
    // 只有详情确实属于请求的 appId 才展示其名称；H5 为其他 appId 发起划转时，
    // 展示请求里的 appId，避免用户把资金划给与显示名称不符的应用。
    if (info == null || info.appId != request.appId) return request.appId;
    return info.displayName ?? info.name;
  }

  MSXTransferDisplayInfo _buildDisplayInfo(MSXTransferRequest request) {
    final appName = _appName(request);
    final isDeposit = request.isDeposit;
    return MSXTransferDisplayInfo(
      title: texts.confirmTransfer,
      subtitle: appName,
      confirmText: isDeposit ? texts.confirmRecharge : texts.confirmWithdraw,
      riskTips: isDeposit
          ? [texts.depositRisk1(appName), texts.depositRisk2]
          : [texts.withdrawRisk1(appName), texts.withdrawRisk2],
    );
  }

  /// 先关闭弹层，request 等关闭动画结束后再清理，避免动画过程中画出没有金额的空弹窗。
  void _closeModal() {
    _autoSubmittedOrder = null;
    modal.value = modal.value.copyWith(
      visible: false,
      precheckLoading: false,
      loading: false,
    );
    _pending = null;
  }

  /// 请求对象是否仍是当前弹窗对应的请求（按对象身份，不按订单号）。
  bool _isCurrent(MSXTransferRequest request) => identical(_pending, request);

  /// 提现不走预检接口，直接视为可确认。
  Future<MSXTransferPrecheck> _precheck(MSXTransferRequest request) {
    if (request.type == 'withdraw') {
      return Future.value(const MSXTransferPrecheck.skipped());
    }
    return repository.fetchTransferPrecheck(request, session: getSession());
  }

  /// 处理 H5 发来的 `requestTransferAuth` 消息，其他消息忽略。
  void handleBridgeMessage(String rawData) {
    final message = parseBridgeMessage(rawData);
    if (message is! MSXTransferBridgeMessage) return;

    final request = message.request;
    final now = _clock();
    final lastTime = _lastRequestTime;
    final duplicateInWindow = lastTime != null &&
        _lastRequestKey == request.debounceKey &&
        now.difference(lastTime) < debounceWindow;

    // 已有弹窗在进行中或短时间内重复提交：不再弹窗，直接告知 H5。
    if (_pending != null || _modalLifecycle || duplicateInWindow) {
      runScript(makeTransferErrorScript(
        outOrderNo: request.outOrderNo,
        message: texts.transferDuplicateRequest,
        code: 429,
      ));
      return;
    }

    _lastRequestKey = request.debounceKey;
    _lastRequestTime = now;
    _modalLifecycle = true;
    _pending = request;

    modal.value = MSXTransferModalState(
      visible: true,
      request: request,
      displayInfo: _buildDisplayInfo(request),
      precheckLoading: true,
    );

    _precheck(request).then((result) {
      // 预检期间弹窗可能已被取消或换成新请求，只更新仍对应本次请求的弹窗；
      // 用请求对象身份判断，订单号相同的新请求也不会被旧结果影响。
      final current = modal.value;
      if (isClosed || !current.visible || !_isCurrent(request)) {
        return;
      }
      modal.value =
          current.copyWith(precheckLoading: false, precheckResult: result);
      _maybeAutoSubmitWithdraw();
    }).catchError((Object error) {
      // 旧请求的预检失败不得关闭新请求的弹窗，也不得给 H5 回传旧订单的错误。
      if (isClosed || !_isCurrent(request)) return;
      final message = error is MSXOpenPlatformError
          ? error.message
          : texts.transferPrecheckFailed;
      _closeModal();
      runScript(makeTransferErrorScript(
        outOrderNo: request.outOrderNo,
        message: message,
        code: 0,
      ));
    });
  }

  /// 提现预检结束后自动走确认，每个订单只触发一次，提交条件仍由 [onConfirm] 判断。
  void _maybeAutoSubmitWithdraw() {
    final current = modal.value;
    final request = current.request;
    if (!current.visible ||
        request?.type != 'withdraw' ||
        current.precheckLoading) {
      return;
    }
    if (_autoSubmittedOrder == request!.outOrderNo) return;
    _autoSubmittedOrder = request.outOrderNo;
    onConfirm();
  }

  void onVerificationCodeChange(String code) {
    modal.value =
        modal.value.copyWith(verificationCode: code, errorMessage: '');
  }

  /// 用户确认划转：被预检拦截时不提交；失败时保留弹窗并展示原因。
  Future<void> onConfirm() async {
    final pending = _pending;
    if (pending == null) return;
    final current = modal.value;
    if (current.loading) return;
    final precheck = current.precheckResult;
    if (precheck != null && !precheck.canConfirm) return;

    modal.value = current.copyWith(loading: true, errorMessage: '');

    final MSXTransferResult result;
    try {
      // 预检要求 Google 验证时，先把 6 位验证码换成一次性 faResultId 再提交；
      // 换票失败不调用 confirm，留在弹窗内提示原因，用户可重新输入后重试。
      // faResultId 一次性有效，因此每次提交（含失败后的重试）都重新换票。
      String? verificationCode;
      if (current.verificationCode.isNotEmpty) {
        final exchange = await _exchangeGoogleCode(current.verificationCode);
        if (isClosed || !_isCurrent(pending)) return;
        if (!exchange.isSuccess) {
          modal.value = modal.value.copyWith(
            loading: false,
            errorMessage: texts.twoFaExchangeError(exchange),
          );
          return;
        }
        verificationCode = exchange.faResultId;
      }
      result = await repository.confirmTransfer(
        pending,
        session: getSession(),
        verificationCode: verificationCode,
      );
    } catch (error) {
      // 提交请求本身失败：只更新仍对应本次请求的弹窗，允许用户重试。
      if (isClosed || !_isCurrent(pending)) return;
      final message = error is MSXOpenPlatformError
          ? error.message
          : texts.transferFailedRetry;
      modal.value = modal.value.copyWith(loading: false, errorMessage: message);
      return;
    }

    // 0 处理中、1 成功都回调 H5；2 失败时留在弹窗内提示原因，允许用户重试。
    if (result.status == 2) {
      if (isClosed || !_isCurrent(pending)) return;
      modal.value = modal.value.copyWith(
        loading: false,
        errorMessage: result.failReason ?? texts.transferFailed,
      );
      return;
    }

    // 划转已被平台受理：此后回调 H5 失败只记录，不能进入"提交失败"的重试路径，
    // 否则用户重试会重复提交同一笔划转。
    try {
      await runScript(makeTransferSuccessScript(result));
    } catch (error) {
      debugPrint('[WebGame] 划转结果回调 H5 失败: ${error.runtimeType}');
    }
    if (isClosed) return;
    if (_isCurrent(pending)) _closeModal();
  }

  /// 用户取消：关闭弹窗并通知 H5。
  void onCancel() {
    final pending = _pending;
    _closeModal();
    if (pending != null) {
      runScript(makeTransferCancelScript(
        outOrderNo: pending.outOrderNo,
        reason: 'user_cancelled',
      ));
    }
  }

  /// 弹层完全关闭后清理状态，并允许接收新的划转请求。
  void onDismissComplete() {
    _modalLifecycle = false;
    _pending = null;
    modal.value = const MSXTransferModalState();
  }

  @override
  void onClose() {
    modal.close();
    super.onClose();
  }
}
