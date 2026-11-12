import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';

/// 解析充卡弹窗当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
bool _isDarkRechargeSheetTheme(BuildContext context) {
  final inherited = MSXAppTheme.maybeOf(context);
  if (inherited != null) {
    return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
  }
  return Theme.of(context).brightness == Brightness.dark ||
      MSXAppInfoManager().isDark() ||
      Get.isDarkMode;
}

/// 解析充卡弹窗当前上下文对应的浅色 / 深色双主题色板
MSXColors _resolveRechargeSheetColors(BuildContext context, {bool? isDark}) {
  final inherited = MSXAppTheme.maybeOf(context);
  if (inherited != null) {
    return inherited.theme.colors;
  }
  final resolvedIsDark = isDark ?? _isDarkRechargeSheetTheme(context);
  return resolvedIsDark ? MSXColors.dark() : MSXColors.light();
}

/// 唤起 XCard 充卡底部弹窗
///
/// 严格还原设计稿 `/Users/may/Downloads/充卡弹窗`（`01 金额未填写`、`02 正在输入`、`03 已输入`、`04 余额不足`、`05 低于最小金额`、`07 谷歌验证码`）：
/// 1. 顶部栏：左侧 20号粗体“充卡”标题，右侧关闭按钮 `×`
/// 2. 顶部信息行：平铺展示“资金账户余额”与“所属卡号”（前 6 位 + `******` + 后 4 位，如 `409636******1210`）
/// 3. 充值金额输入区域：
///    - 浅灰圆角容器（`#F2F4F6`），聚焦态展示 1px 黑色边框 + 绿色光标 + 清除圆形按钮 `×`；报错态展示 1px 红色边框
///    - 右侧固定 `USDT` + 竖线分隔符 `|` + 品牌绿“全部”按钮（`#7AA61E`）
///    - 错误提示行：低于最小金额展示红字“充值金额不能小于最小充值金额 X USDT”；余额不足展示红字 + 绿色“去划转”内联链接
///    - 限额说明行：“充值金额范围 : $10 - 1000000”
/// 4. 充值明细区域：平铺展示充值金额、手续费（`$0（费率 0%）`）、预计到账金额、费用合计共 4 项
/// 5. 底部主按钮：全宽胶囊按钮“充卡 $X”，可提交时为黑底白字，不可提交时为浅灰底灰字禁用态；点击唤起谷歌验证码弹窗
Future<void> showXCardRechargeDialog(
  BuildContext context,
  String cardNo, {
  String? initialCardNumber,
  MSXXCardRepository? repository,
  VoidCallback? onSuccess,
}) async {
  final controller = Get.put(
    MSXXCardRechargeController(
      cardNo: cardNo,
      initialCardNumber: initialCardNumber,
      repository: repository,
    ),
  );

  final callerColors = _resolveRechargeSheetColors(context);

  await showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    context: context,
    barrierColor: callerColors.bgMask,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: _MSXXCardRechargeSheetContent(
          controller: controller,
          onSuccess: onSuccess,
        ),
      );
    },
  );
}

class _MSXXCardRechargeSheetContent extends StatefulWidget {
  final MSXXCardRechargeController controller;
  final VoidCallback? onSuccess;

  const _MSXXCardRechargeSheetContent({
    Key? key,
    required this.controller,
    this.onSuccess,
  }) : super(key: key);

  @override
  State<_MSXXCardRechargeSheetContent> createState() =>
      _MSXXCardRechargeSheetContentState();
}

class _MSXXCardRechargeSheetContentState
    extends State<_MSXXCardRechargeSheetContent> {
  MSXXCardRechargeController get controller => widget.controller;

  @override
  void dispose() {
    if (Get.isRegistered<MSXXCardRechargeController>()) {
      Get.delete<MSXXCardRechargeController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDarkRechargeSheetTheme(context);
    final colors = _resolveRechargeSheetColors(context, isDark: isDark);
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final Color brandGreen =
        isDark ? const Color(0xFFBCFF2F) : const Color(0xFF7AA61E);
    final Color cursorGreen =
        isDark ? const Color(0xFFBCFF2F) : const Color(0xFF95CD21);
    final Color secondaryGray = colors.textSecond;

    return Obx(() {
      final minAmtDec = Decimal.tryParse(
              controller.rechargeData.value['minAmt']?.toString() ?? '0') ??
          Decimal.zero;
      final maxAmtDec = Decimal.tryParse(
              controller.rechargeData.value['maxAmt']?.toString() ?? '0') ??
          Decimal.zero;
      final minAmtStr =
          MSXXCardRechargeController.formatCleanDecimal(minAmtDec);
      final maxAmtStr = maxAmtDec > Decimal.zero
          ? MSXXCardRechargeController.formatCleanDecimal(maxAmtDec)
          : '';

      final resolvedErrorText = controller.resolveAmountErrorText(context);
      final hasError =
          resolvedErrorText != null && resolvedErrorText.isNotEmpty;
      final canGoTransfer = controller.amountErrorType.value ==
              MSXXCardRechargeErrorType.insufficientBalance &&
          Global.channelConfigModel?.appConfig?.showTransfer == true;
      final isFocused = controller.isAmountFocused.value;
      final hasAmountText = controller.amount.value.isNotEmpty;
      final isLoadFailed = controller.loadError.value;
      final isInitialLoading = controller.isLoading.value &&
          !controller.hasLoadedData.value &&
          controller.rechargeData.value.isEmpty;
      final canConfirm =
          controller.canConfirm && !controller.isSubmitting.value;

      final chargeAmtStr = MSXXCardRechargeController.formatCleanDecimal(
          controller.chargeAmount);
      final feeStr =
          MSXXCardRechargeController.formatCleanDecimal(controller.fee);
      final feeRatePctStr = controller.formattedFeeRatePercent;
      final expectedStr = MSXXCardRechargeController.formatCleanDecimal(
          controller.expectedAmountReceived);
      final totalCostStr =
          MSXXCardRechargeController.formatCleanDecimal(controller.totalCost);

      // 输入框边框颜色：报错优先显示红色，其次聚焦态显示当前主题主色边框，默认无边框（透明）
      Color? inputBorderColor;
      if (hasError) {
        inputBorderColor = colors.textError;
      } else if (isFocused) {
        inputBorderColor = colors.borderInput;
      }

      // 充卡弹窗主体结构（支持浅色/深色双主题动态响应）：标题栏 + 账户与卡号信息 + 充值金额输入区 + 充值明细区 + 底部充卡按钮
      return Container(
        key: const Key('xcard_recharge_sheet_container'),
        decoration: BoxDecoration(
          color: colors.bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.opaque,
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 16,
                right: 16,
                bottom: bottomSafe > 0 ? bottomSafe + 16 : 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. 顶部标题栏：左侧“充卡”粗体标题，右侧关闭按钮 ×
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n().xcard_recharge_card,
                        style: context.font20().copyWith(
                              fontWeight: MSXFontWeightXT.bold,
                              color: colors.textFirst,
                            ),
                      ),
                      GestureDetector(
                        key: const Key('xcard_recharge_close_btn'),
                        onTap: () => Navigator.of(context).pop(),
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
                  const SizedBox(height: 24),

                  // 充卡配置加载失败提示横幅：避免把接口失败伪装成 $0 余额误导用户去划转，提供一键重试
                  if (isLoadFailed) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colors.textError.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              MSXGlobalTransferStrings.tr(
                                context,
                                'load_failed_retry',
                              ),
                              style: context.font12().copyWith(
                                    color: colors.textError,
                                    fontWeight: MSXFontWeightXT.regular,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            key: const Key('xcard_recharge_retry_btn'),
                            onTap: () => controller.fetchRechargeData(),
                            behavior: HitTestBehavior.opaque,
                            child: Text(
                              MSXGlobalTransferStrings.tr(context, 'retry'),
                              style: context.font12().copyWith(
                                    color: brandGreen,
                                    fontWeight: MSXFontWeightXT.medium,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 2. 资金账户余额与所属卡号平铺行（无灰底盒子，对齐设计图 01~05；未就绪或失败时展示 --）
                  _buildInfoRow(
                    context,
                    label: context.l10n().xcard_account_balance,
                    value: (isLoadFailed || isInitialLoading)
                        ? '--'
                        : '\$${controller.formattedBalance}',
                    labelColor: secondaryGray,
                    valueColor: colors.textFirst,
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow(
                    context,
                    label: context.l10n().xcard_belonging_card,
                    value: _formatCardNumber(controller.displayRawCardNumber),
                    labelColor: secondaryGray,
                    valueColor: colors.textFirst,
                  ),
                  const SizedBox(height: 24),

                  // 3. 充值金额标题与输入框区域（适配浅色 #F2F4F6 / 深色 #2B2E33 输入底色、文字、分割线与清除按钮）
                  Text(
                    context.l10n().xcard_recharge_amount,
                    style: context.font14().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                          color: colors.textFirst,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    key: const Key('xcard_recharge_input_container'),
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(8),
                      border: inputBorderColor != null
                          ? Border.all(color: inputBorderColor, width: 1)
                          : null,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('xcard_recharge_amount_field'),
                            controller: controller.textEditingController,
                            focusNode: controller.amountFocusNode,
                            cursorColor: cursorGreen,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (val) =>
                                controller.setAmount(val, context),
                            decoration: InputDecoration(
                              hintText:
                                  context.l10n().xcard_enter_recharge_amount,
                              hintStyle: context.font16().copyWith(
                                    color: secondaryGray,
                                    fontWeight: MSXFontWeightXT.regular,
                                  ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            style: context.font16().copyWith(
                                  fontWeight: MSXFontWeightXT.medium,
                                  color: colors.textFirst,
                                ),
                          ),
                        ),
                        // 正在输入且非空且无报错时展示圆形清除图标 ×（浅/深双主题对比度适配）
                        if (isFocused && hasAmountText && !hasError) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            key: const Key('xcard_recharge_clear_btn'),
                            onTap: () => controller.clearAmount(context),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF535963)
                                    : const Color(0xFF9EA4AF),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.close,
                                size: 12,
                                color: isDark
                                    ? const Color(0xFFF2F4F6)
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 12),
                        Text(
                          'USDT',
                          style: context.font14().copyWith(
                                fontWeight: MSXFontWeightXT.medium,
                                color: colors.textFirst,
                              ),
                        ),
                        Container(
                          key: const Key('xcard_recharge_input_divider'),
                          width: 1,
                          height: 14,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          color: isDark
                              ? const Color(0xFF3C4047)
                              : const Color(0xFFD7DADF),
                        ),
                        GestureDetector(
                          key: const Key('xcard_recharge_use_all_btn'),
                          onTap: () => controller.handleUseAll(context),
                          behavior: HitTestBehavior.opaque,
                          child: Text(
                            context.l10n().commonall_column_tab_all,
                            style: context.font14().copyWith(
                                  fontWeight: MSXFontWeightXT.medium,
                                  color: brandGreen,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 余额不足时引导用户从币币现货转入资金账户。
                  if (hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            canGoTransfer
                                ? context.l10n().stonks_xcard_balance_not_enough
                                : resolvedErrorText,
                            style: context.font12().copyWith(
                                  color: colors.textError,
                                  fontWeight: MSXFontWeightXT.regular,
                                ),
                          ),
                          if (canGoTransfer)
                            GestureDetector(
                              key: const Key('xcard_recharge_go_transfer_btn'),
                              onTap: () {
                                Navigator.of(context).pop();
                                pushToTransfer(
                                  from: MSXFundingTransferRule.spotAccount,
                                  to: MSXFundingTransferRule.fundAccount,
                                  currency: MSXFundingTransferRule.currency,
                                );
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Text(
                                context.l10n().stonks_go_transfer,
                                style: context.font12().copyWith(
                                      color: brandGreen,
                                      fontWeight: MSXFontWeightXT.medium,
                                    ),
                              ),
                            ),
                        ],
                      ),
                    ),

                  // 充值金额范围提示文案（对齐设计图：“充值金额范围 : $10 - 1000000”）
                  Padding(
                    padding: EdgeInsets.only(
                      top: hasError ? 12 : 8,
                      bottom: 24,
                    ),
                    child: Text(
                      '${context.l10n().xcard_recharge_amount_range} : \$$minAmtStr${maxAmtStr.isNotEmpty ? ' - $maxAmtStr' : ' ${context.l10n().xcard_minimum}'}',
                      style: context.font12().copyWith(
                            color: secondaryGray,
                            fontWeight: MSXFontWeightXT.regular,
                          ),
                    ),
                  ),

                  // 4. 充值明细区域（无顶部分割线，平铺展示 4 项明细）
                  Text(
                    context.l10n().xcard_recharge_details,
                    style: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.bold,
                          color: colors.textFirst,
                        ),
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow(
                    context,
                    label: context.l10n().xcard_recharge_amount,
                    value: '\$$chargeAmtStr',
                    labelColor: secondaryGray,
                    valueColor: colors.textFirst,
                  ),
                  const SizedBox(height: 14),
                  _buildDetailRow(
                    context,
                    label: context.l10n().commonall_modal_title_fee,
                    value:
                        '\$$feeStr（${context.l10n().account_asset_fee_rate} $feeRatePctStr%）',
                    labelColor: secondaryGray,
                    valueColor: colors.textFirst,
                  ),
                  const SizedBox(height: 14),
                  _buildDetailRow(
                    context,
                    label: context.l10n().xcard_estimated_arrival,
                    value: '\$$expectedStr',
                    labelColor: secondaryGray,
                    valueColor: colors.textFirst,
                  ),
                  const SizedBox(height: 14),
                  _buildDetailRow(
                    context,
                    label: context.l10n().stonks_total_fee,
                    value: '\$$totalCostStr',
                    labelColor: secondaryGray,
                    valueColor: colors.textFirst,
                  ),

                  const SizedBox(height: 28),

                  // 5. 底部“充卡 $X”主按钮：可用时反色高亮主按钮，不可用时适配浅/深双主题禁用胶囊底色与文字
                  GestureDetector(
                    key: const Key('xcard_recharge_submit_btn'),
                    onTap: () {
                      if (!canConfirm) return;
                      FocusScope.of(context).unfocus();
                      _onConfirm(context, controller,
                          onSuccess: widget.onSuccess);
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: canConfirm ? colors.textFirst : colors.bgInput,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: controller.isSubmitting.value
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.bgFirst,
                              ),
                            )
                          : Text(
                              '${context.l10n().xcard_recharge_card} \$$chargeAmtStr',
                              style: context.font16().copyWith(
                                    color: canConfirm
                                        ? colors.bgFirst
                                        : (isDark
                                            ? const Color(0xFF5C626E)
                                            : const Color(0xFF9EA4AF)),
                                    fontWeight: canConfirm
                                        ? MSXFontWeightXT.bold
                                        : MSXFontWeightXT.medium,
                                  ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  /// 构建顶部资金账户余额与所属卡号信息行
  Widget _buildInfoRow(
    BuildContext context, {
    required String label,
    required String value,
    required Color labelColor,
    required Color valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.font14().copyWith(
                color: labelColor,
                fontWeight: MSXFontWeightXT.regular,
              ),
        ),
        Text(
          value,
          style: context.font14().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color: valueColor,
              ),
        ),
      ],
    );
  }

  /// 构建充值明细单行键值项
  Widget _buildDetailRow(
    BuildContext context, {
    required String label,
    required String value,
    required Color labelColor,
    required Color valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.font14().copyWith(
                color: labelColor,
                fontWeight: MSXFontWeightXT.regular,
              ),
        ),
        Text(
          value,
          style: context.font14().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color: valueColor,
              ),
        ),
      ],
    );
  }

}

/// 格式化所属卡号：保留前 6 位与后 4 位，中间紧凑拼接 `******`（对齐设计稿 `409636******1210`）
String _formatCardNumber(String cardNumber) {
  final trimmed = cardNumber.trim();
  if (trimmed.isEmpty || trimmed == '0') return '-';
  if (trimmed.contains('*')) {
    final compact = trimmed.replaceAll(RegExp(r'\s+'), '');
    final firstStar = compact.indexOf('*');
    final lastStar = compact.lastIndexOf('*');
    final prefix = compact.substring(0, firstStar);
    final suffix = compact.substring(lastStar + 1);
    final showPrefix = prefix.length > 6 ? prefix.substring(0, 6) : prefix;
    final showSuffix =
        suffix.length > 4 ? suffix.substring(suffix.length - 4) : suffix;
    return '$showPrefix******$showSuffix';
  }
  final digits = trimmed.replaceAll(RegExp(r'\s+'), '');
  if (digits.length >= 10) {
    final firstSix = digits.substring(0, 6);
    final lastFour = digits.substring(digits.length - 4);
    return '$firstSix******$lastFour';
  }
  if (digits.length >= 8) {
    final firstFour = digits.substring(0, 4);
    final lastFour = digits.substring(digits.length - 4);
    return '$firstFour******$lastFour';
  }
  return digits;
}

/// 点击“充卡”按钮后唤起谷歌验证码弹窗（对齐设计稿 `充卡 · 07 谷歌验证码 · APP.png`）
void _onConfirm(
  BuildContext context,
  MSXXCardRechargeController controller, {
  VoidCallback? onSuccess,
}) {
  final verifyDialogKey = GlobalKey<MSXXCardVerifyDialogState>();
  final rechargeSuccessText = context.l10n().xcard_recharge_success;
  final rechargeFailedText = context.l10n().xcard_recharge_failed_retry;

  showXCardVerifyDialog(
    context,
    dialogKey: verifyDialogKey,
    title: context.l10n().google_code,
    subtitle:
        MSXGlobalTransferStrings.tr(context, 'google_verification_code_tip'),
    repository: controller.repository,
    onConfirm: (code) async {
      controller.isSubmitting.value = true;
      try {
        final result = await controller.submitRechargeAction(code);
        if (result.isSuccess) {
          XCMToast.message(rechargeSuccessText);
          verifyDialogKey.currentState?.closeDialog();
          if (context.mounted) {
            Navigator.of(context).pop();
          }
          onSuccess?.call();
        } else {
          verifyDialogKey.currentState?.showErrorMsg(
            result.errorMessage ?? rechargeFailedText,
          );
        }
      } finally {
        controller.isSubmitting.value = false;
      }
    },
  );
}
