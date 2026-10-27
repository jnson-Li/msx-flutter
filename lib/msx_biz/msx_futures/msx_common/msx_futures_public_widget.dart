import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_common_underline_text.dart';
import 'package:msx/msx_widgets/msx_order_price_edit.dart';

Widget leftTitleRightValue({
  required BuildContext context,
  required String title,
  required String value,
  Color? valueColor,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        title,
        style: titleTextStyle(context),
      ),
      const Expanded(child: SizedBox()),
      Text(
        value,
        style: valueTextStyle(context).copyWith(
          color: valueColor ?? context.cvColors().textFirst,
        ),
      ),
    ],
  );
}

// 右边的样式
TextStyle valueTextStyle(BuildContext context) {
  return context.cvColors().textFirst.s14W500;
}

// 左边的样式
TextStyle titleTextStyle(BuildContext context) {
  return context.cvColors().textThird.s14W400;
}

// 左边的样式
TextStyle titleTextStyle2(BuildContext context) {
  return context.cvColors().textThird.s14W400;
}

// 带边框的Cell
Widget cellWithBorder({
  required BuildContext context,
  required String title,
  bool showUnderLine = false,
  String? alertContent,
  List<String>? values,
  List<Color>? valueColors,
  GestureTapCallback? copyOnTap,
  GestureTapCallback? infoOnTap,
}) {
  const imageSize = 13.0;
  List<Widget> childrens = [
    showUnderLine
        ? MSXCommonUnderLineText(
            text: title, textStyle: defaultTitleStyle(context: context), alertContent: alertContent)
        : Text(
            title,
            textAlign: TextAlign.left,
            style: defaultTitleStyle(context: context),
          ),
    const Expanded(child: SizedBox()),
  ];
  if (values != null) {
    List<TextSpan> textSpans = [];
    for (int index = 0; index < values.length; index++) {
      Color valueColor = context.cvColors().textFirst;
      if (valueColors != null && index < valueColors.length) {
        valueColor = valueColors[index];
      }
      textSpans.add(
        TextSpan(
          text: values[index],
          style: defaultValueStyle(context: context).copyWith(
            color: valueColor,
          ),
        ),
      );
    }
    childrens.add(
      RichText(
        textAlign: TextAlign.right,
        text: TextSpan(children: textSpans),
      ),
    );
  }
  if (copyOnTap != null) {
    childrens.addAll([
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 8),
        child: InkWell(
          onTap: copyOnTap,
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxUserCopyIcon, noDark: true),
            colorFilter: ColorFilter.mode(context.cvColors().textThird, BlendMode.srcATop),
          ),
        ),
      ),
    ]);
  }
  if (infoOnTap != null) {
    childrens.addAll([
      const SizedBox(
        width: 4.5,
      ),
      InkWell(
        onTap: infoOnTap,
        child: SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxIconsQuestion, noDark: true),
          width: imageSize,
          height: imageSize,
          colorFilter: ColorFilter.mode(context.cvColors().textThird, BlendMode.srcATop),
        ),
      )
    ]);
  }
  return Container(
    height: 34,
    padding: const EdgeInsets.only(left: 0, right: 0),
    alignment: Alignment.center,
    // decoration: BoxDecoration(
    //   color: context.cvColors().bgFirst,
    //   borderRadius: BorderRadius.circular(4),
    //   border: Border.all(
    //     color: context.cvColors().bgStrokePrimaryLine,
    //     width: 1.0,
    //   ),
    // ),
    child: Row(
      children: childrens,
    ),
  );
}

TextStyle defaultValueStyle({
  required BuildContext context,
}) {
  return context.font14().copyWith(
        color: context.cvColors().textFirst,
        fontWeight: FontWeight.w500,
        height: 1,
      );
}

TextStyle defaultTitleStyle({
  required BuildContext context,
}) {
  return context.font13().copyWith(
        color: context.cvColors().textSecond,
        fontWeight: FontWeight.w400,
        height: 18 / 13,
      );
}

// 分割线
Widget spaceLineView({required BuildContext context, double height = 5}) {
  return Container(
    height: height,
    color: context.cvColors().divideFirstLine,
  );
}

//
Widget cellSpace({double height = 10}) {
  return SizedBox(
    height: height,
  );
}

Widget cellTitleValue({
  required BuildContext context,
  required String title,
  required String value,
  bool showUnderLine = false,
  String? alertContent,
}) {
  return Row(
    children: [
      showUnderLine
          ? MSXCommonUnderLineText(
              text: title,
              textStyle: defaultTitleStyle(context: context),
              alertContent: alertContent)
          : Text(
              title,
              textAlign: TextAlign.left,
              style: defaultTitleStyle(context: context),
            ),
      const Expanded(child: SizedBox()),
      Text(
        value,
        textAlign: TextAlign.right,
        style: defaultValueStyle(context: context),
      ),
    ],
  );
}

// 限价/开多
Widget historyTypeSideText({
  required BuildContext context,
  required String type,
  required String side,
  required Color color,
}) {
  return Row(
    children: [
      if (type.isNotEmpty)
        Container(
          decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          alignment: Alignment.center,
          child: Text(
            type,
            textAlign: TextAlign.left,
            style: context.cvColors().textFirst.s10W500,
          ),
        ),
      Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
        ),
        margin: const EdgeInsets.only(left: 4),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        alignment: Alignment.center,
        child: Text(
          side,
          style: color.s10W500,
        ),
      ),
    ],
  );
}

// 限价/开多
Widget historySymbolText({
  required BuildContext context,
  required String title,
}) {
  return Container(
    height: 15,
    alignment: Alignment.bottomLeft,
    child: Text(title,
        style: context.h7().copyWith(
              color: context.cvColors().textFirst,
              height: 1,
            ),
        strutStyle: const StrutStyle(
          forceStrutHeight: true,
        )),
  );
}

// 合约委托价格：普通、模拟和 RWA 合约共用数字与图标的点击区域，保留原图标间距。
Widget modifyOrderPrice({
  required BuildContext context,
  required Widget price,
  required GestureTapCallback onTap,
  required bool visible,
}) {
  return MSXOrderPriceEdit(
    onTap: visible ? onTap : null,
    price: price,
    editIcon: Container(
      margin: const EdgeInsets.only(top: 8, left: 2),
      width: 16,
      height: 16,
      child: SvgPicture.asset(
        MsximageAsset.assetSvgMsxFuturesModify,
        width: 16,
        height: 16,
        colorFilter: ColorFilter.mode(
            context.cvColors().textThird, BlendMode.srcATop),
      ),
    ),
  );
}
