import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

import 'msx_web_game_models.dart';
import 'msx_web_game_theme.dart';
import 'msx_web_game_transfer_controller.dart';

/// 资金划转底部弹层的展示与关闭管理，对应 RN `TransferAuthModal.tsx` 里的 BottomCard 生命周期。
///
/// 控制器的 `modal.visible` 变为 true 时压入弹层路由；变为 false（划转成功、预检失败或取消）时
/// 以“程序关闭”方式弹出，不会再触发一次取消回调。用户手势或返回键关闭弹层时调用
/// [MSXWebGameTransferController.onCancel]。无论哪种方式，弹层完全关闭后都会调用
/// [MSXWebGameTransferController.onDismissComplete]，让控制器接受新的划转请求。
class MSXWebGameTransferSheetPresenter {
  MSXWebGameTransferSheetPresenter({
    required this.controller,
    required this.contextGetter,
    required this.theme,
  });

  final MSXWebGameTransferController controller;

  /// 返回页面当前仍挂载的 context；页面销毁后返回 null。
  final BuildContext? Function() contextGetter;

  /// 返回当前页面主题（dark / light）。
  final String Function() theme;

  Worker? _worker;
  Route<void>? _route;
  bool _programmaticClose = false;
  bool _disposed = false;

  /// 开始监听弹层可见状态，由页面在 initState 后调用一次。
  void attach() {
    _worker ??= ever<MSXTransferModalState>(
      controller.modal,
      (state) => _sync(state.visible),
    );
  }

  /// 停止监听并关闭仍在展示的弹层，由页面 dispose 时调用。
  void dispose() {
    _disposed = true;
    _worker?.dispose();
    _worker = null;
    final route = _route;
    if (route != null) {
      _programmaticClose = true;
      if (route.navigator != null) {
        route.navigator!.removeRoute(route);
      }
    }
  }

  void _sync(bool visible) {
    if (visible && _route == null) {
      _present();
    } else if (!visible && _route != null) {
      _dismiss();
    }
  }

  void _present() {
    final context = contextGetter();
    if (context == null) return;
    final navigator = Navigator.of(context);
    final route = ModalBottomSheetRoute<void>(
      builder: (_) =>
          MSXWebGameTransferSheet(controller: controller, theme: theme),
      capturedThemes:
          InheritedTheme.capture(from: context, to: navigator.context),
      isScrollControlled: true,
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      backgroundColor: Colors.transparent,
      modalBarrierColor: const Color(0x99000000),
      isDismissible: true,
      enableDrag: false,
    );
    _route = route;
    _programmaticClose = false;
    navigator.push<void>(route).whenComplete(() {
      // 弹层完全关闭：用户主动关闭时通知 H5 取消，随后释放控制器的弹窗占用状态。
      // 页面已销毁时控制器也会被释放，不再回调。
      if (_disposed) return;
      final cancelledByUser = !_programmaticClose;
      _route = null;
      _programmaticClose = false;
      if (cancelledByUser) controller.onCancel();
      controller.onDismissComplete();
    });
  }

  void _dismiss() {
    final route = _route;
    if (route == null) return;
    _programmaticClose = true;
    final navigator = route.navigator;
    if (navigator == null) return;
    // 位于栈顶时走正常弹出动画，否则直接移除，避免误弹出其他页面。
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }
}

/// 资金划转弹层内容：摘要、风控提示、2FA 输入和操作按钮。
class MSXWebGameTransferSheet extends StatefulWidget {
  const MSXWebGameTransferSheet({
    super.key,
    required this.controller,
    required this.theme,
  });

  final MSXWebGameTransferController controller;
  final String Function() theme;

  @override
  State<MSXWebGameTransferSheet> createState() =>
      _MSXWebGameTransferSheetState();
}

class _MSXWebGameTransferSheetState extends State<MSXWebGameTransferSheet> {
  final TextEditingController _codeController = TextEditingController();

  MSXWebGameTransferController get _controller => widget.controller;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  /// 只保留数字且最多 6 位，并同步输入框和控制器。
  String _normalizeCode(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.length > 6 ? digits.substring(0, 6) : digits;
  }

  void _onCodeChanged(String text) {
    final code = _normalizeCode(text);
    _controller.onVerificationCodeChange(code);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final code = _normalizeCode(data?.text ?? '');
    _codeController.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
    _controller.onVerificationCodeChange(code);
  }

  /// 风控阻断文案：已知原因码走本地化，否则展示服务端原文。
  String _blockedMessage(BuildContext context, MSXTransferPrecheck precheck) {
    final l10n = context.l10n();
    final reason =
        precheck.blockReason ?? precheck.securityVerification.blockedReason;
    if (reason == '2fa_not_enabled') return l10n.web_game_transfer_2fa_required;
    if (reason == 'security_changed_within_24h') {
      return l10n.web_game_transfer_security_changed;
    }
    return reason.isNotEmpty ? reason : l10n.web_game_transfer_blocked_default;
  }

  @override
  Widget build(BuildContext context) {
    final colors = MSXTransferModalColors.of(widget.theme());
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final maxHeight =
        MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).top;

    return Obx(() {
      final state = _controller.modal.value;
      // 提交中禁止返回键和点击遮罩关闭，与 RN 的 clickisable={!loading} 一致。
      return PopScope(
        canPop: !state.loading,
        child: Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          decoration: BoxDecoration(
            color: colors.sheetBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: bottomInset > 0
                ? bottomInset + 8
                : (safeBottom > 0 ? safeBottom + 20 : 20),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: SingleChildScrollView(
              child: _buildContent(context, state, colors),
            ),
          ),
        ),
      );
    });
  }

  /// 弹层主体：标题 → 预检加载 / 摘要 + 提示或阻断说明 → 按钮区。
  Widget _buildContent(
    BuildContext context,
    MSXTransferModalState state,
    MSXTransferModalColors colors,
  ) {
    final l10n = context.l10n();
    final request = state.request;
    final precheck = state.precheckResult;
    final isBlocked = precheck != null && !precheck.canConfirm;
    final verification = precheck?.securityVerification;
    final needs2FA = verification != null &&
        verification.required &&
        verification.verificationType == 'totp_2fa' &&
        !isBlocked;
    final codeValid =
        !needs2FA || RegExp(r'^\d{6}$').hasMatch(state.verificationCode);
    final confirmDisabled =
        state.loading || state.precheckLoading || isBlocked || !codeValid;
    final isDeposit = request?.type == 'deposit';
    final title =
        isDeposit ? l10n.xcard_confirm_recharge : l10n.stonks_withdraw_confirm;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colors.title,
          ),
        ),
        const SizedBox(height: 20),
        if (state.precheckLoading)
          _buildPrecheckLoader(l10n.web_game_transfer_precheck_loading, colors)
        else ...[
          if (request != null) _buildSummary(context, request, colors),
          if (isBlocked)
            _buildBlockedBox(
                context, _blockedMessage(context, precheck), colors)
          else ...[
            _buildTips(
              [
                l10n.web_game_transfer_default_tip_1,
                l10n.web_game_transfer_default_tip_2
              ],
              colors,
            ),
            if (needs2FA) _buildCodeInput(context, state, colors),
            if (state.errorMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  state.errorMessage,
                  style: TextStyle(
                      fontSize: 12, height: 18 / 12, color: colors.blockedText),
                ),
              ),
          ],
        ],
        _buildActions(
            context, state, colors, isDeposit, isBlocked, confirmDisabled),
      ],
    );
  }

  Widget _buildPrecheckLoader(String text, MSXTransferModalColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child:
                CircularProgressIndicator(strokeWidth: 2, color: colors.loader),
          ),
          const SizedBox(width: 10),
          Text(text,
              style: TextStyle(fontSize: 14, color: colors.secondaryText)),
        ],
      ),
    );
  }

  /// 摘要卡片：划转金额、目标账户和订单号。
  Widget _buildSummary(
    BuildContext context,
    MSXTransferRequest request,
    MSXTransferModalColors colors,
  ) {
    final l10n = context.l10n();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.summaryBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: l10n.web_game_transfer_amount,
            value: '${request.amount} ${request.asset}',
            colors: colors,
            isAmount: true,
          ),
          _SummaryRow(
            label: l10n.web_game_transfer_to,
            value: l10n.web_game_ai_quant_deposit,
            colors: colors,
          ),
          _SummaryRow(
            label: l10n.web_game_transfer_order_no,
            value: request.outOrderNo,
            colors: colors,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildBlockedBox(
    BuildContext context,
    String message,
    MSXTransferModalColors colors,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4, bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.blockedBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.blockedBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().web_game_transfer_blocked_title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colors.blockedTitle,
            ),
          ),
          const SizedBox(height: 6),
          Text(message,
              style: TextStyle(fontSize: 13, color: colors.blockedText)),
        ],
      ),
    );
  }

  Widget _buildTips(List<String> tips, MSXTransferModalColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          for (final tip in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '·',
                    style: TextStyle(
                        fontSize: 14, height: 20 / 14, color: colors.mutedText),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(tip,
                        style:
                            TextStyle(fontSize: 12, color: colors.mutedText)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// 6 位 Google 验证码输入框，右侧提供粘贴入口。
  Widget _buildCodeInput(
    BuildContext context,
    MSXTransferModalState state,
    MSXTransferModalColors colors,
  ) {
    final l10n = context.l10n();
    // 输入框内容以控制器状态为准，外部清空（如重新打开弹层）时同步到文本框。
    if (_codeController.text != state.verificationCode) {
      _codeController.value = TextEditingValue(
        text: state.verificationCode,
        selection:
            TextSelection.collapsed(offset: state.verificationCode.length),
      );
    }
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.web_game_transfer_totp_label,
            style: TextStyle(
                fontSize: 14, height: 20 / 14, color: colors.formLabel),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _codeController,
            enabled: !state.loading,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            onChanged: _onCodeChanged,
            style: TextStyle(fontSize: 14, color: colors.formInputText),
            cursorColor: colors.formBorderFocused,
            decoration: InputDecoration(
              hintText: l10n.web_game_transfer_totp_placeholder,
              hintStyle: TextStyle(fontSize: 14, color: colors.formPlaceholder),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              enabledBorder: border(colors.formBorder),
              disabledBorder: border(colors.formBorder),
              focusedBorder: border(colors.formBorderFocused),
              suffixIcon: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: state.loading ? null : _paste,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      l10n.paste,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: colors.pasteLink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 按钮区：充值显示取消/确认；提现自动提交，只显示进度圈；被阻断时不显示操作。
  Widget _buildActions(
    BuildContext context,
    MSXTransferModalState state,
    MSXTransferModalColors colors,
    bool isDeposit,
    bool isBlocked,
    bool confirmDisabled,
  ) {
    final l10n = context.l10n();
    // 提现自动提交：进行中只显示进度圈；提交失败（errorMessage 非空）时
    // 回落到取消/重试按钮，避免用户卡在没有任何操作的弹窗里。
    final withdrawFailed = !isDeposit && state.errorMessage.isNotEmpty;
    if (!isDeposit && !withdrawFailed) {
      if (isBlocked) return const SizedBox.shrink();
      return SizedBox(
        height: 48,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child:
                CircularProgressIndicator(strokeWidth: 2, color: colors.loader),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: _PillButton(
              label: state.displayInfo?.cancelText ?? l10n.cancel,
              background: colors.cancelBackground,
              foreground: colors.cancelText,
              onTap: state.loading ? null : _controller.onCancel,
            ),
          ),
          if (!isBlocked) ...[
            const SizedBox(width: 12),
            Expanded(
              child: _PillButton(
                label: state.displayInfo?.confirmText ??
                    l10n.web_game_confirm_transfer,
                background: colors.confirmBackground,
                foreground: colors.confirmText,
                loading: state.loading,
                onTap: confirmDisabled ? null : _controller.onConfirm,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.colors,
    this.isAmount = false,
    this.isLast = false,
  });

  final String label;
  final String value;
  final MSXTransferModalColors colors;
  final bool isAmount;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(fontSize: 14, color: colors.secondaryText)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: isAmount ? 16 : 14,
                fontWeight: isAmount ? FontWeight.w600 : FontWeight.w500,
                color: colors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 胶囊按钮：[onTap] 为 null 时置灰不可点，加载中显示进度圈。
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.loading = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Opacity(
      opacity: disabled && !loading ? 0.5 : 1,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: loading ? null : onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: foreground),
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
