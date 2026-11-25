import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'msx_web_game_models.dart';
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
  });

  final MSXWebGameTransferController controller;

  /// 返回页面当前仍挂载的 context；页面销毁后返回 null。
  final BuildContext? Function() contextGetter;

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
      builder: (_) => MSXWebGameTransferSheet(controller: controller),
      capturedThemes:
          InheritedTheme.capture(from: context, to: navigator.context),
      isScrollControlled: true,
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      backgroundColor: Colors.transparent,
      // 遮罩取设计稿 bg/mask 令牌，随 App 主题变化。
      modalBarrierColor: context.cvColors().bgMask,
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

/// 资金划转弹层内容，样式对应设计稿“确认充值”弹窗：
/// 标题栏（标题 + 关闭）→ 金额与说明 → Google 验证码输入 → 取消 / 确认按钮。
class MSXWebGameTransferSheet extends StatefulWidget {
  const MSXWebGameTransferSheet({super.key, required this.controller});

  final MSXWebGameTransferController controller;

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

  /// 点击“去绑定”：先取消当前划转（H5 收到取消回调并关闭弹层），再跳转谷歌验证器绑定入口。
  /// 弹层关闭后 context 会失效，因此提前取得路由对象。
  void _goBindGoogleAuth() {
    final router = GoRouter.of(context);
    _controller.onCancel();
    router.push(
      '${MSXSecurityCenterRouters.faItemManagement}'
      '?faType=${MSXSecurityFaType.ga.value}',
    );
  }

  /// 风控阻断原因：优先取预检结果里的阻断原因，其次取安全校验里的原因。
  String _blockReason(MSXTransferPrecheck precheck) =>
      precheck.blockReason ?? precheck.securityVerification.blockedReason;

  /// 风控阻断文案：已知原因码走本地化，否则展示服务端原文。
  String _blockedMessage(BuildContext context, MSXTransferPrecheck precheck) {
    final l10n = context.l10n();
    final reason = _blockReason(precheck);
    if (reason == '2fa_not_enabled') return l10n.web_game_transfer_2fa_required;
    if (reason == 'security_changed_within_24h') {
      return l10n.web_game_transfer_security_changed;
    }
    return reason.isNotEmpty ? reason : l10n.web_game_transfer_blocked_default;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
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
            color: colors.bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          // 键盘弹出时贴着键盘；否则留出底部安全区（对应设计稿底部 Home 指示条区域）。
          padding: EdgeInsets.only(
            bottom: bottomInset > 0 ? bottomInset : safeBottom,
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: SingleChildScrollView(
              child: _buildContent(context, state),
            ),
          ),
        ),
      );
    });
  }

  /// 弹层主体：标题栏 → 预检加载 / 金额 + 说明 + 验证码 → 按钮区。
  Widget _buildContent(BuildContext context, MSXTransferModalState state) {
    final l10n = context.l10n();
    final request = state.request;
    final precheck = state.precheckResult;
    final isBlocked = precheck != null && !precheck.canConfirm;
    // 未开启 2FA：设计稿以“未绑定谷歌验证器 + 去绑定”的禁用输入框展示，而不是整块阻断提示。
    final gaNotBound = isBlocked && _blockReason(precheck) == '2fa_not_enabled';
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

    // 正文区块之间统一 16 间距，对应设计稿“弹窗内容”的 gap。
    final body = <Widget>[
      if (state.precheckLoading)
        _buildPrecheckLoader(context, l10n.web_game_transfer_precheck_loading)
      else ...[
        if (request != null) _buildAmountRow(context, request),
        if (isBlocked && !gaNotBound)
          _buildBlockedBox(context, _blockedMessage(context, precheck))
        else ...[
          _buildTip(
            context,
            isDeposit
                ? [l10n.web_game_transfer_deposit_tip]
                : [
                    l10n.web_game_transfer_default_tip_1,
                    l10n.web_game_transfer_default_tip_2,
                  ],
          ),
          if (needs2FA || gaNotBound)
            _buildCodeInput(context, state, notBound: gaNotBound),
          if (state.errorMessage.isNotEmpty)
            Text(
              state.errorMessage,
              style: context.cvColors().textError.s12W400,
            ),
        ],
      ],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context, title, state.loading),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < body.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                body[i],
              ],
            ],
          ),
        ),
        _buildActions(
          context,
          state,
          isDeposit: isDeposit,
          isBlocked: isBlocked,
          gaNotBound: gaNotBound,
          confirmDisabled: confirmDisabled,
        ),
      ],
    );
  }

  /// 标题栏：左侧标题（18 Medium），右侧 16×16 关闭图标；提交中不可关闭。
  Widget _buildHeader(BuildContext context, String title, bool loading) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(title, style: colors.textFirst.s18W500),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: loading ? null : () => Navigator.of(context).pop(),
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: SvgPicture.asset(
                ImagesIconAsset.assetSvgClose,
                width: 16,
                height: 16,
                colorFilter:
                    ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrecheckLoader(BuildContext context, String text) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.textBrand,
            ),
          ),
          const SizedBox(width: 10),
          Text(text, style: colors.textSecond.s14W400),
        ],
      ),
    );
  }

  /// 金额行：左侧“金额”标签（次要色），右侧金额与币种（主色 Medium）。
  Widget _buildAmountRow(BuildContext context, MSXTransferRequest request) {
    final colors = context.cvColors();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          context.l10n().web_game_transfer_amount,
          style: colors.textSecond.s14W400,
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            '${request.amount} ${request.asset}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: colors.textFirst.s14W500,
          ),
        ),
      ],
    );
  }

  /// 风控阻断说明（非“未绑定 2FA”的其他原因，如 24 小时内安全设置变更）。
  Widget _buildBlockedBox(BuildContext context, String message) {
    final colors = context.cvColors();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.bgRed,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().web_game_transfer_blocked_title,
            style: colors.textError.s14W500,
          ),
          const SizedBox(height: 4),
          Text(message, style: colors.textError.s12W400),
        ],
      ),
    );
  }

  /// 说明文案：每条以“·”开头，12 号次要色。
  Widget _buildTip(BuildContext context, List<String> tips) {
    final style = context.cvColors().textSecond.s12W400;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final tip in tips)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('· $tip', style: style),
          ),
      ],
    );
  }

  /// Google 验证码输入：标签 + 48 高输入框。
  /// [notBound] 为 true 时输入框禁用，提示“未绑定谷歌验证器”，右侧显示“去绑定”；
  /// 否则右侧显示“粘贴”，仅允许输入 6 位数字。
  Widget _buildCodeInput(
    BuildContext context,
    MSXTransferModalState state, {
    required bool notBound,
  }) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    // 输入框内容以控制器状态为准，外部清空（如重新打开弹层）时同步到文本框。
    if (_codeController.text != state.verificationCode) {
      _codeController.value = TextEditingValue(
        text: state.verificationCode,
        selection:
            TextSelection.collapsed(offset: state.verificationCode.length),
      );
    }
    final hintStyle = colors.textThird.s14W500;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.web_game_transfer_totp_label,
          style: colors.textFirst.s14W400,
        ),
        const SizedBox(height: 4),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colors.bgInput,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Expanded(
                child: notBound
                    ? Text(
                        l10n.web_game_transfer_ga_not_bound,
                        style: hintStyle,
                      )
                    : TextField(
                        controller: _codeController,
                        enabled: !state.loading,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        onChanged: _onCodeChanged,
                        style: colors.textFirst.s14W500,
                        cursorColor: colors.textBrand,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          hintText: l10n.web_game_transfer_totp_placeholder,
                          hintStyle: hintStyle,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: notBound
                    ? _goBindGoogleAuth
                    : (state.loading ? null : _paste),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Text(
                    notBound ? l10n.web_game_transfer_go_bind : l10n.paste,
                    style: colors.textBrand.s14W400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 按钮区：充值显示取消/确认；提现自动提交，只显示进度圈；
  /// 未绑定 2FA 时确认置灰；其他风控阻断时只保留取消。
  Widget _buildActions(
    BuildContext context,
    MSXTransferModalState state, {
    required bool isDeposit,
    required bool isBlocked,
    required bool gaNotBound,
    required bool confirmDisabled,
  }) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    // 提现自动提交：进行中只显示进度圈；提交失败（errorMessage 非空）时
    // 回落到取消/重试按钮，避免用户卡在没有任何操作的弹窗里。
    final withdrawFailed = !isDeposit && state.errorMessage.isNotEmpty;
    if (!isDeposit && !withdrawFailed) {
      if (isBlocked) return const SizedBox(height: 16);
      return SizedBox(
        height: 72,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.textBrand,
            ),
          ),
        ),
      );
    }

    final showConfirm = !isBlocked || gaNotBound;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _PillButton(
              label: state.displayInfo?.cancelText ?? l10n.cancel,
              background: colors.btnSoft,
              textStyle: colors.textFirst.s14W500,
              onTap: state.loading ? null : _controller.onCancel,
            ),
          ),
          if (showConfirm) ...[
            const SizedBox(width: 16),
            Expanded(
              child: _PillButton(
                label: state.displayInfo?.confirmText ??
                    (isDeposit
                        ? l10n.xcard_confirm_recharge
                        : l10n.web_game_confirm_transfer),
                background: colors.btnPrimary,
                textStyle: colors.textInverseMain.s14W500,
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

/// 胶囊按钮（高 40）：[onTap] 为 null 时置灰不可点，加载中显示进度圈。
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.background,
    required this.textStyle,
    required this.onTap,
    this.loading = false,
  });

  final String label;
  final Color background;
  final TextStyle textStyle;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Opacity(
      opacity: disabled && !loading ? 0.5 : 1,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: loading ? null : onTap,
          child: SizedBox(
            height: 40,
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: textStyle.color,
                      ),
                    )
                  : Text(label, style: textStyle),
            ),
          ),
        ),
      ),
    );
  }
}
