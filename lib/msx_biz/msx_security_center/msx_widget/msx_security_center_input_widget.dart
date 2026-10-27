import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_router/msx_country_code_router.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';

import '../../../msx_common/msx_textfield_widget.dart';

class MSXSecurityCenterInputController extends ChangeNotifier {
  MSXSecurityCenterInputType inputType = MSXSecurityCenterInputType.normal;
  bool? isClear;
  String? input;
  MSXCountry? mCountry;
  String? mErrorText;

  /// 更新输入类型
  void updateInputType(MSXSecurityCenterInputType type) {
    inputType = type;
    notifyListeners();
  }

  /// 清空输入
  void clear() {
    isClear = true;
    notifyListeners();
    isClear = null;
  }

  ///设置输入的值
  void setInputValue(String? inputStr) {
    input = inputStr;
    notifyListeners();
    input = null;
  }

  ///指定国家信息
  void setCountry(MSXCountry? country) {
    mCountry = country;
    notifyListeners();
  }

  ///设置指定的错误信息
  void setErrorText(String? errorText) {
    mErrorText = errorText;
    notifyListeners();
    mErrorText = null;
  }
}

class MSXSecurityCenterInputWidget extends StatefulWidget {
  const MSXSecurityCenterInputWidget({
    super.key,
    this.controller,
    this.inputType = MSXSecurityCenterInputType.normal,
    this.enabled = true,
    this.backgroundColor,
    this.title,
    this.text,
    this.hintText,
    this.keyboardType,
    this.onChanged,
    this.onCountryChanged,
    this.onSendCode,
    this.onEnable,
    this.isNeedCheckPassword = false,
    this.showErrowText = true,
    this.onFocus,
    this.countryCodeBehavior = MSXUserBehavior.mobile,
    this.errorTextShowing,
    this.country,
    this.focusNode,
    this.countdownSuffix,
    this.countdownTextColor,
    this.titleWidget,
    this.inputFormatters,
  });

  /// 自定义输入限制列表（若传入则优先使用，不传入则按 inputType 默认限制）
  final List<TextInputFormatter>? inputFormatters;

  final MSXSecurityCenterInputController? controller;

  ///上个页面带过来的country信息
  final MSXCountry? country;

  /// 输入类型
  final MSXSecurityCenterInputType inputType;

  /// 是否可输入
  final bool enabled;

  /// 业务域可复用输入组件并指定设计色；默认维持原页面样式。
  final Color? backgroundColor;

  /// 标题
  final String? title;

  /// 内容
  final String? text;

  /// 占位文本
  final String? hintText;

  /// 是否显示错误文案
  final bool showErrowText;

  /// 键盘类型
  final TextInputType? keyboardType;

  /// 输入变动
  final ValueChanged<String>? onChanged;

  /// 国家变动
  final ValueChanged<MSXCountry>? onCountryChanged;

  /// 发送验证码
  final AsyncValueGetter<MSXSendCodeDTO?>? onSendCode;

  /// 是否可用
  final ValueChanged<bool>? onEnable;

  /// 类型为密码时，是否需要检测密码是否合规
  final bool isNeedCheckPassword;

  ///输入框获取焦点的变化
  final ValueChanged<bool>? onFocus;

  ///选择国家的用户行为
  final MSXUserBehavior countryCodeBehavior;

  ///error text是否正在显示中
  final ValueChanged<bool>? errorTextShowing;

  ///想控制焦点，可从外面传进来
  final FocusNode? focusNode;

  /// 验证码倒计时期间可选的补充文案和颜色。
  final String? countdownSuffix;
  final Color? countdownTextColor;

  /// 标题富文本（如带下划线的邮箱地址）；传入时优先于 [title] 渲染
  final Widget? titleWidget;

  @override
  State<MSXSecurityCenterInputWidget> createState() =>
      MSX_SecurityCenterInputWidgetState();
}

class MSX_SecurityCenterInputWidgetState
    extends State<MSXSecurityCenterInputWidget> {
  final TextEditingController _controller = TextEditingController();
  late FocusNode _focusNode;

  late MSXSecurityCenterInputType _inputType;

  TextInputType? _keyboardType;

  final GlobalKey<MSX_SendCodeWidgetState> _sendCodeKey = GlobalKey();

  MSXCountry? _userCountry;

  String? _errorText;

  ///主动报错的信息
  String? _activeErrorText;

  Color? _borderColor;
  late final VoidCallback _controllerListener;
  late final VoidCallback _focusListener;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _userCountry = widget.country;
    _inputType = widget.inputType;
    _updateConfig();
    widget.controller?.inputType = _inputType;
    _controllerListener = () {
      if (!mounted) return;
      final type = widget.controller?.inputType;
      if (type != null) {
        _inputType = type;
        _updateConfig();
        WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
          if (mounted) setState(() {});
        });
      }
      if (widget.controller?.isClear == true) {
        _controller.clear();
        _onChange('');
      }
      widget.controller?.input?.let((self) {
        _controller.text = self;
        _onChange(self);
      });
      widget.controller?.mCountry?.let((self) {
        _onCountryChanged(self);
      });
      _activeErrorText = widget.controller?.mErrorText;
      _activeUpdateBorder();
    };
    widget.controller?.addListener(_controllerListener);
    _focusListener = () {
      if (!mounted) return;
      _updateBorder();
      widget.onFocus?.call(_focusNode.hasFocus);
    };
    _focusNode.addListener(_focusListener);
    if (_userCountry == null &&
        _inputType == MSXSecurityCenterInputType.mobile) {
      MSXCountryCacheManager()
          .getCountryInfo(behavior: widget.countryCodeBehavior)
          .then((value) {
        if (mounted && widget.controller?.mCountry == null) {
          _onCountryChanged(value?.ipCountry ?? value?.defaultCountry);
        }
      });
    }
  }

  // 页面切换输入步骤时解绑监听；由父页面传入的焦点仍由父页面释放。
  @override
  void dispose() {
    widget.controller?.removeListener(_controllerListener);
    _focusNode.removeListener(_focusListener);
    if (widget.focusNode == null) _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(8);
    final borderColor = _borderColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Visibility(
          visible: widget.title != null || widget.titleWidget != null,
          child: Padding(
            padding: const EdgeInsets.only(bottom: MSXUIConstants.px_10),
            child: widget.titleWidget ??
                Text(
                  widget.title ?? '',
                  style: context.cvColors().textFirst.s13W400,
                ),
          ),
        ),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: widget.backgroundColor ?? context.cvColors().bgSecond,
            borderRadius: borderRadius,
            border: borderColor != null
                ? Border.all(color: borderColor, width: 1)
                : Border.all(color: Colors.transparent, width: 1),
          ),
          child: Row(
            children: [
              Visibility(
                visible: _inputType == MSXSecurityCenterInputType.mobile,
                child: InkWell(
                  onTap: () {
                    pushToCountryCodePage(context,
                            behavior: widget.countryCodeBehavior)
                        .then((value) {
                      _onCountryChanged(value);
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: borderRadius,
                    ),
                    child: Row(
                      children: [
                        // 国家国旗区域：优先加载内置本地国旗，并提供降级占位支持
                        MSXCountryFlagWidget.fromCountry(
                          _userCountry,
                          width: 24,
                          height: 24,
                          fit: BoxFit.fill,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _userCountry?.code != null
                              ? '+${_userCountry?.code ?? '--'}'
                              : '--',
                          style: context.font15(),
                        ),
                        const SizedBox(width: 6),
                        context.walletDropDownImage()
                      ],
                    ),
                  ),
                ),
              ),
              Visibility(
                visible: _inputType == MSXSecurityCenterInputType.mobile,
                child: Container(
                  width: 1,
                  height: 16,
                  color: context.cvColors().divideFirstLine,
                ),
              ),
              Expanded(
                child: MSXTextFieldWidget(
                  backgroundColor: Colors.transparent,
                  height: 48,
                  padding: _inputType == MSXSecurityCenterInputType.password
                      ? const EdgeInsets.only(left: 12)
                      : const EdgeInsets.symmetric(horizontal: 12),
                  borderRadius: borderRadius,
                  enabled: widget.enabled,
                  controller: _controller,
                  focusNode: _focusNode,
                  showKeyboardActions: true,
                  keyboardType: _keyboardType,
                  text: widget.text,
                  inputFormatters: _inputFormatters(),
                  onChanged: _onChange,
                  hintText: widget.hintText,
                  enableObscure:
                      _inputType == MSXSecurityCenterInputType.password,
                  suffixIcon: _suffixIcon(),
                ),
              ),
            ],
          ),
        ),
        Visibility(
          visible: _errorText != null || _activeErrorText != null,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _errorText ?? _activeErrorText ?? '',
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textError),
            ),
          ),
        ),
        // Visibility(
        //   visible: _inputType == MSXSecurityCenterInputType.mobileCode,
        //   child: Padding(
        //     padding: const EdgeInsets.only(top: 12, right: 12),
        //     child: Row(
        //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
        //       children: [
        //         const SizedBox(),
        //         InkWell(
        //           onTap: _onVoiceCode,
        //           child: Text(
        //             context.l10n().tfa_voice_verification,
        //             style: context
        //                 .font15()
        //                 .copyWith(color: context.cvColors().main),
        //           ),
        //         ),
        //       ],
        //     ),
        //   ),
        // ),
      ],
    );
  }

  /// 输入变更
  void _onChange(String text) {
    _updateBorder();
    widget.onChanged?.call(text);
    switch (_inputType) {
      case MSXSecurityCenterInputType.normal:
        widget.onEnable?.call(text.isNotEmpty);
        break;
      case MSXSecurityCenterInputType.emailCode:
      case MSXSecurityCenterInputType.mobileCode:
      case MSXSecurityCenterInputType.googleCode:
        widget.onEnable?.call(text.length == 6);
        break;
      case MSXSecurityCenterInputType.mobile:
        widget.onEnable?.call(MSXJCRegexp.phone.regexp.hasMatch(text));
        break;
      case MSXSecurityCenterInputType.password:
        if (widget.isNeedCheckPassword) {
          widget.onEnable
              ?.call(MSXJCRegexp.loginPassword.regexp.hasMatch(text));
        } else {
          widget.onEnable?.call(text.isNotEmpty);
        }
        break;
      case MSXSecurityCenterInputType.email:
        widget.onEnable?.call(MSXJCRegexp.email.regexp.hasMatch(text));
        break;
      case MSXSecurityCenterInputType.uid:
        widget.onEnable?.call(text.isNotEmpty);
        break;
    }
  }

  /// 发送语音验证码
  void _onVoiceCode() {
    widget.onSendCode?.call().then((value) {
      if (value != null) {
        value.msgType = 1;
        _sendCodeKey.currentState?.sendCode(value);
      }
    });
  }

  /// 国家变更
  void _onCountryChanged(MSXCountry? country) {
    if (country != null) {
      widget.onCountryChanged?.call(country);
      if (mounted) {
        setState(() {
          _userCountry = country;
        });
      }
    }
  }

  /// 粘贴
  void _onPaste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text != null && MSXJCRegexp.code.regexp.hasMatch(text)) {
      _controller.text = text;
      widget.onChanged?.call(text);
    }
  }

  /// 更新配置
  void _updateConfig() {
    switch (_inputType) {
      case MSXSecurityCenterInputType.normal:
        _keyboardType = widget.keyboardType;
        break;
      case MSXSecurityCenterInputType.emailCode:
      case MSXSecurityCenterInputType.mobileCode:
      case MSXSecurityCenterInputType.googleCode:
        _keyboardType = TextInputType.number;
        break;
      case MSXSecurityCenterInputType.mobile:
        _keyboardType = TextInputType.number;
        break;
      case MSXSecurityCenterInputType.password:
        _keyboardType = TextInputType.text;
        break;
      case MSXSecurityCenterInputType.email:
        _keyboardType = TextInputType.emailAddress;
        break;
      case MSXSecurityCenterInputType.uid:
        _keyboardType = TextInputType.number;
    }
  }

  /// 输入限制
  List<TextInputFormatter>? _inputFormatters() {
    if (widget.inputFormatters != null) {
      return widget.inputFormatters;
    }
    switch (_inputType) {
      case MSXSecurityCenterInputType.normal:
        return null;
      case MSXSecurityCenterInputType.emailCode:
      case MSXSecurityCenterInputType.mobileCode:
      case MSXSecurityCenterInputType.googleCode:
        return [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ];
      case MSXSecurityCenterInputType.mobile:
        return [
          FilteringTextInputFormatter.digitsOnly,
        ];
      case MSXSecurityCenterInputType.password:
      case MSXSecurityCenterInputType.email:
      case MSXSecurityCenterInputType.uid:
        return null;
    }
  }

  /// 右侧操作按钮
  Widget? _suffixIcon() {
    switch (_inputType) {
      case MSXSecurityCenterInputType.normal:
        return null;
      case MSXSecurityCenterInputType.emailCode:
      case MSXSecurityCenterInputType.mobileCode:
        return MSX_SendCodeWidget(
          key: _sendCodeKey,
          onSendCode: widget.onSendCode,
          countdownSuffix: widget.countdownSuffix,
          countdownTextColor: widget.countdownTextColor,
        );
      case MSXSecurityCenterInputType.googleCode:
        return InkWell(
          onTap: _onPaste,
          child: Text(
            context.l10n().paste,
            style:
                context.font15().copyWith(color: context.cvColors().textBrand),
          ),
        );
      case MSXSecurityCenterInputType.mobile:
      case MSXSecurityCenterInputType.password:
      case MSXSecurityCenterInputType.email:
        return null;
    }
    return null;
  }

  void _activeUpdateBorder() {
    if (_activeErrorText != null) {
      _borderColor = context.cvColors().textError;
    } else {
      _activeErrorText = null;
      _borderColor = context.cvColors().textFirst;
    }
    setState(() {});
    _updateBorder();
  }

  /// 更新 border 和 error text
  void _updateBorder() {
    if (_activeErrorText != null) {
      return;
    }
    if (_focusNode.hasFocus) {
      _borderColor = context.cvColors().textFirst;
      _errorText = null;
      widget.errorTextShowing?.call(false);
    } else {
      _borderColor = null;
      _errorText = null;
      widget.errorTextShowing?.call(false);
      switch (_inputType) {
        case MSXSecurityCenterInputType.normal:
        case MSXSecurityCenterInputType.emailCode:
        case MSXSecurityCenterInputType.mobileCode:
        case MSXSecurityCenterInputType.googleCode:
        case MSXSecurityCenterInputType.uid:
          break;
        case MSXSecurityCenterInputType.password:
          if (widget.isNeedCheckPassword) {
            _checkValue(regexp: MSXJCRegexp.loginPassword);
          }
          break;
        case MSXSecurityCenterInputType.email:
          _checkValue(regexp: MSXJCRegexp.email);
          break;
        case MSXSecurityCenterInputType.mobile:
          _checkValue(regexp: MSXJCRegexp.phone);
          break;
      }
    }
    setState(() {});
  }

  /// 校验输入
  void _checkValue({required MSXJCRegexp regexp}) {
    final text = _controller.text;
    if (text.isNotEmpty) {
      if (!regexp.regexp.hasMatch(text)) {
        _borderColor = context.cvColors().textError;
        _errorText =
            widget.showErrowText ? regexp.regexpWarning(context) : null;
        widget.errorTextShowing?.call(_errorText != null);
      }
    }
  }
}

enum MSX_SendCodeStatus {
  /// 初始状态
  ready,

  /// 倒计时
  countdown,

  /// 重试
  retry;
}

class MSX_SendCodeWidget extends StatefulWidget {
  const MSX_SendCodeWidget({
    super.key,
    this.onSendCode,
    this.countdownSuffix,
    this.countdownTextColor,
  });

  final AsyncValueGetter<MSXSendCodeDTO?>? onSendCode;

  /// 可选的倒计时后缀，仅用于需要补充重试提示的页面。
  final String? countdownSuffix;

  /// 可选的倒计时文字颜色，默认沿用主色。
  final Color? countdownTextColor;

  @override
  State<MSX_SendCodeWidget> createState() => MSX_SendCodeWidgetState();
}

class MSX_SendCodeWidgetState extends State<MSX_SendCodeWidget> {
  MSX_SendCodeStatus _status = MSX_SendCodeStatus.ready;

  Timer? _timer;
  int _countdown = 60;

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String title;
    switch (_status) {
      case MSX_SendCodeStatus.ready:
        title = context.l10n().send_code;
        break;
      case MSX_SendCodeStatus.countdown:
        final suffix = widget.countdownSuffix;
        title = suffix == null || suffix.isEmpty
            ? '${_countdown}s'
            : '${_countdown}s $suffix';
        break;
      case MSX_SendCodeStatus.retry:
        title = context.l10n().send_again;
        break;
    }

    return InkWell(
      onTap: _onSendCode,
      child: Text(
        title,
        style: context.h3().copyWith(
              color: _status == MSX_SendCodeStatus.countdown
                  ? widget.countdownTextColor ?? context.cvColors().textBrand
                  : context.cvColors().textBrand,
            ),
      ),
    );
  }

  /// 发送验证码
  void _onSendCode() {
    switch (_status) {
      case MSX_SendCodeStatus.ready:
      case MSX_SendCodeStatus.retry:
        widget.onSendCode?.call().then((value) {
          if (value != null) {
            sendCode(value);
          }
        });
        break;
      case MSX_SendCodeStatus.countdown:
        // do nothing
        break;
    }
  }

  /// 发送验证码请求
  void sendCode(MSXSendCodeDTO data) {
    MSXLoading.show();
    MSXSecurityCenterRepository().doSendCode(data: data).then((value) {
      MSXLoading.dismiss();
      switch (data.msgType) {
        case 0:
          XCMToast.success(context.l10n().tfa_sms_code_send);
          break;
        case 1:
          XCMToast.success(context.l10n().tfa_voice_code_send);
          break;
        case 2:
          XCMToast.success(context.l10n().tfa_email_code_send);
          break;
        default:
          break;
      }
      setState(() {
        _status = MSX_SendCodeStatus.countdown;
      });
      _startTimer();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 开始倒计时
  void _startTimer() {
    _cancelTimer();
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      _countdown--;
      if (_countdown <= 0) {
        _status = MSX_SendCodeStatus.retry;
        _cancelTimer();
      }
      setState(() {});
    });
  }

  /// 结束倒计时
  void _cancelTimer() {
    _countdown = 60;
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }
}
