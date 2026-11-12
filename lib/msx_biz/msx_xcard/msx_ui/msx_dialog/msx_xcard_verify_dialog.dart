import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';

typedef XCardVerifyCallBack = Function(String code);

/// 解析谷歌安全验证弹窗当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
bool _isDarkVerifySheetTheme(BuildContext context) {
  final inherited = MSXAppTheme.maybeOf(context);
  if (inherited != null) {
    return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
  }
  return Theme.of(context).brightness == Brightness.dark ||
      MSXAppInfoManager().isDark() ||
      Get.isDarkMode;
}

/// 解析谷歌安全验证弹窗当前上下文对应的浅色 / 深色双主题色板
MSXColors _resolveVerifySheetColors(BuildContext context, {bool? isDark}) {
  final inherited = MSXAppTheme.maybeOf(context);
  if (inherited != null) {
    return inherited.theme.colors;
  }
  final resolvedIsDark = isDark ?? _isDarkVerifySheetTheme(context);
  return resolvedIsDark ? MSXColors.dark() : MSXColors.light();
}

/// 唤起 XCard 谷歌验证码底部安全验证弹窗
///
/// 严格对齐设计稿 `充卡 · 07 谷歌验证码 · APP.png` 并接入统一安全中心 `faBizType=21` 换票协议：
/// 1. 若当前用户尚未绑定谷歌身份验证器（`googleAuth != 1` 或预检未返回 GA 项），优先展示“设置身份验证器App”引导底部弹窗；
/// 2. 若已绑定谷歌身份验证器，展示 6 位数字验证码输入弹窗，点击确认后先经 `getFaCheckItem?faBizType=21` →
///    `checkSendCode` → `getFaResultV2` 换取 32 位一次性 `faResultId`，再回调给下游业务接口作为 `twoFACode`。
Future showXCardVerifyDialog(
  BuildContext context, {
  required GlobalKey<MSXXCardVerifyDialogState> dialogKey,
  required String title,
  required String subtitle,
  required XCardVerifyCallBack onConfirm,
  bool? isGoogleBound,
  VoidCallback? onNavigateToBindGoogle,
  MSXXCardRepository? repository,
  String? faBizType,
}) {
  final callerColors = _resolveVerifySheetColors(context);
  return showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    context: context,
    barrierColor: callerColors.bgMask,
    backgroundColor: Colors.transparent,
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
          repository: repository,
          faBizType: faBizType,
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
  final MSXXCardRepository? repository;
  final String? faBizType;

  const MSXXCardVerifyDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onConfirm,
    this.isGoogleBound,
    this.onNavigateToBindGoogle,
    this.repository,
    this.faBizType,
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
  bool _forceBindPrompt = false;

  /// 判断当前用户是否已绑定谷歌身份验证器（对齐 Web `userInfo?.two_fa_enabled` 与安全中心实时预检状态）
  /// 当服务端预检确认未绑定 GA 时强制进入引导绑定；否则优先使用 `isGoogleBound`，兜底读取 `MSXUserInfoManager.googleAuth == 1`
  bool get _hasBoundGoogleAuth {
    if (_forceBindPrompt) {
      return false;
    }
    if (widget.isGoogleBound != null) {
      return widget.isGoogleBound!;
    }
    final userInfo = MSXUserInfoManager().getUserInfo();
    if (userInfo == null) {
      return true;
    }
    return userInfo.googleAuth == 1;
  }

  MSXXCardRepository _resolveRepository() {
    if (widget.repository != null) {
      return widget.repository!;
    }
    if (Get.isRegistered<MSXXcardController>()) {
      return Get.find<MSXXcardController>().repository;
    }
    return MSXXCardRepository();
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

  /// 点击“确认”按钮：先经统一安全中心 `faBizType=21` 换取 32 位 `faResultId`，通过后再触发下游业务回调
  Future<void> _onConfirmTap() async {
    if (_code.length < 6 || _isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    final exchangeRes = await _resolveRepository().exchangeGoogle2FaCode(
      _code,
      faBizType: widget.faBizType,
    );
    if (!mounted) return;

    if (!exchangeRes.isSuccess) {
      if (exchangeRes.requiresBindGoogle) {
        setState(() {
          _isLoading = false;
          _errorMsg = null;
          _forceBindPrompt = true;
        });
        return;
      }
      showErrorMsg(MSXXCard2FaService.resolveErrorMessage(context, exchangeRes));
      return;
    }

    try {
      await Future.sync(() => widget.onConfirm(exchangeRes.faResultId!));
    } catch (error) {
      debugPrint(
        '[MSXXCardVerifyDialog] onConfirm failed: ${error.runtimeType}',
      );
      if (mounted) {
        showErrorMsg(
          MSXXCard2FaService.resolveErrorMessage(
            context,
            const MSXXCard2FaExchangeResult.failure(),
          ),
        );
      }
    }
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

  /// 构建未绑定谷歌身份验证器时的引导绑定视图（对齐 Web `PayPassword.jsx` 的 `bind2FaElement`，支持浅/深双主题）
  Widget _buildBindGooglePrompt(
    BuildContext context, {
    required MSXColors colors,
    required double bottomSafe,
  }) {
    return Container(
      key: const Key('xcard_verify_sheet_container'),
      decoration: BoxDecoration(
        color: colors.bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
                        color: colors.textFirst,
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
                    color: colors.textFirst,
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
                  color: colors.textSecond,
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(height: 32),

          // 3. 底部操作按钮行：左侧“取消”次级胶囊按钮，右侧“确认”反色主胶囊按钮（适配浅/深双主题）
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
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      context.l10n().cancel,
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: colors.textFirst,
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
                      color: colors.textFirst,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      context.l10n().confirm,
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.bold,
                            color: colors.bgFirst,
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
    final isDark = _isDarkVerifySheetTheme(context);
    final colors = _resolveVerifySheetColors(context, isDark: isDark);
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    // 若当前用户未绑定谷歌身份验证器，直接展示“设置身份验证器App”引导弹窗
    if (!_hasBoundGoogleAuth) {
      return _buildBindGooglePrompt(
        context,
        colors: colors,
        bottomSafe: bottomSafe,
      );
    }

    final bool canConfirm = _code.length == 6 && !_isLoading;
    final Color boxFillColor = colors.bgInput;
    final Color focusedFillColor = isDark ? colors.bgInput : colors.bgFirst;
    final Color errorColor = colors.textError;
    final Color cursorColor =
        isDark ? const Color(0xFFBCFF2F) : const Color(0xFF95CD21);
    final Color disabledTextColor =
        isDark ? const Color(0xFF5C626E) : const Color(0xFF9EA4AF);

    // 谷歌安全验证/查看敏感信息弹窗主体布局（支持浅/深双主题动态响应）：标题栏 -> 副标题 -> 6位验证码输入框 -> 错误提示 -> 底部取消/确认双胶囊按钮
    return Container(
      key: const Key('xcard_verify_sheet_container'),
      decoration: BoxDecoration(
        color: colors.bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
                      color: colors.textFirst,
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
                    color: colors.textFirst,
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
                  color: colors.textSecond,
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(height: 24),

          // 3. 6位验证码输入框：浅色模式浅灰底/聚焦白底黑框，深色模式深灰底/聚焦白框，配品牌绿竖线光标
          LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth =
                  constraints.maxWidth.isFinite ? constraints.maxWidth : 343.0;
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
                      color: colors.textFirst,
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
                  color: focusedFillColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _errorMsg != null ? errorColor : colors.borderInput,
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
                        color: cursorColor,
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
                style: context.font12().copyWith(
                      color: errorColor,
                      fontWeight: MSXFontWeightXT.regular,
                    ),
              ),
            ),
          const SizedBox(height: 32),

          // 4. 底部操作按钮行：左侧“取消”次级胶囊，右侧“确认”胶囊（满6位前禁用灰字，满6位后反色高亮）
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
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      context.l10n().cancel,
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: colors.textFirst,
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
                      color: canConfirm ? colors.textFirst : colors.bgInput,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.bgFirst,
                            ),
                          )
                        : Text(
                            context.l10n().confirm,
                            style: context.font16().copyWith(
                                  fontWeight: canConfirm
                                      ? MSXFontWeightXT.bold
                                      : MSXFontWeightXT.medium,
                                  color: canConfirm
                                      ? colors.bgFirst
                                      : disabledTextColor,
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
