import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXCheckbox extends StatelessWidget {
  ///
  final bool value;

  //
  final ValueChanged<bool?>? onChanged;

  //
  final String? title;

  //
  final TextStyle? textStyle;

  // 复选框的宽高
  final double size;

  final bool noWithText;

  const MSXCheckbox(
      {super.key,
      required this.value,
      this.onChanged,
      this.title,
      this.textStyle,
      this.size = 16,
      this.noWithText = false});

  @override
  Widget build(BuildContext context) {
    final uncheckedColor = textStyle?.color ?? context.cvColors().blackWhiteA60;
    return InkWell(
      onTap: () {
        onChanged?.call(!value);
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 5.0, bottom: 5.0),
        child: Stack(
          children: [
            Positioned(
                child: SvgPicture.asset(
              value
                  ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                  : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
              width: size,
              height: size,
              colorFilter: ColorFilter.mode(
                  value ? context.cvColors().textFirst : uncheckedColor,
                  BlendMode.srcATop),
            )),
            Padding(
              padding: const EdgeInsets.only(left: 22),
              child: Text(
                title ?? '',
                style: textStyle?.copyWith(height: size / 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MSXCheckboxRound extends StatelessWidget {
  ///
  final bool value;

  //
  final ValueChanged<bool?>? onChanged;

  //
  final String? title;

  //
  final TextStyle? textStyle;

  // 复选框的宽高
  final double size;

  final bool noWithText;

  const MSXCheckboxRound(
      {super.key,
      required this.value,
      this.onChanged,
      this.title,
      this.textStyle,
      this.size = 16,
      this.noWithText = false});

  @override
  Widget build(BuildContext context) {
    final uncheckedColor = textStyle?.color ?? context.cvColors().blackWhiteA60;
    return InkWell(
      onTap: () {
        onChanged?.call(!value);
      },
      child: Row(
        children: [
          SvgPicture.asset(
            value
                ? MsximageAsset.assetSvgMsxIconsSelectIcon
                : MsximageAsset.assetSvgMsxIconsUnselectIcon,
            width: size,
            height: size,
            colorFilter: ColorFilter.mode(
                value ? context.cvColors().textFirst : uncheckedColor,
                BlendMode.srcATop),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              title ?? '',
              style: textStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class MSXCheckboxView extends StatelessWidget {
  ///
  final bool value;

  //
  final ValueChanged<bool?>? onChanged;

  //
  final String? title;

  // 复选框的宽高
  final double size;

  //
  final TextStyle? textStyle;

  /// top
  final double paddingTop;

  // 如果发现cb和标题无法对齐，给padding，临时解决方法
  final double paddingHeight;

  final String? cbCheckIcon;
  final String? cbUncheckIcon;

  // 居中
  final bool? isCenter;

  // 是否可以点击(默认可以点击)，如果是不可点击，就只置灰状态
  final bool? isClickable;

  final bool noWithTextColor;

  final Color? iconColor;

  final bool? isAutoSize;
  final bool titleFlexible;

  const MSXCheckboxView({
    super.key,
    required this.value,
    this.onChanged,
    this.title,
    this.size = 14,
    this.textStyle,
    this.paddingHeight = 0,
    this.paddingTop = 8,
    this.cbCheckIcon,
    this.cbUncheckIcon,
    this.isCenter = false,
    this.noWithTextColor = false,
    this.iconColor,
    this.isClickable = true,
    this.isAutoSize = false,
    this.titleFlexible = false,
  });

  @override
  Widget build(BuildContext context) {
    Color textColor = context.cvColors().blackWhiteA60;
    if (isClickable == false) {
      textColor = context.cvColors().textIconCommonQuaternary;
    }
    return InkWell(
      onTap: isClickable == true
          ? () {
              onChanged?.call(!value);
            }
          : null,
      child: Container(
        padding: EdgeInsets.only(top: paddingTop),
        alignment: isCenter == true ? Alignment.topCenter : Alignment.topLeft,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: isCenter == true ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Padding(
              padding: EdgeInsets.only(top: paddingHeight),
              child: _getIconWidget(context),
            ),
            isAutoSize == true
                ? Expanded(
                    child: Container(
                    margin: const EdgeInsets.only(left: 4, right: 4),
                    alignment: Alignment.centerLeft,
                    child: AutoSizeText(
                        maxLines: 1,
                        title ?? '',
                        minFontSize: 8,
                        style: textStyle ??
                            context.font12().copyWith(
                                color: textColor, fontWeight: FontWeight.w400),
                        strutStyle: const StrutStyle(
                          height: 1.2,
                          forceStrutHeight: true,
                        )),
                  ))
                : titleFlexible
                    ? Flexible(
                        child: Container(
                          margin: const EdgeInsets.only(left: 4),
                          alignment: Alignment.centerLeft,
                          child: Text(title ?? '',
                              style: textStyle ??
                                  context.font12().copyWith(
                                      color: textColor,
                                      fontWeight: FontWeight.w400),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              strutStyle: const StrutStyle(
                                height: 1.2,
                                forceStrutHeight: true,
                              )),
                        ),
                      )
                    : Container(
                        margin: const EdgeInsets.only(left: 4),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title ?? '',
                          style: textStyle ??
                              context.font12().copyWith(
                                  color: textColor,
                                  fontWeight: FontWeight.w400),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          strutStyle: const StrutStyle(
                            height: 1.2,
                            forceStrutHeight: true,
                          ),
                        ),
                      ),
          ],
        ),
      ),
    );
  }

  Widget _getIconWidget(BuildContext context) {
    String checkedIcon = MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon;
    Color checkedColor = context.cvColors().main;
    // Color uncheckedColor = textStyle?.color ?? context.cvColors().blackWhiteA60;
    Color uncheckedColor = context.cvColors().iconFillColor;
    if (isClickable == false) {
      checkedIcon = MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon;
      // checkedColor = context.cvColors().mainA40;
    }
    return SvgPicture.asset(
      context.asset(
          value
              ? cbCheckIcon ?? checkedIcon
              : cbUncheckIcon ?? MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
          noDark: true),
      width: size,
      height: size,
      // colorFilter: noWithTextColor
      //     ? null
      //     : ColorFilter.mode(value ? context.cvColors().main : uncheckedColor,
      //         BlendMode.srcIn),
      colorFilter: noWithTextColor
          ? null
          : ColorFilter.mode(
              iconColor ??
                  (value
                      ? context.cvColors().textFirst
                      : context.cvColors().borderStrong),
              BlendMode.srcIn),
    );
  }
}

/// 复选框和标题分别点击的
class MSXCheckboxUnderlineView extends StatelessWidget {
  ///
  final bool value;

  //
  final String title;

  //
  final ValueChanged<bool?>? onChanged;

  //
  final Function()? onTitleTap;

  // 复选框的宽高
  final double size;

  //
  final TextStyle? textStyle;

  /// 复选框颜色
  final Color? iconColor;

  const MSXCheckboxUnderlineView({
    super.key,
    required this.value,
    required this.title,
    this.onChanged,
    this.onTitleTap,
    this.size = 16,
    this.iconColor,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    Color borderSideColor = textStyle?.color ?? context.cvColors().textThird;
    return Container(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            onTap: () {
              onChanged?.call(!value);
            },
            child: SizedBox(
                width: size,
                height: size,
                child: SvgPicture.asset(
                  context.asset(
                      value
                          ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                          : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
                      noDark: true),
                  width: size,
                  height: size,
                  colorFilter: ColorFilter.mode(
                      iconColor ??
                          (value
                              ? context.cvColors().textFirst
                              : context.cvColors().borderStrong),
                      BlendMode.srcATop),
                )),
          ),
          InkWell(
            onTap: () {
              onTitleTap!();
            },
            child: Container(
              margin: const EdgeInsets.only(left: 5),
              alignment: Alignment.centerLeft,
              child: Container(
                decoration: BoxDecoration(
                  border: RDottedLineBorder(
                    dottedLength: 3,
                    dottedSpace: 2,
                    bottom: BorderSide(
                      color: borderSideColor,
                    ),
                  ),
                ),
                child: Text(title,
                    style: textStyle ??
                        context.font12().copyWith(
                              height: 1,
                              color: context.cvColors().textThird,
                              fontWeight: FontWeight.w400,
                            ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 新分享逻辑中使用到的复选框
class MSXShareCheckbox extends StatelessWidget {
  // 是否选中
  final bool value;
  // 是否是单选
  final bool isSingle;

  //
  final ValueChanged<bool>? onChanged;

  //
  final String? title;

  //
  final TextStyle? textStyle;

  // 复选框的宽高
  final double size;

  // 复选框图标与内容距离
  final double iconPadding;

  final bool noWithText;

  const MSXShareCheckbox(
      {super.key,
        required this.value,
        this.isSingle = false,
        this.onChanged,
        this.title,
        this.textStyle,
        this.size = 15,
        this.noWithText = false,
        this.iconPadding = 8});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        // 单选只有选中时才出触发回调，复选选中取消都会触发回调
        if(!isSingle||!value){
          onChanged?.call(!value);
        }
      },
      child: Row(
        children: [
          SvgPicture.asset(
            value
                ? MsximageAsset.assetSvgMsxIconsCommonCircleChecked
                : MsximageAsset.assetSvgMsxIconsCommonCircleUncheck,
            width: size,
            height: size,
          ),
          Padding(
            padding: EdgeInsets.only(left: iconPadding),
            child: Text(
              title ?? '',
              style: textStyle?.copyWith(height: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}
