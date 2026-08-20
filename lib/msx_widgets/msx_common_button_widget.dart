import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:k_chart/flutter_k_chart.dart';


/// 按钮可用下的不同样式.白色主题设计的，
/// 内置的几种样式，方便使用
enum MSXCommonButtonStyle{
   main,  //背景：黄，文字：黑  （样式见：行情自选 - 添加至自选）
   black,
   gray,
   red,
   white,  //背景：无背景
   whiteBorder,//背景：无背景, 有边框
   normal,  //无底色，能看见文字（样式见：行情自选 - 添加至其他交易对）
}
/// 通用按钮样式
class MSXCommonButton extends StatefulWidget {
  final VoidCallback? onTap;
  final String text;
  final bool enable;
  final FontWeight? weight;
  final double textSize;
  final TextStyle? textStyle;
  final double height;
  final Color? enableBackgroundColor; //优先级最高，会覆盖btnStyle
  final Color? disableBackgroundColor;//优先级最高， 会覆盖btnStyle
  final Color? enableTextColor;//优先级最高， 覆盖btnStyle
  final Color? disableTextColor;//优先级最高， 覆盖btnStyle
  final double? borderRadius;
  final MSXCommonButtonStyle? btnStyle; //内置几种样式，
  const MSXCommonButton(this.text,
      {super.key,
      this.btnStyle = MSXCommonButtonStyle.main,
      this.onTap,
      this.textStyle,
      this.enable = true,
      this.weight = MSXUIConstants.fontWeight500,
      this.textSize = MSXUIConstants.textSize16,
      this.height = MSXUIConstants.px_48,
      this.borderRadius = MSXUIConstants.px_8,
      this.enableBackgroundColor,
      this.disableBackgroundColor,
      this.enableTextColor,
      this.disableTextColor});

  @override
  State<StatefulWidget> createState() {
    return MSX_CommonButtonState();
  }
}

class MSX_CommonButtonState extends State<MSXCommonButton> {
  bool _canClickCallBack = true;
  final Duration _duration = const Duration(milliseconds: 400);

  ///防止重复点击
  void Function()? throttleFuture(VoidCallback? function) {
    return () {
      if (_canClickCallBack) {
        _canClickCallBack = !_canClickCallBack;
        function?.call();
        Future.delayed(_duration, () {
          _canClickCallBack = !_canClickCallBack;
        });
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = getBgColorAndTextColor();
    Color bgColor = colors[0]; //背景色
    Color clickColor = colors[1]; //点击色
    Color textColor = colors[2]; //文字颜色
    if (widget.enable) {
      // 如果外部传了具体的颜色，以外部优先 enableBackgroundColor
      bgColor = widget.enableBackgroundColor ?? bgColor;
      textColor =
          // widget.enableTextColor ?? context.cvColors().textInverseMain;
          widget.enableTextColor ?? textColor;
    } else {
      bgColor = widget.disableBackgroundColor ?? context.cvColors().bgDisable;
      textColor = widget.disableTextColor ?? context.cvColors().textDisable;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(widget.borderRadius ?? MSXUIConstants.px_8),
        highlightColor: clickColor,
        onTap: widget.enable ? throttleFuture(widget.onTap) : null,
        child: Container(
            height: widget.height,
            width: double.maxFinite,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(widget.borderRadius ?? MSXUIConstants.px_8),
                border: getBorder()),
            child: AutoSizeText(
              widget.text,
              softWrap: false,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: (widget.textStyle ??
                  textColor.s16W500.copyWith(fontWeight: widget.weight, fontSize: widget.textSize)).copyWith(height: 1.1),
              minFontSize: 8,
            )),
      ),
    );
  }

  ///边框色
  BoxBorder? getBorder(){
    if (widget.btnStyle == MSXCommonButtonStyle.whiteBorder){
      return Border.all(
          color: context.cvColors().borderSubtle, width: 1);
    };
    return null;
   }

   List<Color> getBgColorAndTextColor(){
    Color bgColor, clickColor, textColor;
    switch (widget.btnStyle){
      case MSXCommonButtonStyle.main:
        bgColor = context.cvColors().main;
        clickColor = context.cvColors().main7;
        textColor = MSXJCBaseColor.black;
        break;
      case MSXCommonButtonStyle.black:
        bgColor = context.cvColors().bgInversePrimary;
        clickColor = context.cvColors().bgInverseSecondary;
        textColor = context.cvColors().textInverseMain;
        break;
      case MSXCommonButtonStyle.gray:
        bgColor = context.cvColors().bgInput;
        clickColor = context.cvColors().bgThird;
        textColor = context.cvColors().textFirst;
        break;
      case MSXCommonButtonStyle.red:
        bgColor = MSXJCBaseColor.red6;
        clickColor = MSXJCBaseColor.red7;
        textColor = context.cvColors().white;
        break;
      case MSXCommonButtonStyle.white:
        bgColor =  context.cvColors().bgFirst;
        clickColor = context.cvColors().bgFirst;;
        textColor = context.cvColors().textFirst;
        break;
      case MSXCommonButtonStyle.whiteBorder:
        bgColor = context.cvColors().bgFirst;
        clickColor =  context.cvColors().bgFirst;;
        textColor = context.cvColors().textFirst;
        break;
      case MSXCommonButtonStyle.normal:
        bgColor = context.cvColors().bgFirst;
        clickColor = bgColor;
        textColor = context.cvColors().textFirst;
        break;
      default:
        bgColor = context.cvColors().main;
        clickColor = bgColor;
        textColor = MSXJCBaseColor.black;
    }
    return [bgColor,clickColor,textColor];
  }
}
