import 'package:msx/msx_biz/msx_identity_verification/msx_service/msx_kyc_benefits_guard.dart';
import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_horizontal_steps.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';

/// 唤起 XCard 实体卡激活三步底部弹窗
///
/// 对齐 Web `ActivationPop.jsx` 与设计稿：
/// 1. 顶部栏：左侧粗体标题“立即激活”，右侧关闭按钮 `×`
/// 2. 步骤指示器：三步依次为“输入卡号”、“设置 PIN”、“邮箱验证”
/// 3. 第一步（输入卡号）：居中实体卡背面示意图 + 左对齐说明“请确认实体卡背面信息，并输入卡号以激活卡片。” + “卡号”标签与自动回填且禁用编辑的卡号输入框 + 底部“取消”/“下一步”双胶囊按钮（无需手动输入卡号，直接允许进入下一步）
/// 4. 第二步（设置 PIN）：左对齐标题说明“这是您的银行卡 PIN 码，请记住。” + 6 位数字明文 PIN 码方格（聚焦态白底黑框+绿色竖线光标 `#95CD21`，未聚焦态浅灰底色无边框）+ 底部提示“如果 ATM 仅支持四位数，请输入前四位。” + 底部“上一步”/“下一步”双胶囊按钮
/// 5. 第三步（邮箱验证）：左对齐提示“请通过邮件中的激活链接进行确认” + “请输入8位激活码”标签与“请输入激活码”输入框 + 底部“上一步”/“完成”双胶囊按钮
Future<void> showXCardActivationBottomSheet(
  BuildContext context, {
  required String cardNumber,
  required String cardNo,
  required VoidCallback onSuccess,
  MSXXCardRepository? repository,
  Future<bool> Function(BuildContext)? kycBenefitCheck,
}) async {
  final allowed = await (kycBenefitCheck?.call(context) ??
      ensureKycBenefit(context, MSXKycBenefit.xcardActivation));
  if (!context.mounted || !allowed) return;
  return showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: false,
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
        child: MSXXCardActivationBottomSheet(
          cardNumber: cardNumber,
          cardNo: cardNo,
          onSuccess: onSuccess,
          repository: repository,
        ),
      );
    },
  );
}

class MSXXCardActivationBottomSheet extends StatefulWidget {
  final String cardNumber;
  final String cardNo;
  final VoidCallback onSuccess;
  final MSXXCardRepository? repository;

  const MSXXCardActivationBottomSheet({
    super.key,
    required this.cardNumber,
    required this.cardNo,
    required this.onSuccess,
    this.repository,
  });

  @override
  State<MSXXCardActivationBottomSheet> createState() =>
      _MSXXCardActivationBottomSheetState();
}

class _MSXXCardActivationBottomSheetState
    extends State<MSXXCardActivationBottomSheet> {
  int _currentStep = 0; // 0: 输入卡号, 1: 设置 PIN, 2: 邮箱验证
  String _pinCode = '';
  String? _pinError;
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final FocusNode _pinFocusNode = FocusNode();
  final TextEditingController _activationCodeController =
      TextEditingController();
  bool _isLoading = false;

  late final MSXXCardRepository _repository =
      widget.repository ?? MSXXCardRepository();

  @override
  void initState() {
    super.initState();
    _cardNumberController.text = _resolveDisplayCardNumber();
  }

  @override
  void didUpdateWidget(covariant MSXXCardActivationBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cardNumber != widget.cardNumber ||
        oldWidget.cardNo != widget.cardNo) {
      _cardNumberController.text = _resolveDisplayCardNumber();
    }
  }

  /// 解析第一步只读展示的卡号（对齐 Web `ActivationPop.jsx` 中 `value={cardInfo.cardNumber || ''}`）：
  /// - 优先使用 `cardNumber`（含掩码 `*` 时原样展示，完整纯数字卡号按 4 位空格分组）；
  /// - 若 `cardNumber` 为空且 `cardNo` 为可展示的掩码/数字卡号格式，则回退展示 `cardNo`。
  String _resolveDisplayCardNumber() {
    final rawCardNumber = widget.cardNumber.trim();
    final rawCardNo = widget.cardNo.trim();
    final String candidate;
    if (rawCardNumber.isNotEmpty) {
      candidate = rawCardNumber;
    } else if (rawCardNo.isNotEmpty &&
        RegExp(r'^[\d*\s]+$').hasMatch(rawCardNo)) {
      candidate = rawCardNo;
    } else {
      candidate = '';
    }
    if (candidate.isEmpty) return '';
    if (candidate.contains('*')) {
      return candidate;
    }
    final digits = candidate.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 12) {
      return _formatCardInput(digits);
    }
    return candidate;
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _pinController.dispose();
    _pinFocusNode.dispose();
    _activationCodeController.dispose();
    super.dispose();
  }

  /// 将纯数字卡号按每 4 位插入一个空格格式化（最多 16 位数字）
  String _formatCardInput(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 16 ? digits.substring(0, 16) : digits;
    final buffer = StringBuffer();
    for (int i = 0; i < clipped.length; i++) {
      if (i > 0 && i % 4 == 0) {
        buffer.write(' ');
      }
      buffer.write(clipped[i]);
    }
    return buffer.toString();
  }

  void _close() {
    if (!mounted) return;
    Navigator.pop(context);
  }

  /// 点击“下一步”按钮：在第二步校验 PIN 码规则，通过后进入下一步
  void _nextStep() {
    if (!_canProceed()) return;
    if (_currentStep == 1) {
      if (_pinCode.length < 6) return;
      final error = _validatePin(_pinCode);
      if (error != null) {
        setState(() => _pinError = error);
        XCMToast.error(_getErrorMsg(error));
        return;
      } else {
        setState(() => _pinError = null);
      }
    }
    if (_currentStep < 2) {
      FocusScope.of(context).unfocus();
      setState(() => _currentStep++);
    }
  }

  /// 点击“上一步”按钮返回上一流程节点
  void _prevStep() {
    if (_currentStep > 0) {
      FocusScope.of(context).unfocus();
      setState(() => _currentStep--);
    }
  }

  String _getErrorMsg(String errorType) {
    switch (errorType) {
      case 'consecutive_repeat':
        return context.l10n().xcard_pin_error_consecutive_repeat;
      case 'sequential':
        return context.l10n().xcard_pin_error_sequential;
      case 'repeated_segment':
        return context.l10n().xcard_pin_error_repeated_segment;
      case 'length':
        return context.l10n().xcard_pin_error_length;
      default:
        return errorType;
    }
  }

  /// 点击第三步“完成”按钮提交激活请求：
  /// 通过 submitCardActivation 兼容 MSXRequest 解包 {"code": 0, "data": null} 返回 null 的成功态，
  /// 成功后触发外部刷新卡片列表并关闭弹窗；业务失败时展示脱敏错误文案并保留弹窗供用户重试。
  Future<void> _complete() async {
    final activationCode = _activationCodeController.text.trim();
    if (activationCode.length != 8 || _isLoading) return;

    final successMsg = context.l10n().xcard_activation_success;
    final failedMsg = context.l10n().xcard_activation_failed;

    setState(() => _isLoading = true);
    try {
      final result = await _repository.submitCardActivation(
        cardNo: widget.cardNo,
        pin: _pinCode,
        activeCode: activationCode,
      );
      if (!mounted) return;
      if (result.isSuccess) {
        XCMToast.success(successMsg);
        widget.onSuccess();
        _close();
      } else {
        final errMsg = result.errorMessage?.trim();
        XCMToast.error(
          (errMsg != null && errMsg.isNotEmpty) ? errMsg : failedMsg,
        );
      }
    } catch (e) {
      debugPrint(
        '[MSXXCardActivationBottomSheet] _complete failed: ${e.runtimeType}',
      );
      if (mounted) {
        XCMToast.error(failedMsg);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 校验 6 位 PIN 码安全性（禁止全相同、连续递增/递减、重复片段）
  String? _validatePin(String pin) {
    if (pin.length != 6) return 'length';
    if (RegExp(r'^(\d)\1{5}$').hasMatch(pin)) return 'consecutive_repeat';
    if ('0123456789'.contains(pin) || '9876543210'.contains(pin)) {
      return 'sequential';
    }
    if (RegExp(r'^(\d)\1(\d)\2(\d)\3$').hasMatch(pin)) {
      return 'repeated_segment';
    }
    return null;
  }

  /// 判断当前步骤主操作按钮（“下一步”/“完成”）是否可点击
  bool _canProceed() {
    if (_currentStep == 0) {
      // 对齐 Web `ActivationPop.jsx`：第一步直接填充加密/掩码后的卡号且无需手动输入校验，直接放行进入下一步
      return true;
    }
    if (_currentStep == 1) {
      return _pinCode.length == 6;
    }
    if (_currentStep == 2) {
      return _activationCodeController.text.trim().length == 8;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    // 激活卡片底部弹窗整体布局：使用 SingleChildScrollView 包裹，防止小屏或键盘弹出时超出弹窗高度约束导致溢出
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 16,
            right: 16,
            bottom: bottomSafe > 0 ? bottomSafe + 16 : 32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. 顶部标题栏：左侧 20号粗体“立即激活”，右侧关闭按钮 ×
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().xcard_activate_now,
                    style: context.fontTextStyle(
                      fontSize: 20,
                      fontWeight: MSXFontWeightXT.bold,
                      color: context.cvColors().textFirst,
                    ),
                  ),
                  GestureDetector(
                    key: const Key('xcard_activation_close_btn'),
                    onTap: _close,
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
              const SizedBox(height: 24),

              // 2. 三步水平进度条：输入卡号 -> 设置 PIN -> 邮箱验证
              MSXHorizontalSteps(
                steps: [
                  context.l10n().xcard_enter_card_number_title,
                  MSXGlobalTransferStrings.tr(
                      context, 'xcard_step_set_pin_spaced'),
                  context.l10n().email_auth,
                ],
                currentStep: _currentStep,
              ),
              const SizedBox(height: 24),

              // 3. 当前步骤主体内容
              _buildContent(),

              const SizedBox(height: 32),

              // 4. 底部操作按钮行
              _buildButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_currentStep == 0) return _buildStep1();
    if (_currentStep == 1) return _buildStep2();
    if (_currentStep == 2) return _buildStep3();
    return const SizedBox();
  }

  /// 第一步（输入卡号）：展示实体卡背面示意图、说明文案、“卡号”标签及已自动回填且禁用编辑的卡号输入框
  Widget _buildStep1() {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final fillColor =
        isDark ? const Color(0xFF1E2026) : const Color(0xFFF2F4F6);
    const secondaryGray = Color(0xFF86909C);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Image.asset(
            ImagesXcardAsset.assetPngBindPhysicalCard,
            height: 174,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          context.l10n().xcard_activation_step1_hint,
          textAlign: TextAlign.left,
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.regular,
            color: secondaryGray,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          context.l10n().xcard_card_number,
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.medium,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            key: const Key('xcard_activation_card_number_field'),
            controller: _cardNumberController,
            enabled: false,
            readOnly: true,
            style: context.fontTextStyle(
              fontSize: 16,
              fontWeight: MSXFontWeightXT.medium,
              color: context.cvColors().textFirst,
            ),
            decoration: InputDecoration(
              hintText: context.l10n().xcard_enter_card_number_placeholder,
              hintStyle: context.fontTextStyle(
                fontSize: 16,
                fontWeight: MSXFontWeightXT.regular,
                color: secondaryGray,
              ),
              border: InputBorder.none,
              disabledBorder: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }

  /// 第二步（设置 PIN）：展示顶部说明文案、6 位明文数字输入框及 ATM 四位数提示
  Widget _buildStep2() {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final boxFillColor =
        isDark ? const Color(0xFF1E2026) : const Color(0xFFF2F4F6);
    final errorColor = context.cvColors().red;
    const secondaryGray = Color(0xFF86909C);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          MSXGlobalTransferStrings.tr(context, 'xcard_pin_bank_hint'),
          style: context
              .fontTextStyle(
                fontSize: 14,
                fontWeight: MSXFontWeightXT.regular,
                color: context.cvColors().textFirst,
              )
              .copyWith(height: 22 / 14),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth =
                constraints.maxWidth.isFinite ? constraints.maxWidth : 343.0;
            final itemWidth = ((availableWidth - 5 * 10) / 6).clamp(40.0, 52.0);
            final separatorWidth = availableWidth > itemWidth * 6
                ? (availableWidth - itemWidth * 6) / 5
                : 8.0;

            final defaultPinTheme = PinTheme(
              width: itemWidth,
              height: 56,
              textStyle: context.fontTextStyle(
                fontSize: 20,
                fontWeight: MSXFontWeightXT.bold,
                color: context.cvColors().textFirst,
              ),
              decoration: BoxDecoration(
                color: boxFillColor,
                borderRadius: BorderRadius.circular(8),
                border: _pinError != null
                    ? Border.all(color: errorColor, width: 1)
                    : null,
              ),
            );

            final focusedPinTheme = defaultPinTheme.copyWith(
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _pinError != null
                      ? errorColor
                      : context.cvColors().textFirst,
                  width: 1,
                ),
              ),
            );

            return Directionality(
              textDirection: TextDirection.ltr,
              child: Pinput(
                key: const Key('xcard_activation_pin_pinput'),
                length: 6,
                controller: _pinController,
                focusNode: _pinFocusNode,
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
                    _pinCode = val;
                  });
                },
                onChanged: (val) {
                  setState(() {
                    _pinCode = val;
                    if (_pinError != null) _pinError = null;
                  });
                },
              ),
            );
          },
        ),
        if (_pinError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _getErrorMsg(_pinError!),
              style: context.fontTextStyle(
                fontSize: 12,
                fontWeight: MSXFontWeightXT.regular,
                color: errorColor,
              ),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          MSXGlobalTransferStrings.tr(context, 'xcard_pin_atm_hint'),
          style: context
              .fontTextStyle(
                fontSize: 14,
                fontWeight: MSXFontWeightXT.regular,
                color: secondaryGray,
              )
              .copyWith(height: 22 / 14),
        ),
      ],
    );
  }

  /// 第三步（邮箱验证）：展示邮件激活链接提示、“请输入8位激活码”标签及激活码输入框
  Widget _buildStep3() {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final fillColor =
        isDark ? const Color(0xFF1E2026) : const Color(0xFFF2F4F6);
    const secondaryGray = Color(0xFF86909C);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          MSXGlobalTransferStrings.tr(
              context, 'xcard_activation_email_link_hint'),
          textAlign: TextAlign.left,
          style: context
              .fontTextStyle(
                fontSize: 14,
                fontWeight: MSXFontWeightXT.regular,
                color: secondaryGray,
              )
              .copyWith(height: 22 / 14),
        ),
        const SizedBox(height: 20),
        Text(
          context.l10n().xcard_enter_activation_code,
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.medium,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            key: const Key('xcard_activation_code_field'),
            controller: _activationCodeController,
            cursorColor: const Color(0xFF95CD21),
            onChanged: (val) {
              if (val.length > 8) {
                _activationCodeController.text = val.substring(0, 8);
                _activationCodeController.selection =
                    TextSelection.fromPosition(
                  const TextPosition(offset: 8),
                );
              } else if (val != val.toUpperCase()) {
                final pos = _activationCodeController.selection.start;
                _activationCodeController.text = val.toUpperCase();
                _activationCodeController.selection =
                    TextSelection.fromPosition(
                  TextPosition(offset: pos),
                );
              }
              setState(() {});
            },
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
            ],
            style: context.fontTextStyle(
              fontSize: 16,
              fontWeight: MSXFontWeightXT.medium,
              color: context.cvColors().textFirst,
            ),
            textAlign: TextAlign.left,
            decoration: InputDecoration(
              hintText: context.l10n().xcard_activation_code_placeholder,
              hintStyle: context.fontTextStyle(
                fontSize: 16,
                fontWeight: MSXFontWeightXT.regular,
                color: secondaryGray,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              counterText: '',
            ),
          ),
        ),
      ],
    );
  }

  /// 底部操作栏：左侧“取消”/“上一步”次要胶囊按钮，右侧“下一步”/“完成”主胶囊按钮
  Widget _buildButtons() {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final secondaryBg =
        isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6);
    final disabledText =
        isDark ? const Color(0xFF5C626E) : const Color(0xFF9EA4AF);
    final canProceed = _canProceed() && !_isLoading;

    final leftLabel = _currentStep == 0
        ? context.l10n().cancel
        : context.l10n().xcard_btn_prev;
    final rightLabel = _currentStep < 2
        ? context.l10n().xcard_btn_next
        : context.l10n().finish;

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            key: const Key('xcard_activation_left_btn'),
            onTap: _currentStep == 0 ? _close : _prevStep,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: secondaryBg,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                leftLabel,
                style: context.fontTextStyle(
                  fontSize: 16,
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
            key: const Key('xcard_activation_right_btn'),
            onTap:
                canProceed ? (_currentStep < 2 ? _nextStep : _complete) : null,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: canProceed ? context.cvColors().textFirst : secondaryBg,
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
                      rightLabel,
                      style: context.fontTextStyle(
                        fontSize: 16,
                        fontWeight: canProceed
                            ? MSXFontWeightXT.bold
                            : MSXFontWeightXT.medium,
                        color: canProceed
                            ? context.cvColors().bgFirst
                            : disabledText,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
