import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

typedef XCardVerifyCallBack = Function(String code);

/// 唤起 XCard 谷歌验证码底部安全验证弹窗
///
/// 严格对齐设计稿 `充卡 · 07 谷歌验证码 · APP.png` 及 Web 端 `PayPassword.jsx` 校验逻辑：
/// 1. 若当前用户尚未绑定谷歌身份验证器（`googleAuth != 1`），优先展示“设置身份验证器App”引导底部弹窗，点击确认跳转安全中心绑定页；
/// 2. 若已绑定谷歌身份验证器，展示 6 位数字验证码输入弹窗（标题栏 + 副标题 + 6 位输入框 + 取消/确认按钮）。
Future showXCardVerifyDialog(
  BuildContext context, {
  required GlobalKey<MSXXCardVerifyDialogState> dialogKey,
  required String title,
  required String subtitle,
  required XCardVerifyCallBack onConfirm,
  bool? isGoogleBound,
  VoidCallback? onNavigateToBindGoogle,
}) {
  return showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    context: context,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: MSXXCardVerifyDialog(
          key: dialogKey,
          title: title,
          subtitle: subtitle,
          onConfirm: onConfirm,
          isGoogleBound: isGoogleBound,
          onNavigateToBindGoogle: onNavigateToBindGoogle,
        ),
      );
    },
  );
}

class MSXXCardVerifyDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final XCardVerifyCallBack onConfirm;
  final bool? isGoogleBound;
  final VoidCallback? onNavigateToBindGoogle;

  const MSXXCardVerifyDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onConfirm,
    this.isGoogleBound,
    this.onNavigateToBindGoogle,
  });

  @override
  State<MSXXCardVerifyDialog> createState() => MSXXCardVerifyDialogState();
}

class MSXXCardVerifyDialogState extends State<MSXXCardVerifyDialog> {
  final TextEditingController _pinController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _code = '';
  String? _errorMsg;
  bool _isLoading = false;

  /// 判断当前用户是否已绑定谷歌身份验证器（对齐 Web `userInfo?.two_fa_enabled`）
  /// 当存在显式传入 `isGoogleBound` 时优先使用；否则读取 `MSXUserInfoManager` 中的 `googleAuth == 1`
  bool get _hasBoundGoogleAuth {
    if (widget.isGoogleBound != null) {
      return widget.isGoogleBound!;
    }
    final userInfo = MSXUserInfoManager().getUserInfo();
    if (userInfo == null) {
      return true;
    }
    return userInfo.googleAuth == 1;
  }

  @override
  void dispose() {
    _pinController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// 展示校验失败错误提示并解除提交加载态
  void showErrorMsg(String msg) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMsg = msg;
    });
  }

  /// 关闭当前谷歌验证弹窗
  void closeDialog() {
    if (!mounted) return;
    Navigator.pop(context);
  }

  /// 点击“确认”按钮触发验证码校验回调
  void _onConfirmTap() {
    if (_code.length < 6 || _isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    widget.onConfirm(_code);
  }

  /// 未绑定谷歌验证器时点击“确认”：先关闭当前底部弹窗，再跳转到安全中心谷歌验证器绑定页
  void _onGoBindGoogleTap() {
    closeDialog();
    if (widget.onNavigateToBindGoogle != null) {
      widget.onNavigateToBindGoogle!();
      return;
    }
    MSXSecurityCenterRouters.goFaItemManagementPage(
      context,
      faType: MSXSecurityFaType.ga,
    );
  }

  /// 构建未绑定谷歌身份验证器时的引导绑定视图（对齐 Web `PayPassword.jsx` 的 `bind2FaElement`）
  Widget _buildBindGooglePrompt(
    BuildContext context, {
    required bool isDark,
    required double bottomSafe,
  }) {
    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 16,
        right: 16,
        bottom: bottomSafe > 0 ? bottomSafe + 16 : 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 顶部标题栏：左侧“设置身份验证器App”粗体标题，右侧关闭按钮 ×
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  MSXGlobalTransferStrings.tr(
                      context, 'stonks_authenticator_app_setup'),
                  style: context.font20().copyWith(
                        fontWeight: MSXFontWeightXT.bold,
                        color: context.cvColors().textFirst,
                      ),
                ),
              ),
              GestureDetector(
                key: const Key('xcard_verify_close_btn'),
                onTap: closeDialog,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 22,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. 引导绑定提示文案
          Text(
            MSXGlobalTransferStrings.tr(
                context, 'stonks_authenticator_app_bind_required_tip'),
            style: context.font14().copyWith(
                  color: const Color(0xFF86909C),
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(height: 32),

          // 3. 底部操作按钮行：左侧“取消”关闭弹窗，右侧“确认”跳转绑定身份验证器页面
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  key: const Key('xcard_bind_2fa_cancel_btn'),
                  onTap: closeDialog,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2B2E33)
                          : const Color(0xFFF2F4F6),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      context.l10n().cancel,
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: context.cvColors().textFirst,
                          ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: GestureDetector(
                  key: const Key('xcard_bind_2fa_confirm_btn'),
                  onTap: _onGoBindGoogleTap,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.cvColors().textFirst,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      context.l10n().confirm,
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.bold,
                            color: context.cvColors().bgFirst,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Get.isDarkMode;
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    // 若当前用户未绑定谷歌身份验证器，直接展示“设置身份验证器App”引导弹窗
    if (!_hasBoundGoogleAuth) {
      return _buildBindGooglePrompt(
        context,
        isDark: isDark,
        bottomSafe: bottomSafe,
      );
    }

    final bool canConfirm = _code.length == 6 && !_isLoading;
    final Color boxFillColor =
        isDark ? const Color(0xFF1E2026) : const Color(0xFFF2F4F6);
    final Color errorColor = context.cvColors().red;

    // 谷歌验证码弹窗主体布局：标题栏 -> 副标题 -> 6位验证码输入框 -> 错误提示 -> 底部取消/确认双胶囊按钮
    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 16,
        right: 16,
        bottom: bottomSafe > 0 ? bottomSafe + 16 : 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 顶部标题栏：左侧粗体标题，右侧关闭按钮 ×
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: context.font20().copyWith(
                      fontWeight: MSXFontWeightXT.bold,
                      color: context.cvColors().textFirst,
                    ),
              ),
              GestureDetector(
                key: const Key('xcard_verify_close_btn'),
                onTap: closeDialog,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 22,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. 副标题说明文案：14号次要灰字
          Text(
            widget.subtitle,
            style: context.font14().copyWith(
                  color: const Color(0xFF86909C),
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(height: 24),

          // 3. 6位验证码输入框：聚焦态白底黑框+绿色竖线光标，默认/已输入态浅灰底无边框
          LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 343.0;
              final itemWidth =
                  ((availableWidth - 5 * 10) / 6).clamp(40.0, 52.0);
              final separatorWidth = availableWidth > itemWidth * 6
                  ? (availableWidth - itemWidth * 6) / 5
                  : 8.0;

              final defaultPinTheme = PinTheme(
                width: itemWidth,
                height: 56,
                textStyle: context.font20().copyWith(
                      fontWeight: MSXFontWeightXT.bold,
                      color: context.cvColors().textFirst,
                    ),
                decoration: BoxDecoration(
                  color: boxFillColor,
                  borderRadius: BorderRadius.circular(8),
                  border: _errorMsg != null
                      ? Border.all(color: errorColor, width: 1)
                      : null,
                ),
              );

              final focusedPinTheme = defaultPinTheme.copyWith(
                decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _errorMsg != null
                        ? errorColor
                        : context.cvColors().textFirst,
                    width: 1,
                  ),
                ),
              );

              return Directionality(
                textDirection: TextDirection.ltr,
                child: Pinput(
                  key: const Key('xcard_verify_pinput'),
                  length: 6,
                  controller: _pinController,
                  focusNode: _focusNode,
                  autofocus: true,
                  obscureText: false,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  separatorBuilder: (_) => SizedBox(width: separatorWidth),
                  defaultPinTheme: defaultPinTheme,
                  focusedPinTheme: focusedPinTheme,
                  submittedPinTheme: defaultPinTheme,
                  cursor: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 2,
                        height: 22,
                        color: const Color(0xFF95CD21),
                      ),
                    ],
                  ),
                  onCompleted: (val) {
                    setState(() {
                      _code = val;
                    });
                  },
                  onChanged: (val) {
                    setState(() {
                      _code = val;
                      if (_errorMsg != null) _errorMsg = null;
                    });
                  },
                ),
              );
            },
          ),

          if (_errorMsg != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _errorMsg!,
                style: context.cvColors().red.s12W400,
              ),
            ),
          const SizedBox(height: 32),

          // 4. 底部操作按钮行：左侧“取消”浅灰胶囊，右侧“确认”胶囊（满6位前浅灰禁用，满6位后黑底白字）
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  key: const Key('xcard_verify_cancel_btn'),
                  onTap: closeDialog,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2B2E33)
                          : const Color(0xFFF2F4F6),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      context.l10n().cancel,
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: context.cvColors().textFirst,
                          ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: GestureDetector(
                  key: const Key('xcard_verify_confirm_btn'),
                  onTap: canConfirm ? _onConfirmTap : null,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: canConfirm
                          ? context.cvColors().textFirst
                          : (isDark
                              ? const Color(0xFF2B2E33)
                              : const Color(0xFFF2F4F6)),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.cvColors().bgFirst,
                            ),
                          )
                        : Text(
                            context.l10n().confirm,
                            style: context.font16().copyWith(
                                  fontWeight: canConfirm
                                      ? MSXFontWeightXT.bold
                                      : MSXFontWeightXT.medium,
                                  color: canConfirm
                                      ? context.cvColors().bgFirst
                                      : (isDark
                                          ? const Color(0xFF5C626E)
                                          : const Color(0xFF9EA4AF)),
                                ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
