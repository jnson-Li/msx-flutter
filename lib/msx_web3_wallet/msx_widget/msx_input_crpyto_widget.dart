import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_image.dart';

typedef InputRightClick = Function();
typedef TextChanged = Function(String text);

class MSXInputTextWidget extends StatelessWidget {
  String title;
  String hint;
  String leftIcon;
  String leftText;
  bool canInput;
  String rightText;
  String rightText2;
  String rightTextIcon;
  Color? rightTextColor;
  String rightIcon;
  String rightHint;
  double marginTop;
  TextEditingController? mController;
  InputRightClick? inputRightClick;
  InputRightClick? inputRightTextIconClick;
  TextInputType keyboardType;
  TextChanged? textChanged;
  String? errorMsg;
  VoidCallback? onEditingComplete;
  List<TextInputFormatter>? inputFormatters;
  Widget? leftIconWidget;
  Widget? rightWidget;
  Widget? titleWidget;

  MSXInputTextWidget(
      {required this.title,
      this.mController = null,
      this.hint = '',
      this.rightText = '',
      this.rightText2 = '',
      this.rightTextColor,
      this.rightTextIcon = '',
      this.rightIcon = '',
      this.rightHint = '',
      this.leftIcon = '',
      this.leftText = '',
      this.marginTop = 16.0,
      this.inputRightClick = null,
      this.inputRightTextIconClick = null,
      this.keyboardType = TextInputType.text,
      this.textChanged = null,
      this.canInput = false,
      this.errorMsg,
      this.onEditingComplete,
      this.inputFormatters,
      this.leftIconWidget,
      this.rightWidget,
      this.titleWidget});

  @override
  Widget build(BuildContext context) {
    bool showError = errorMsg?.isNotEmpty == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titleWidget ?? Text(title, style: context.font14()),
        const SizedBox(
          height: 8,
        ),
        Container(
          padding: const EdgeInsets.only(left: 16.0, right: 16.0),
          height: 48,
          decoration: BoxDecoration(
            border: Border.all(
              width: 1,
              color: showError
                  ? context.cvColors().red
                  : context.cvColors().bgSecond,
            ),
            color: context.cvColors().bgSecond,
            borderRadius: const BorderRadius.all(Radius.circular(8)),
          ),
          child: Row(
            children: [
              Expanded(
                child: getLeftWidget(context),
              ),
              const SizedBox(
                width: 12,
              ),
              InkWell(
                  onTap: () {
                    if (inputRightClick != null) {
                      inputRightClick!();
                    }
                  },
                  child: rightWidget ?? getRightWidget(context))
            ],
          ),
        ),
        Visibility(
            visible: errorMsg?.isNotEmpty == true,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                errorMsg ?? "",
                style: context
                    .font12()
                    .copyWith(color: context.cvColors().negative),
              ),
            ))
      ],
    ).intoPadding(padding: EdgeInsets.only(top: marginTop));
  }

  Widget getLeftWidget(BuildContext context) {
    if (canInput) {
      return getLeftInputWidget(context, keyboardType: keyboardType);
    } else {
      if (leftText.isNotEmpty) {
        return getLeftTextIconWidget(context);
      } else {
        return getLeftInputWidget(context, keyboardType: keyboardType);
      }
    }
  }

  /**
   * 右边控件
   */
  Widget getRightWidget(BuildContext context) {
    //文本图标组合
    if (rightTextIcon.isNotEmpty) {
      return getInputRightTextAndIcon(context);
    }
    //单独图标
    else if (rightIcon.isNotEmpty) {
      return getInputRightIcon(context);
    }
    //文本组合
    else {
      return getInputRightText(context);
    }
  }

  /**
   * 左侧图标文本组合
   */
  Widget getLeftTextIconWidget(BuildContext context) {
    var left = leftIconWidget ?? MSXJCNetWorkImage(leftIcon);
    return Row(
      children: [
        left,
        const SizedBox(
          width: 4,
        ),
        Expanded(
          child: Text(
            leftText,
            style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
          ),
        )
      ],
    );
  }

  /**
   * 左侧提示语输入框组合
   */
  Widget getLeftInputWidget(BuildContext context,
      {required TextInputType keyboardType}) {
    return TextField(
      style: context.font14().copyWith(
          color: context.cvColors().textFirst, fontWeight: MSXFontWeightXT.w500),
      keyboardType: keyboardType,
      readOnly: !canInput,
      textAlign: TextAlign.start,
      autocorrect: false,
      decoration: InputDecoration(
          border: InputBorder.none,
          isCollapsed: true,
          hintStyle: context.font14().copyWith(
              color: context.cvColors().textDisable,
              fontWeight: MSXFontWeightXT.w500),
          hintText: hint,
          prefixIcon: leftIcon.isNotEmpty
              ? SvgPicture.asset(context.asset(leftIcon))
              : null),
      controller: mController,
      onChanged: (text) {
        if (textChanged != null) {
          textChanged!(text);
        }
      },
      onEditingComplete: onEditingComplete,
      inputFormatters: inputFormatters,
    );
  }

  /**
   * 输入框右边二个文本控件
   */
  Widget getInputRightText(BuildContext context) {
    return Row(
      children: [
        Text(
          rightText,
          style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
        ),
        Visibility(
          visible: rightText2.isNotEmpty,
          child: Padding(
            padding: const EdgeInsets.only(left: 10.0),
            child: Text(
              rightText2 ?? '',
              style: context.font14().copyWith(
                  color: context.cvColors().main,
                  fontWeight: MSXFontWeightXT.w500),
            ),
          ),
        )
      ],
    );
  }

  /**
   * 输入框右边图标控件
   */
  Widget getInputRightIcon(BuildContext context) {
    return SvgPicture.asset(context.asset(rightIcon));
  }

  /**
   * 输入框右边文本和图标
   */
  Widget getInputRightTextAndIcon(BuildContext context) {
    return Row(
      children: [
        InkWell(
          child: Text(
            rightTextIcon,
            style: context.font14().copyWith(
                color: rightTextColor ?? context.cvColors().main,
                fontWeight: MSXFontWeightXT.w500),
          ),
          onTap: () {
            inputRightTextIconClick?.call();
          },
        ),
        const SizedBox(
          width: 12,
        ),
        SvgPicture.asset(context.asset(rightIcon))
      ],
    );
  }
}
