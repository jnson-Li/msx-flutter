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

  final Color? unCheckedBoxColor;

  // 复选框的宽高
  final double size;

  final bool noWithText;

  /// 图标与文字间距，设计稿中 Size=12 时默认 4，Size=14 时默认 8
  final double gap;

  const MSXCheckbox(
      {super.key,
      required this.value,
      this.onChanged,
      this.title,
      this.textStyle,
      this.size = 16,
      this.noWithText = false,
      this.gap = 6, 
      this.unCheckedBoxColor
      });

  @override
  Widget build(BuildContext context) {
    final uncheckedColor = unCheckedBoxColor ?? textStyle?.color ?? context.cvColors().blackWhiteA60;
    return InkWell(
      onTap: () {
        onChanged?.call(!value);
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 5.0, bottom: 5.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              value
                  ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                  : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
              width: size,
              height: size,
              colorFilter: ColorFilter.mode(
                  value ? context.cvColors().textFirst : uncheckedColor,
                  BlendMode.srcATop),
            ),
            if (!noWithText)
              Padding(
                padding: EdgeInsets.only(left: gap),
                child: Text(
                  title ?? '',
                  style: textStyle,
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
    Color checkedColor = context.cvColors().textFirst;
    Color uncheckedColor = context.cvColors().borderStrong;

    // 禁用态：已选中颜色降级为 borderDefault；未选中同样用 borderDefault
    if (isClickable == false) {
      checkedColor = context.cvColors().borderDefault;
      uncheckedColor = context.cvColors().borderDefault;
    }

    final svgWidget = SvgPicture.asset(
      context.asset(
          value
              ? cbCheckIcon ?? checkedIcon
              : cbUncheckIcon ??
                  MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
          noDark: true),
      width: size,
      height: size,
      colorFilter: noWithTextColor
          ? null
          : ColorFilter.mode(
              iconColor ?? (value ? checkedColor : uncheckedColor),
              BlendMode.srcIn),
    );

    // 禁用且未选中时，方块内部填充 bgInput 背景色（设计稿 #F2F4F6）
    if (isClickable == false && !value) {
      return SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.cvColors().bgInput,
            borderRadius: BorderRadius.circular(1.5),
          ),
          child: svgWidget,
        ),
      );
    }
    return svgWidget;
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

  /// 可点击热区边长，大于 size 时图标保持原尺寸、热区向外扩大，便于点按
  final double hitArea;

  const MSXCheckboxUnderlineView({
    super.key,
    required this.value,
    required this.title,
    this.onChanged,
    this.onTitleTap,
    this.size = 16,
    this.iconColor,
    this.textStyle,
    this.hitArea = 32,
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
            // 用 hitArea 扩大点按热区：图标保持 size 尺寸居左，其余区域也可点击
            child: Container(
              width: hitArea,
              height: hitArea,
              alignment: Alignment.centerLeft,
              child: SvgPicture.asset(
                context.asset(
                    value
                        ? MsximageAsset
                            .assetSvgMsxIconsCommonSquareCheckedIcon
                        : MsximageAsset
                            .assetSvgMsxIconsCommonSquareUncheckedIcon,
                    noDark: true),
                width: size,
                height: size,
                colorFilter: ColorFilter.mode(
                    iconColor ??
                        (value
                            ? context.cvColors().textFirst
                            : context.cvColors().borderStrong),
                    BlendMode.srcATop),
              ),
            ),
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
        if (!isSingle || !value) {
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
