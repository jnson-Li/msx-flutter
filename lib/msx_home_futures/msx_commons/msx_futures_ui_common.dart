import 'dart:math';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 下单区输入框的文字样式
TextStyle orderInputStyle(BuildContext context) {
  return context.font14().copyWith(
        color: context.cvColors().textFirst,
        fontWeight: MSXFontWeightXT.medium,
        // height: 1,
      );
}

/// 输入框HintStyle的样式
TextStyle orderHintStyleStyle(BuildContext context) {
  return context.cvColors().textThird.s14W500;
}

/// 输入框右边的单位
TextStyle orderInputRightStyle(BuildContext context) {
  return context.font14().copyWith(
        color: context.cvColors().textFirst,
        fontWeight: FontWeight.w400,
        // height: 1,
      );
}

/// 输入框旁边的按钮的样式
TextStyle orderInputButtonStyle(
  BuildContext context, {
  Color? color,
}) {
  return context.font14().copyWith(
        color: color ?? context.cvColors().blackWhiteA80,
        fontWeight: FontWeight.w500,
        // height: 1,
      );
}

/// 输入框里面右边按钮的样式
TextStyle orderInputRightButtonStyle(
  BuildContext context, {
  Color? color,
}) {
  return context.font14().copyWith(
        color: color ?? context.cvColors().main,
        fontWeight: FontWeight.w500,
        // height: 1,
      );
}

Color getRandomColor() {
  return Color.fromARGB(
    255,
    Random.secure().nextInt(200),
    Random.secure().nextInt(200),
    Random.secure().nextInt(200),
  );
}

/// 全部平仓和撤销全部的按钮
bool shouldEnableCancelAllEntrust({
  required bool hasOrders,
  required bool hideOtherSymbols,
}) {
  // 隐藏其他合约时，撤销请求会按当前交易对限定范围，因此筛选状态不应禁用按钮。
  return hasOrders;
}

Widget listRightBtn(
  BuildContext context, {
  required String title,
      Color? textColor,
}) {
  return Container(
    height: 24,
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: 8,),
    decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: const BorderRadius.all(Radius.circular(4))),
    child: Text(title,
        style: (textColor ?? context.cvColors().textFirst).s12W400,
        strutStyle: const StrutStyle(
          forceStrutHeight: true,
        )),
  );
}

// 分割线
Widget lineWidget(
  BuildContext context, {
  double? top,
}) {
  return Container(
    height: 1.0,
    color: context.cvColors().inputBackground,
    margin: EdgeInsets.only(
      top: top ?? 0,
    ),
  );
}

// 修改 撤单
Widget smallButtonWidget(
    BuildContext context, {
      required String title,
      required GestureTapCallback? onTap,
      EdgeInsetsGeometry? margin,
    }) {
  return InkWell(
    onTap: onTap,
    child: Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      margin: margin ?? const EdgeInsets.only(top: 0, left: 12),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.center,
      child: AutoSizeText(title,
          minFontSize: 8,
          style: context.cvColors().textFirst.s12W400,),
    ),
  );
}
