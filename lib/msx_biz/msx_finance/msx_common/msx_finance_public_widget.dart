import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';
import 'package:msx/generated/jc_assets.dart';

// 一行两个title的视图
Widget rowTwoTitleWidget({
  required BuildContext context,
  String? leftTitle,
  String? rightTitle,
  Widget? rightWidget,
  double? leftTitleWidth,
  TextStyle? leftTitleStyle,
  TextStyle? rightTitleStyle,
  GestureTapCallback? onTapTitle,
  GestureTapCallback? onTapValue,
  GestureTapCallback? onTapTitleInfo,
}) {
  Color leftTitleColor = context.cvColors().textFirst;
  if (leftTitleStyle != null) {
    leftTitleColor = leftTitleStyle.color ?? context.cvColors().textFirst;
  }
  late Widget rightTitleWidget = const SizedBox();
  if (rightWidget != null) {
    rightTitleWidget = rightWidget;
  } else if (rightTitle != null) {
    rightTitleWidget = InkWell(
      onTap: onTapValue,
      child: Text(rightTitle,
          style: rightTitleStyle ??
              context.h3().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
          strutStyle: const StrutStyle(
            forceStrutHeight: true,
          )),
    );
  }
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      leftTitle != null
          ? Row(
              children: [
                InkWell(
                  onTap: onTapTitle,
                  child: Container(
                    decoration: BoxDecoration(
                      border: onTapTitle != null
                          ? RDottedLineBorder(
                              dottedLength: 3,
                              dottedSpace: 2,
                              bottom: BorderSide(
                                color: leftTitleColor,
                              ),
                            )
                          : null,
                    ),
                    child: SizedBox(
                      width: leftTitleWidth,
                      child: Text(
                        leftTitle,
                        style: leftTitleStyle ??
                            context.h3().copyWith(
                                  color: leftTitleColor,
                                  fontWeight: FontWeight.w600,
                                  height: 1,
                                ),
                        strutStyle: const StrutStyle(
                          forceStrutHeight: true,
                        ),
                        maxLines: 2,
                      ),
                    ),
                  ),
                ),
                onTapTitleInfo != null
                    ? InkWell(
                        onTap: onTapTitleInfo,
                        child: Container(
                          margin: const EdgeInsets.only(left: 3),
                          child: getSvgPicture(
                            context: context,
                            imagePath: MsximageAsset.assetSvgMsxFinanceInfo,
                            size: 16,
                          ),
                        ),
                      )
                    : const SizedBox()
              ],
            )
          : const SizedBox(),
      rightTitleWidget,
    ],
  );
}

///
SvgPicture getSvgPicture({
  required BuildContext context,
  required String imagePath,
  required double size,
}) {
  // SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceFilter)),
  return SvgPicture.asset(
    context.asset(imagePath, noDark: false),
    width: size,
    height: size,
    // colorFilter: ColorFilter.mode(
    //     context.cvColors().blackWhiteA80,
    //     BlendMode.srcATop
    // ),
  );
}

SvgPicture getSvgPictureWH({
  required BuildContext context,
  required String imagePath,
  bool noDark = false,
  required double width,
  required double height,
}) {
  return SvgPicture.asset(
    context.asset(
      imagePath,
      noDark: noDark,
    ),
    width: width,
    height: height,
    // colorFilter: ColorFilter.mode(
    //     context.cvColors().blackWhiteA80,
    //     BlendMode.srcATop
    // ),
  );
}

Widget iconTitleWidget({
  required BuildContext context,
  required String title,
  required String path,
  required double left,
  Color? bgColor,
  EdgeInsetsGeometry? padding,
}) {
  return Container(
    alignment: Alignment.centerLeft,
    margin: EdgeInsets.only(left: left),
    padding: padding,
    height: 24,
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.only(bottom: 4, top: 4, left: 4),
          alignment: Alignment.center,
          // color: Colors.green,
          child: SvgPicture.asset(
            context.asset(path),
            width: 16,
            height: 16,
          ),
        ),
        const SizedBox(
          width: 4,
        ),
        Container(
          padding: const EdgeInsets.only(right: 4),
          child: Text(title,
              textAlign: TextAlign.center,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w400)),
        )
      ],
    ),
  );
}

TextStyle cellTitleStyle({required BuildContext context}) {
  return context.font14().copyWith(
        color: context.cvColors().textSecond,
        fontWeight: FontWeight.w400,
        height: 1,
      );
}

Widget cellTitleValueWidget({
  required BuildContext context,
  required String title,
  required String value,
  double top = 14,
}) {
  return Padding(
    padding: EdgeInsets.only(top: top),
    child: Row(
      children: [
        Expanded(
            child: Text(title,
                style: cellTitleStyle(context: context),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                ))),
        Text(value,
            style: context.h4().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w500,
                  height: 1,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            ))
      ],
    ),
  );
}

// 申购按钮
Widget subscribeBtnWidget({
  required BuildContext context,
  required bool isEnable,
  String? title,
  required GestureTapCallback? onTap,
  double? height,
  double? bottom,
}) {
  return InkWell(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      height: height ?? 32,
      margin: EdgeInsets.only(top: 16, bottom: bottom ?? 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isEnable ? context.cvColors().textFirst : context.cvColors().bgDisable,
        borderRadius: BorderRadius.circular(1006),
      ),
      child: Text(
          // "申购", 售罄 sell_out_s
          title ?? context.l10n().finance_subscribe,
          textAlign: TextAlign.center,
          style: context.font16().copyWith(
                // color: isEnable
                //     ? context.cvColors().white
                //     : context.cvColors().textBlackA40,
                color: isEnable ? context.cvColors().textInverseMain : context.cvColors().textDisable,
                fontWeight: FontWeight.w500,
                height: 1,
              ),
          strutStyle: const StrutStyle(
            forceStrutHeight: true,
          )),
    ),
  );
}

// Cell的左边标题右边倒计时
Widget leftTitleRightTimeWidget({
  required BuildContext context,
  required String title,
  required int seconds,
  double top = 0,
}) {
  List<int> dhmsList = MSXJCPledgeMineMath.second2DHMS(seconds);
  return Padding(
    padding: EdgeInsets.only(top: top),
    child: Row(
      children: [
        Expanded(
            child: Text(title,
                style: cellTitleStyle(context: context),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                ))),
        MSXJCCountdownWidget(values: dhmsList),
      ],
    ),
  );
}
