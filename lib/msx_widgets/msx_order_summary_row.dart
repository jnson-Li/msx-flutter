import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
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
