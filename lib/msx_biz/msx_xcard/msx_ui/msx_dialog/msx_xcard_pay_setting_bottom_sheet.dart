import 'dart:async';
import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_horizontal_steps.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_pay_setting_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

/// 唤起 XCard 支付设置底部弹窗（支持修改 Xcard 支付密码 `changePayPIN` 与设置免密支付额度 `setLimit`）
///
/// 对齐 Web 端 `PaySettingModel.jsx` 与 APP 端三步弹窗视觉规范：
/// - `changePayPIN`（三步流程）：
///   1. 邮箱验证：自动发送 OTP 验证码并展示 60s 倒计时与 6 位数字输入框
///   2. 输入新密码：展示银行卡 PIN 码说明与 6 位数字输入框，校验 6 位非简单重复/连续密码
///   3. 确认新密码：再次输入 6 位新密码并校验两次一致，点击“完成”调用 `changeCardPin`
/// - `setLimit`（两步流程）：
///   1. 邮箱验证：自动发送 OTP 验证码并展示 60s 倒计时与 6 位数字输入框
///   2. 设置额度：展示免密支付额度说明、额度范围标签（`$min - $max`）及金额输入框，点击“完成”调用 `setNoPinLimit`
Future<void> showXCardPaySettingBottomSheet(
  BuildContext context, {
  required MSXXCardPaySettingController controller,
  required String payType,
}) {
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
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: MSXXCardPaySettingBottomSheet(
          controller: controller,
          payType: payType,
        ),
      );
    },
  );
}

class MSXXCardPaySettingBottomSheet extends StatefulWidget {
  final MSXXCardPaySettingController controller;
  final String payType;

  const MSXXCardPaySettingBottomSheet({
    super.key,
    required this.controller,
    required this.payType,
  });

  @override
  State<MSXXCardPaySettingBottomSheet> createState() =>
      _MSXXCardPaySettingBottomSheetState();
}

class _MSXXCardPaySettingBottomSheetState
    extends State<MSXXCardPaySettingBottomSheet> {
  int _step =
      0; // changePayPIN: 0(邮箱验证), 1(输入新密码), 2(确认新密码); setLimit: 0(邮箱验证), 1(设置额度)
  String _emailCode = '';
  String _newPin = '';
  String _confirmPin = '';
  String? _errorMsg;
  bool _isSubmitting = false;

  bool _isSendingOtp = false;
  bool _hasSentOnce = false;
  int _countdown = 0;
  Timer? _timer;

  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();
  final TextEditingController _newPinController = TextEditingController();
  final FocusNode _newPinFocusNode = FocusNode();
  final TextEditingController _confirmPinController = TextEditingController();
  final FocusNode _confirmPinFocusNode = FocusNode();
  final TextEditingController _limitAmountController = TextEditingController();

  bool get _isChangePin => widget.payType == 'changePayPIN';
  int get _maxStep => _isChangePin ? 2 : 1;

  @override
  void initState() {
    super.initState();
    // 弹窗打开时自动触发一次邮箱验证码发送（对齐 Web SendOTP useEffect）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleSendOtp();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _otpFocusNode.dispose();
    _newPinController.dispose();
    _newPinFocusNode.dispose();
    _confirmPinController.dispose();
    _confirmPinFocusNode.dispose();
    _limitAmountController.dispose();
    super.dispose();
  }

  /// 发送或重新发送邮箱 OTP 验证码并启动 60 秒倒计时
  Future<void> _handleSendOtp() async {
    if (_isSendingOtp || _countdown > 0) return;
    setState(() => _isSendingOtp = true);
    final err = await widget.controller.sendOtp(
      widget.payType,
      context: context,
    );
    if (!mounted) return;
    setState(() => _isSendingOtp = false);

    if (err == null) {
      XCMToast.success(
        MSXGlobalTransferStrings.tr(context, 'stonks_code_sent_success'),
      );
      setState(() {
        _hasSentOnce = true;
        _countdown = 60;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_countdown <= 1) {
          timer.cancel();
          setState(() => _countdown = 0);
        } else {
          setState(() => _countdown--);
        }
      });
    } else {
      XCMToast.error(err);
    }
  }

  void _close() {
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  /// 判断当前步骤主操作按钮（“下一步”/“完成”）是否可用（复用 Controller 纯校验规则）
  bool _canProceed() {
    if (_step == 0) {
      return RegExp(r'^\d{6}$').hasMatch(_emailCode);
    }
    if (_isChangePin) {
      if (_step == 1) {
        return RegExp(r'^\d{6}$').hasMatch(_newPin);
      }
      if (_step == 2) {
        return RegExp(r'^\d{6}$').hasMatch(_confirmPin);
      }
    } else {
      return widget.controller.isLimitAmountValid(_limitAmountController.text);
    }
    return false;
  }

  /// 点击左侧“取消”/“上一步”按钮
  void _onLeftTap() {
    if (_step > 0) {
      FocusScope.of(context).unfocus();
      setState(() {
        _errorMsg = null;
        _step--;
      });
    } else {
      _close();
    }
  }

  /// 点击右侧“下一步”/“完成”按钮
  Future<void> _onRightTap() async {
    if (!_canProceed() || _isSubmitting) return;

    if (_step < _maxStep) {
      if (_isChangePin && _step == 1) {
        final pinErr = widget.controller.validatePinText(context, _newPin);
        if (pinErr != null) {
          setState(() => _errorMsg = pinErr);
          XCMToast.error(pinErr);
          return;
        }
      }
      FocusScope.of(context).unfocus();
      setState(() {
        _errorMsg = null;
        _step++;
      });
      return;
    }

    // 最后一步：提交修改 PIN 码或提交设置免密额度
    if (_isChangePin) {
      if (_confirmPin != _newPin) {
        final notMatchMsg =
            MSXGlobalTransferStrings.tr(context, 'stonks_pin_not_match');
        setState(() => _errorMsg = notMatchMsg);
        XCMToast.error(notMatchMsg);
        return;
      }
      final pinErr = widget.controller.validatePinText(context, _confirmPin);
      if (pinErr != null) {
        setState(() => _errorMsg = pinErr);
        XCMToast.error(pinErr);
        return;
      }

      setState(() => _isSubmitting = true);
      final err = await widget.controller.submitChangePin(
        pin: _confirmPin,
        emailCode: _emailCode,
        context: context,
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (err == null) {
        XCMToast.success(
          MSXGlobalTransferStrings.tr(context, 'stonks_pin_change_success'),
        );
        _close();
      } else {
        setState(() => _errorMsg = err);
        XCMToast.error(err);
      }
    } else {
      final amountText = _limitAmountController.text.trim();
      if (!widget.controller.isLimitAmountValid(amountText)) {
        final rangeMsg =
            MSXGlobalTransferStrings.tr(context, 'stonks_amount_out_of_range');
        setState(() => _errorMsg = rangeMsg);
        XCMToast.error(rangeMsg);
        return;
      }

      setState(() => _isSubmitting = true);
      final err = await widget.controller.submitNoPinLimit(
        amount: amountText,
        emailCode: _emailCode,
        context: context,
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (err == null) {
        XCMToast.success(
          MSXGlobalTransferStrings.tr(
              context, 'stonks_pin_free_payment_limit_success'),
        );
        _close();
      } else {
        setState(() => _errorMsg = err);
        XCMToast.error(err);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final title = _isChangePin
        ? MSXGlobalTransferStrings.tr(context, 'stonks_change_pin_code')
        : MSXGlobalTransferStrings.tr(
            context, 'stonks_set_pin_free_payment_limit');

    // 支付设置底部弹窗主体结构：使用 SingleChildScrollView 防溢出，包含标题栏、步骤条（修改PIN时）、内容区和底部双胶囊按钮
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
              // 1. 顶部标题栏：左侧粗体标题，右侧关闭按钮 ×
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: context.fontTextStyle(
                        fontSize: 20,
                        fontWeight: MSXFontWeightXT.bold,
                        color: context.cvColors().textFirst,
                      ),
                    ),
                  ),
                  GestureDetector(
                    key: const Key('xcard_pay_setting_close_btn'),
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

              // 2. 修改 PIN 码时展示三步进度条（文案较长支持 2 行居中展示）
              if (_isChangePin) ...[
                MSXHorizontalSteps(
                  steps: [
                    context.l10n().email_auth,
                    MSXGlobalTransferStrings.tr(
                        context, 'stonks_input_new_pin'),
                    MSXGlobalTransferStrings.tr(
                        context, 'stonks_confirm_new_pin'),
                  ],
                  currentStep: _step,
                  maxLines: 2,
                ),
                const SizedBox(height: 24),
              ],

              // 3. 当前步骤表单内容
              _buildStepContent(context),

              if (_errorMsg != null && _errorMsg!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _errorMsg!,
                    style: context.fontTextStyle(
                      fontSize: 12,
                      fontWeight: MSXFontWeightXT.regular,
                      color: context.cvColors().red,
                    ),
                  ),
                ),

              const SizedBox(height: 32),

              // 4. 底部操作按钮行
              _buildBottomButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent(BuildContext context) {
    if (_step == 0) {
      return _buildEmailOtpStep(context);
    }
    if (_isChangePin) {
      return _buildPinInputStep(
        context,
        isConfirmStep: _step == 2,
      );
    }
    return _buildLimitInputStep(context);
  }

  /// 第一步（邮箱验证码）：展示提示文案、发送/重发倒计时行及 6 位数字验证码方格
  Widget _buildEmailOtpStep(BuildContext context) {
    const secondaryGray = Color(0xFF86909C);
    const brandGreen = Color(0xFF7AA61E);

    final sendLabel = _countdown > 0
        ? '${_countdown}S'
        : (!_hasSentOnce
            ? MSXGlobalTransferStrings.tr(context, 'stonks_send_code')
            : MSXGlobalTransferStrings.tr(context, 'stonks_resend_code'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                MSXGlobalTransferStrings.tr(
                    context, 'stonks_email_verification_code_input'),
                style: context.fontTextStyle(
                  fontSize: 14,
                  fontWeight: MSXFontWeightXT.regular,
                  color: secondaryGray,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              key: const Key('xcard_pay_setting_send_otp_btn'),
              onTap: _countdown == 0 && !_isSendingOtp ? _handleSendOtp : null,
              behavior: HitTestBehavior.opaque,
              child: Text(
                sendLabel,
                style: context.fontTextStyle(
                  fontSize: 13,
                  fontWeight: MSXFontWeightXT.medium,
                  color: _countdown > 0 ? secondaryGray : brandGreen,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildSixDigitPinput(
          context,
          pinputKey: const Key('xcard_pay_setting_otp_pinput'),
          controller: _otpController,
          focusNode: _otpFocusNode,
          obscureText: false,
          onChanged: (val) {
            setState(() {
              _emailCode = val;
              if (_errorMsg != null) _errorMsg = null;
            });
          },
        ),
      ],
    );
  }

  /// 修改 PIN 码第 2/3 步：展示密码规则说明、输入标签及 6 位 PIN 码方格
  Widget _buildPinInputStep(
    BuildContext context, {
    required bool isConfirmStep,
  }) {
    const secondaryGray = Color(0xFF86909C);
    final label = isConfirmStep
        ? MSXGlobalTransferStrings.tr(context, 'stonks_confirm_new_pin')
        : MSXGlobalTransferStrings.tr(context, 'stonks_input_new_pin');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          MSXGlobalTransferStrings.tr(context, 'stonks_change_bankcard_pin'),
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.medium,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${MSXGlobalTransferStrings.tr(context, 'stonks_pin_rule_length')}，${MSXGlobalTransferStrings.tr(context, 'stonks_pin_rule_complexity')}',
          style: context.fontTextStyle(
            fontSize: 13,
            fontWeight: MSXFontWeightXT.regular,
            color: secondaryGray,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          label,
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.medium,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 12),
        _buildSixDigitPinput(
          context,
          pinputKey: Key(isConfirmStep
              ? 'xcard_pay_setting_confirm_pin_pinput'
              : 'xcard_pay_setting_new_pin_pinput'),
          controller: isConfirmStep ? _confirmPinController : _newPinController,
          focusNode: isConfirmStep ? _confirmPinFocusNode : _newPinFocusNode,
          obscureText: true,
          onChanged: (val) {
            setState(() {
              if (isConfirmStep) {
                _confirmPin = val;
              } else {
                _newPin = val;
              }
              if (_errorMsg != null) _errorMsg = null;
            });
          },
        ),
        const SizedBox(height: 16),
        Text(
          MSXGlobalTransferStrings.tr(context, 'stonks_pin_atm_4_digit_tip'),
          style: context.fontTextStyle(
            fontSize: 13,
            fontWeight: MSXFontWeightXT.regular,
            color: secondaryGray,
          ),
        ),
      ],
    );
  }

  /// 设置免密支付额度第 2 步：展示说明文案、限额范围标签及额度输入框
  Widget _buildLimitInputStep(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final fillColor =
        isDark ? const Color(0xFF1E2026) : const Color(0xFFF2F4F6);
    const secondaryGray = Color(0xFF86909C);
    final minVal = widget.controller.formattedMinLimit;
    final maxVal = widget.controller.formattedMaxLimit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          MSXGlobalTransferStrings.tr(
              context, 'stonks_pin_free_payment_limit_tip'),
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.regular,
            color: secondaryGray,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '${MSXGlobalTransferStrings.tr(context, 'stonks_pin_free_payment_limit_label')}\$$minVal - \$$maxVal',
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
            key: const Key('xcard_pay_setting_limit_field'),
            controller: _limitAmountController,
            keyboardType: TextInputType.number,
            cursorColor: const Color(0xFF95CD21),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (val) {
              setState(() {
                if (val.isNotEmpty &&
                    !widget.controller.isLimitAmountValid(val)) {
                  _errorMsg = MSXGlobalTransferStrings.tr(
                      context, 'stonks_amount_out_of_range');
                } else {
                  _errorMsg = null;
                }
              });
            },
            style: context.fontTextStyle(
              fontSize: 16,
              fontWeight: MSXFontWeightXT.medium,
              color: context.cvColors().textFirst,
            ),
            decoration: InputDecoration(
              hintText: MSXGlobalTransferStrings.tr(
                  context, 'stonks_enter_limit_amount'),
              hintStyle: context.fontTextStyle(
                fontSize: 16,
                fontWeight: MSXFontWeightXT.regular,
                color: secondaryGray,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }

  /// 构建统一的 6 位数字验证码/密码方格输入组件
  Widget _buildSixDigitPinput(
    BuildContext context, {
    required Key pinputKey,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool obscureText,
    required ValueChanged<String> onChanged,
  }) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final boxFillColor =
        isDark ? const Color(0xFF1E2026) : const Color(0xFFF2F4F6);
    final errorColor = context.cvColors().red;

    return LayoutBuilder(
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
              color:
                  _errorMsg != null ? errorColor : context.cvColors().textFirst,
              width: 1,
            ),
          ),
        );

        return Directionality(
          textDirection: TextDirection.ltr,
          child: Pinput(
            key: pinputKey,
            length: 6,
            controller: controller,
            focusNode: focusNode,
            autofocus: true,
            obscureText: obscureText,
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
            onCompleted: onChanged,
            onChanged: onChanged,
          ),
        );
      },
    );
  }

  /// 底部操作按钮行：左侧“取消”/“上一步”，右侧“下一步”/“完成”
  Widget _buildBottomButtons(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final secondaryBg =
        isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6);
    final disabledText =
        isDark ? const Color(0xFF5C626E) : const Color(0xFF9EA4AF);
    final canProceed = _canProceed() && !_isSubmitting;

    final leftLabel =
        _step == 0 ? context.l10n().cancel : context.l10n().xcard_btn_prev;
    final rightLabel = _step < _maxStep
        ? context.l10n().xcard_btn_next
        : context.l10n().finish;

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            key: const Key('xcard_pay_setting_left_btn'),
            onTap: _onLeftTap,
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
            key: const Key('xcard_pay_setting_right_btn'),
            onTap: canProceed ? _onRightTap : null,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: canProceed ? context.cvColors().textFirst : secondaryBg,
                borderRadius: BorderRadius.circular(24),
              ),
              child: _isSubmitting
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
