import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_common_keyboard_action.dart';
import 'package:flutter_svg/svg.dart';

class MSXCommonTextfieldWidget extends StatefulWidget {
  const MSXCommonTextfieldWidget(
      {super.key,
      this.height = 36,
      this.padding,
      this.borderRadius,
      this.suffixCallBack,
      this.enabled = true,
      this.controller,
      this.focusNode,
      this.keyboardType,
      this.textInputAction,
      this.textStyle,
      this.inputFormatters,
      this.onChanged,
      this.backgroundColor,
      this.hintText,
      this.hintStyle,
      this.suffixText,
      this.isShowSuffixIcon,
      this.prefixIcon,
      this.commondSuffixIcon,
      this.suffixStyle,
      this.rightWidget,
      this.border});

  final double height;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  final bool enabled;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextStyle? textStyle;
  // final String? text;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final Color? backgroundColor;
  final Border? border;

  final VoidCallback? suffixCallBack;

  ///  后缀标题
  final String? suffixText;
  final TextStyle? suffixStyle;

  /// 是否展示下箭头
  final bool? isShowSuffixIcon;
  final Widget? rightWidget;
  // final Color? textColor;
  final String? hintText;
  final TextStyle? hintStyle;
  final Widget? prefixIcon;
  final Widget? commondSuffixIcon;
  // final bool enableClear;
  // final bool enableObscure;
  // final Widget? prefixIcon;
  // final Widget? suffixIcon;

  @override
  State<MSXCommonTextfieldWidget> createState() => MSX_CommonTextfieldWidgetState();
}

class MSX_CommonTextfieldWidgetState extends State<MSXCommonTextfieldWidget> {
  // late String _text;

  // /// 隐藏文字
  // bool _obscureText = false;

  late TextEditingController _controller;
  late FocusNode _focusNode;

  /// 边框颜色
  Color? _borderColor;

  @override
  void initState() {
    super.initState();
    // _text = widget.text ?? '';
    _controller = widget.controller ?? TextEditingController();
    // _controller.text = _text;
    // _controller.addListener(() {
    //   // final text = _controller.text;
    //   // setState(() {
    //   //   _text = text;
    //   // });
    // });
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(() {
      if (mounted) {
        setState(() {
          if (_focusNode.hasFocus) {
            _borderColor = context.cvColors().textBlack;
          } else {
            _borderColor = null;
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: widget.backgroundColor ??
              (widget.enabled
                  ? context.cvColors().bgThird
                  : context.cvColors().divideSecondLine),
          border: widget.border ?? Border.all(color: _borderColor ?? Colors.transparent),
          borderRadius: widget.borderRadius ?? BorderRadius.circular(4)),
      child: Row(
        children: [
          Visibility(
            visible: widget.prefixIcon != null,
            child: widget.prefixIcon ?? Container(),
          ),
          Expanded(child: _getTextField()),
          if (widget.rightWidget != null) widget.rightWidget!,
          Visibility(
            visible: widget.commondSuffixIcon != null,
            child: widget.commondSuffixIcon ?? Container(),
          ),
          Visibility(
            visible: (widget.suffixText ?? '').isNotEmpty,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: InkWell(
              onTap: () {
                if (_focusNode.hasFocus) {
                  FocusScope.of(context).unfocus();
                }
                widget.suffixCallBack?.call();
              },
              child: Row(
                children: [
                  // 单位
                  Text(
                    widget.suffixText ?? '',
                    style: widget.suffixStyle ??
                        context.font14().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: FontWeight.w400,
                            ),
                  ),
                  Visibility(
                    visible: widget.isShowSuffixIcon ?? false,
                    child: Padding(
                      padding: EdgeInsets.only(left: MSXUIConstants.px_6),
                      child: context.walletDropDownImage()
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _getTextField() {
    final textField = TextField(
      enabled: widget.enabled,
      controller: _controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      // textAlignVertical: TextAlignVertical.center,
      onChanged: _onChanged,
      style: widget.textStyle ??
          context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
              ),
      cursorWidth: MSXUIConstants.px_2,
      cursorColor: context.cvColors().main,
      inputFormatters: widget.inputFormatters,
      // obscureText: _obscureText,
      decoration: InputDecoration(
        isCollapsed: true,
        // contentPadding: EdgeInsets.only(top: 2),
        // contentPadding: EdgeInsets.zero,
        hintText: widget.hintText,
        hintStyle: widget.hintStyle ??
            context.font14().copyWith(
                  color: context.cvColors().textDisable,
                  fontWeight: MSXFontWeightXT.regular,
                ),
        // prefixIcon: widget.prefixIcon,
        // prefixIconConstraints: const BoxConstraints(maxHeight: 20),
        // suffixIcon: _suffixIcon(context),
        // suffixIconConstraints: const BoxConstraints(maxHeight: 20),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
      ),
    );
    return MSXCommonKeyBoardActionWidget(
      _focusNode,
      Center(
        child: textField,
      ),
    );
  }

  void _onChanged(String text) {
    widget.onChanged?.call(text);
    // setState(() {
    //   _text = text;
    // });
  }
}
