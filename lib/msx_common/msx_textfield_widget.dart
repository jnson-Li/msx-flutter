import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXTextFieldWidget extends StatefulWidget {
  const MSXTextFieldWidget(
      {super.key,
      this.height = 48,
      this.padding,
      this.borderRadius,
      this.enabled = true,
      this.controller,
      this.focusNode,
      this.keyboardType,
      this.textInputAction,
      this.style,
      this.text,
      this.inputFormatters,
      this.onChanged,
      this.backgroundColor,
      this.hintText,
      this.enableClear = true,
      this.enableObscure = false,
      this.prefixIcon,
      this.suffixIcon,
      this.border,
      this.showKeyboardActions = true,
      this.hintStyle,
      this.textAlign
      });

  final double height;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  final bool enabled;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextStyle? style;
  final String? text;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final Color? backgroundColor;
  final Border? border;
  final showKeyboardActions;

  // final Color? textColor;
  final String? hintText;
  final bool enableClear;
  final bool enableObscure;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final TextStyle? hintStyle;
  final TextAlign? textAlign;


  @override
  State<MSXTextFieldWidget> createState() =>
      MSX_SoftnoteTextFieldWidgetState();
}

class MSX_SoftnoteTextFieldWidgetState extends State<MSXTextFieldWidget> {
  late String _text;

  /// 隐藏文字
  bool _obscureText = false;

  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool paddingRightIsZero = false;

  @override
  void initState() {
    super.initState();
    _text = widget.text ?? '';
    _controller = widget.controller ?? TextEditingController();
    _controller.text = _text;
    _controller.addListener(() {
      final text = _controller.text;
      if (mounted) {
        setState(() {
          _text = text;
        });
      }
    });
    _focusNode = widget.focusNode ?? FocusNode();
    _obscureText = widget.enableObscure;
    if(widget.padding != null){
      bool isZero = widget.padding?.resolve(TextDirection.ltr).right == 0;
      paddingRightIsZero = isZero && widget.enableObscure; // 密码框，调整间距，避免误触删除
    }

  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? context.cvColors().bgSecond,
        border: widget.border,
        borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
      ),
      child: Platform.isIOS
          ? _getTextField()
          : Listener(
              ///为适配鸿蒙手机obscureText导致的焦点失效问题
              onPointerDown: (e) {
                if (!FocusScope.of(context).hasFocus) {
                  FocusScope.of(context).requestFocus(_focusNode);
                }
              },
              child: _getTextField(),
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
      style: widget.style ??
          context.font16().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
              ),
      cursorWidth: MSXUIConstants.px_2,
      inputFormatters: widget.inputFormatters,
      obscureText: _obscureText,
      textAlign: widget.textAlign??TextAlign.start,
      decoration: InputDecoration(
        isCollapsed: true,
        contentPadding: const EdgeInsets.only(top: 2),
        hintText: widget.hintText,
        hintStyle: widget.hintStyle??context.font16().copyWith(
              color: context.cvColors().textDisable,
              fontWeight: MSXFontWeightXT.regular,
            ),
        prefixIcon: widget.prefixIcon,
        prefixIconConstraints: const BoxConstraints(maxHeight: 20),
        suffixIcon: _suffixIcon(context),
        suffixIconConstraints: const BoxConstraints(maxHeight: 20),
        border: InputBorder.none,
      ),
    );

    return widget.showKeyboardActions
        ? MSXCommonKeyBoardActionWidget(
            _focusNode,
            Center(
              child: textField,
            ))
        : Center(
            child: textField,
          );
  }

  void _onChanged(String text) {
    widget.onChanged?.call(text);
    setState(() {
      _text = text;
    });
  }

  /// 后缀 widget
  Widget _suffixIcon(BuildContext context) {
    var list = <Widget>[];
    if (widget.enabled) {
      // 输入非空且开启删除功能，显示删除按钮,并且在输入中
      if (_text.isNotEmpty &&
          widget.enableClear &&
          (widget.focusNode?.hasFocus ?? false)) {
        list.add(_clearWidget(context));
      }
      if (widget.enableObscure) {
        list.add(_obscureWidget(context));
      }
    }
    final userSuffix = widget.suffixIcon;
    if (userSuffix != null) {
      list.add(Padding(
        padding: const EdgeInsets.only(left: 10),
        child: userSuffix,
      ));
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: list,
    );
  }

  /// 删除按钮
  Widget _clearWidget(BuildContext context) {
    final padding = paddingRightIsZero ?  const EdgeInsets.symmetric(horizontal: 6.0) : const EdgeInsets.only(left: 12.0);
    return Container(
      // color: Colors.red,
      child: InkWell(
        onTap: () {
          _controller.clear();
          _onChanged('');
        },
        child: Padding(
          padding:padding,
          child: SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonClearIcon),
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcATop)),
        ),
      ),
    );
  }

  /// 密码可见性切换按钮：显隐状态切换，浅色模式为黑色，深色模式为白色
  Widget _obscureWidget(BuildContext context) {
    final padding = paddingRightIsZero ?  const EdgeInsets.only(left: 6.0,right: 12) : const EdgeInsets.only(left: 12.0);
    return Container(
      // color: Colors.green,
      child: InkWell(
        onTap: () {
          setState(() {
            _obscureText = !_obscureText;
          });
        },
        child: Padding(
          padding: padding,
          child: SvgPicture.asset(
            _obscureText
                ? context.asset(MsximageAsset.assetSvgMsxSecurityEyeClose,
                    noDark: true)
                : context.asset(MsximageAsset.assetSvgMsxSecurityEyeOpen,
                    noDark: true),
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(
                context.cvColors().textFirst, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }
}
