import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_regexp.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_softnote_textfield_widget.dart';

enum MSXSecurityCenterInputType {
  /// 默认
  normal,

  /// 密码
  password,
}

class MSXSecurityCenterInputController extends ChangeNotifier {
  MSXSecurityCenterInputType inputType = MSXSecurityCenterInputType.normal;
  bool? isClear;
  String? input;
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

  ///设置指定的错误信息
  void setErrorText(String? errorText) {
    mErrorText = errorText;
    notifyListeners();
    mErrorText = null;
  }
}

class MSXSecurityCenterInputWidget extends StatefulWidget {
  const MSXSecurityCenterInputWidget(
      {super.key,
      this.controller,
      this.inputType = MSXSecurityCenterInputType.normal,
      this.enabled = true,
      this.title,
      this.text,
      this.hintText,
      this.keyboardType,
      this.onChanged,
      this.onEnable,
      this.isNeedCheckPassword = false,
      this.onFocus,
      this.errorTextShowing,
      this.focusNode,
      this.viewFinishWidget = true,
      this.inputFormatters});

  final MSXSecurityCenterInputController? controller;

  /// 输入类型
  final MSXSecurityCenterInputType inputType;

  /// 是否可输入
  final bool enabled;

  /// 标题
  final String? title;

  /// 内容
  final String? text;

  /// 占位文本
  final String? hintText;

  /// 键盘类型
  final TextInputType? keyboardType;

  /// 输入变动
  final ValueChanged<String>? onChanged;

  /// 是否可用
  final ValueChanged<bool>? onEnable;

  /// 类型为密码时，是否需要检测密码是否合规
  final bool isNeedCheckPassword;

  ///输入框获取焦点的变化
  final ValueChanged<bool>? onFocus;

  ///error text是否正在显示中
  final ValueChanged<bool>? errorTextShowing;

  ///想控制焦点，可从外面传进来
  final FocusNode? focusNode;

  ///是否需要显示软件盘上面的完成按钮
  final bool viewFinishWidget;

  ///输入限制
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<MSXSecurityCenterInputWidget> createState() =>
      MSX_SecurityCenterInputWidgetState();
}

class MSX_SecurityCenterInputWidgetState extends State<MSXSecurityCenterInputWidget> {
  final TextEditingController _controller = TextEditingController();
  late FocusNode _focusNode;

  late MSXSecurityCenterInputType _inputType;

  TextInputType? _keyboardType;

  String? _errorText;

  ///主动报错的信息
  String? _activeErrorText;

  Color? _borderColor;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _inputType = widget.inputType;
    _updateConfig();
    widget.controller?.inputType = _inputType;
    widget.controller?.addListener(() {
      final type = widget.controller?.inputType;
      if (type != null) {
        _inputType = type;
        _updateConfig();
        WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
          setState(() {});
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
      _activeErrorText = widget.controller?.mErrorText;
      _activeUpdateBorder();
    });
    _focusNode.addListener(() {
      _updateBorder();
      widget.onFocus?.call(_focusNode.hasFocus);
    });
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(8);
    final borderColor = _borderColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Visibility(
          visible: widget.title != null,
          child: Padding(
            padding: EdgeInsets.only(bottom: MSXUIConstants.px_12),
            child: Text(
              widget.title ?? '',
              style: context
                  .font13()
                  .copyWith(color: context.cvColors().textFirst),
            ),
          ),
        ),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: borderRadius,
            border: borderColor != null
                ? Border.all(color: borderColor, width: 1)
                : Border.all(color: Colors.transparent, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: MSXTextFieldWidget(
                  backgroundColor: Colors.transparent,
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  borderRadius: borderRadius,
                  enabled: widget.enabled,
                  controller: _controller,
                  focusNode: _focusNode,
                  keyboardType: _keyboardType,
                  text: widget.text,
                  inputFormatters: _inputFormatters(),
                  onChanged: _onChange,
                  hintText: widget.hintText,
                  enableObscure: _inputType == MSXSecurityCenterInputType.password,
                  suffixIcon: _suffixIcon(),
                  needFinishWidget: widget.viewFinishWidget,
                ),
              ),
            ],
          ),
        ),
        Visibility(
          visible: _errorText != null || _activeErrorText != null,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _errorText ?? _activeErrorText ?? '',
              style: context
                  .font14()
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
      case MSXSecurityCenterInputType.password:
        if (widget.isNeedCheckPassword) {
          widget.onEnable?.call(MSXJCRegexp.loginPassword.regexp.hasMatch(text));
        } else {
          widget.onEnable?.call(text.isNotEmpty);
        }
        break;
    }
  }

  /// 更新配置
  void _updateConfig() {
    switch (_inputType) {
      case MSXSecurityCenterInputType.normal:
        _keyboardType = widget.keyboardType;
        break;
      case MSXSecurityCenterInputType.password:
        _keyboardType = TextInputType.text;
        break;
    }
  }

  /// 输入限制
  List<TextInputFormatter>? _inputFormatters() {
    return widget.inputFormatters;
  }

  /// 右侧操作按钮
  Widget? _suffixIcon() {
    switch (_inputType) {
      case MSXSecurityCenterInputType.normal:
      case MSXSecurityCenterInputType.password:
        return null;
    }
  }

  void _activeUpdateBorder() {
    if (_activeErrorText != null) {
      _borderColor = context.cvColors().red;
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
          break;
        case MSXSecurityCenterInputType.password:
          if (widget.isNeedCheckPassword) {
            _checkValue(regexp: MSXJCRegexp.loginPassword);
          }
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
        _borderColor = context.cvColors().red;
        _errorText = regexp.regexpWarning(context);
        widget.errorTextShowing?.call(_errorText != null);
      }
    }
  }
}
