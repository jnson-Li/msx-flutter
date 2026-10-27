import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 形态，对应指南 Type
enum MSXTagType {
  /// 通用
  standard,

  /// Primary 实心底
  primary,

  /// 涨跌
  pd,

  /// 买卖
  trade,
}

/// 高度档：通用/买卖 16/20，Primary 14/16/20，涨跌 16/24/28
enum MSXTagSize {
  /// Primary 14
  xSmall,

  /// 16，默认
  small,

  /// 通用/Primary/买卖 20，涨跌 24
  medium,

  /// 涨跌 28
  large,
}

/// 通用 / 买卖色板，对应 Color
enum MSXTagColor {
  black,
  brand,
  red,
  green,
  orange,
  gray,
}

/// 字重，对应 Font Weight 400 / 500
enum MSXTagWeight {
  regular,
  medium,
}

/// 涨跌样式，对应 Type=涨跌
enum MSXTagPdStyle {
  /// 16 绿涨箭头
  greenUp,

  /// 16 红涨箭头
  redUp,

  /// 16 红跌箭头
  redDown,

  /// 16 绿跌箭头
  greenDown,

  /// 24/28 上涨报价
  rise,

  /// 24/28 下跌报价
  fall,
}

/// 由 Type / Size / Color 推导的几何与色板，供渲染与单测共用
class MSXTagVisual {
  const MSXTagVisual({
    required this.height,
    required this.fontSize,
    required this.radius,
    required this.horizontalPadding,
    required this.startPadding,
    required this.endPadding,
    required this.iconSize,
    required this.accessorySize,
    required this.iconGap,
    required this.coinSize,
    required this.coinOverlap,
    required this.coinBorder,
    required this.background,
    required this.foreground,
    required this.secondaryForeground,
  });

  final double height;
  final double fontSize;
  final double radius;
  final double horizontalPadding;
  final double startPadding;
  final double endPadding;
  final double iconSize;
  final double accessorySize;
  final double iconGap;
  final double coinSize;
  final double coinOverlap;
  final double coinBorder;
  final Color background;
  final Color foreground;
  final Color secondaryForeground;

  static const lineHeight = 1.3;
  static const dashLength = 2.0;
  static const dashSpacing = 2.0;
  static const groupGap16 = MSXUIConstants.spacing4;
  static const groupGap20 = MSXUIConstants.spacing8;
  static const labelGap = MSXUIConstants.spacing4;

  static const closeAsset = 'assets/images/icon/circle_filled_error.svg';
  static const infoAsset = 'assets/images/icon/circle_filled_info.svg';
  static const riseAsset = 'assets/images/icon/rise.svg';
  static const fallAsset = 'assets/images/icon/fall.svg';

  static double heightOf(MSXTagType type, MSXTagSize size) {
    if (type == MSXTagType.pd) {
      if (size == MSXTagSize.large) {
        return MSXUIConstants.px_28;
      }
      if (size == MSXTagSize.medium) {
        return MSXUIConstants.px_24;
      }
      return MSXUIConstants.px_16;
    }
    if (type == MSXTagType.primary && size == MSXTagSize.xSmall) {
      return MSXUIConstants.px_14;
    }
    if (size == MSXTagSize.medium || size == MSXTagSize.large) {
      return MSXUIConstants.px_20;
    }
    return MSXUIConstants.px_16;
  }

  static double radiusOf(MSXTagType type, double height) {
    if (type == MSXTagType.pd && height >= MSXUIConstants.px_28) {
      return MSXUIConstants.radius6;
    }
    if (type == MSXTagType.pd && height >= MSXUIConstants.px_24) {
      return MSXUIConstants.radius4;
    }
    return MSXUIConstants.radius2;
  }

  static double fontSizeOf(double height) {
    if (height >= MSXUIConstants.px_20) {
      return MSXUIConstants.textSize12;
    }
    return MSXUIConstants.textSize10;
  }

  static MSXTagVisual resolve({
    required MSXTagType type,
    required MSXTagSize size,
    required MSXTagColor color,
    required MSXTagPdStyle pdStyle,
    required bool enabled,
    required bool showPrefix,
    required bool showSuffix,
    required bool showCoin,
    required MSXColors colors,
  }) {
    final height = heightOf(type, size);
    final isPdIcon = type == MSXTagType.pd &&
        (pdStyle == MSXTagPdStyle.greenUp ||
            pdStyle == MSXTagPdStyle.redUp ||
            pdStyle == MSXTagPdStyle.redDown ||
            pdStyle == MSXTagPdStyle.greenDown);
    final palette = _palette(
      type: type,
      color: color,
      pdStyle: pdStyle,
      enabled: enabled,
      colors: colors,
    );

    // 左右内边距按形态收：涨跌小箭头 2，Primary 带图标一侧 2，币标条左侧 8
    var start = MSXUIConstants.px_4;
    var end = MSXUIConstants.px_4;
    if (type == MSXTagType.pd && isPdIcon) {
      start = MSXUIConstants.px_2;
      end = MSXUIConstants.px_2;
    } else if (type == MSXTagType.pd) {
      start = MSXUIConstants.px_8;
      end = MSXUIConstants.px_8;
    } else if (type == MSXTagType.primary && showCoin) {
      start = MSXUIConstants.px_8;
      end = MSXUIConstants.px_4;
    } else if (type == MSXTagType.primary && showPrefix) {
      start = MSXUIConstants.px_2;
      end = MSXUIConstants.px_4;
    } else if (type == MSXTagType.primary && showSuffix) {
      start = MSXUIConstants.px_4;
      end = MSXUIConstants.px_2;
    } else if (type == MSXTagType.primary && height <= MSXUIConstants.px_14) {
      start = MSXUIConstants.px_2;
      end = MSXUIConstants.px_2;
    }

    final accessory = height <= MSXUIConstants.px_16
        ? MSXUIConstants.px_10
        : MSXUIConstants.px_12;
    final coinSize = height <= MSXUIConstants.px_14
        ? MSXUIConstants.px_14
        : height <= MSXUIConstants.px_16
            ? MSXUIConstants.px_16
            : MSXUIConstants.px_20;

    return MSXTagVisual(
      height: height,
      fontSize: fontSizeOf(height),
      radius: radiusOf(type, height),
      horizontalPadding: MSXUIConstants.px_4,
      startPadding: start,
      endPadding: end,
      iconSize: MSXUIConstants.px_12,
      accessorySize: accessory,
      iconGap: type == MSXTagType.primary
          ? MSXUIConstants.spacing2
          : MSXUIConstants.spacing4,
      coinSize: coinSize,
      coinOverlap: coinSize >= MSXUIConstants.px_20
          ? MSXUIConstants.px_2
          : MSXUIConstants.px_3,
      coinBorder: coinSize >= MSXUIConstants.px_20
          ? 1.875
          : coinSize >= MSXUIConstants.px_16
              ? 1.5
              : 1.313,
      background: palette[0],
      foreground: palette[1],
      secondaryForeground: palette[2],
    );
  }

  static List<Color> _palette({
    required MSXTagType type,
    required MSXTagColor color,
    required MSXTagPdStyle pdStyle,
    required bool enabled,
    required MSXColors colors,
  }) {
    if (!enabled) {
      return [colors.bgGray, colors.textSecond, colors.textSecond];
    }
    if (type == MSXTagType.primary) {
      return [colors.primary, colors.colorBlack, colors.colorBlack];
    }
    if (type == MSXTagType.pd) {
      final up = pdStyle == MSXTagPdStyle.greenUp ||
          pdStyle == MSXTagPdStyle.greenDown ||
          pdStyle == MSXTagPdStyle.rise;
      if (pdStyle == MSXTagPdStyle.rise || pdStyle == MSXTagPdStyle.fall) {
        return [
          colors.bgGray,
          colors.textFirst,
          up ? colors.tradeBuy : colors.tradeSell,
        ];
      }
      return [
        up ? colors.tradeBuy : colors.tradeSell,
        colors.colorWhite,
        colors.colorWhite,
      ];
    }
    if (type == MSXTagType.trade) {
      if (color == MSXTagColor.green) {
        return [colors.bgGreen, colors.tradeBuy, colors.tradeBuy];
      }
      return [colors.bgRed, colors.tradeSell, colors.tradeSell];
    }
    switch (color) {
      case MSXTagColor.brand:
        return [colors.bgBrand, colors.textBrand, colors.textBrand];
      case MSXTagColor.red:
        return [colors.bgRed, colors.textError, colors.textError];
      case MSXTagColor.green:
        return [colors.bgGreen, colors.textSuccess, colors.textSuccess];
      case MSXTagColor.orange:
        return [colors.bgOrange, colors.textWarning, colors.textWarning];
      case MSXTagColor.gray:
        return [colors.bgGray, colors.textSecond, colors.textSecond];
      case MSXTagColor.black:
        return [colors.bgGray, colors.textFirst, colors.textFirst];
    }
  }
}

/// 设计系统 Tag 标签，还原 Figma 通用 / Primary / 涨跌 / 买卖
///
/// 默认 Type=通用、Size=16、Color=Black、Weight=400。
/// 文案、币标、前缀后缀全部由调用方传入，组件不内置业务数据。
class MSXTag extends StatelessWidget {
  const MSXTag({
    super.key,
    this.type = MSXTagType.standard,
    this.size = MSXTagSize.small,
    this.color = MSXTagColor.black,
    this.weight = MSXTagWeight.regular,
    this.pdStyle = MSXTagPdStyle.rise,
    this.label,
    this.secondaryLabel,
    this.prefix,
    this.suffix,
    this.coinUrl,
    this.showClose = false,
    this.showInfo = false,
    this.showDash = false,
    this.enabled = true,
    this.onTap,
    this.onClose,
    this.onInfo,
  });

  /// 对应 Type
  final MSXTagType type;

  /// 对应 Size
  final MSXTagSize size;

  /// 通用 / 买卖色板
  final MSXTagColor color;

  /// 对应 Font Weight
  final MSXTagWeight weight;

  /// 涨跌箭头或报价方向
  final MSXTagPdStyle pdStyle;

  /// 主文案；空则不展示
  final String? label;

  /// 涨跌右侧涨跌幅，空则不展示
  final String? secondaryLabel;

  /// 左侧自定义图标，尺寸由组件约束
  final Widget? prefix;

  /// 右侧自定义图标
  final Widget? suffix;

  /// Primary 重叠币标，网络或本地路径
  final String? coinUrl;

  /// 右侧关闭，热区仅图标
  final bool showClose;

  /// 右侧说明
  final bool showInfo;

  /// 文案底部虚线
  final bool showDash;

  /// false 时走 Gray 色板并忽略点击
  final bool enabled;

  /// 整颗标签热区；有关闭时不生效
  final VoidCallback? onTap;

  /// 关闭图标热区
  final VoidCallback? onClose;

  /// 说明图标热区
  final VoidCallback? onInfo;

  static const rootKey = Key('msx_tag');
  static const labelKey = Key('msx_tag_label');
  static const secondaryLabelKey = Key('msx_tag_secondary_label');
  static const prefixKey = Key('msx_tag_prefix');
  static const suffixKey = Key('msx_tag_suffix');
  static const closeKey = Key('msx_tag_close');
  static const infoKey = Key('msx_tag_info');
  static const dashKey = Key('msx_tag_dash');
  static const coinKey = Key('msx_tag_coin');
  static const pdIconKey = Key('msx_tag_pd_icon');

  bool get _hasLabel => label != null && label!.isNotEmpty;

  bool get _hasSecondary =>
      secondaryLabel != null && secondaryLabel!.isNotEmpty;

  bool get _hasCoin =>
      type == MSXTagType.primary && coinUrl != null && coinUrl!.isNotEmpty;

  bool get _isPdIcon {
    return type == MSXTagType.pd &&
        (pdStyle == MSXTagPdStyle.greenUp ||
            pdStyle == MSXTagPdStyle.redUp ||
            pdStyle == MSXTagPdStyle.redDown ||
            pdStyle == MSXTagPdStyle.greenDown);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXTagVisual.resolve(
      type: type,
      size: size,
      color: color,
      pdStyle: pdStyle,
      enabled: enabled,
      showPrefix: prefix != null,
      showSuffix: suffix != null || showClose || showInfo,
      showCoin: _hasCoin,
      colors: colors,
    );

    Widget tag;
    if (_isPdIcon) {
      tag = _pdIcon(visual);
    } else if (type == MSXTagType.pd) {
      tag = _pdQuote(visual);
    } else if (_hasCoin) {
      tag = _primaryCoin(visual, colors);
    } else {
      tag = _plain(visual);
    }

    // 有关闭时热区只在关闭图标上；禁用时整颗不响应
    if (enabled && onTap != null && !showClose) {
      tag = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: tag,
      );
    }

    return UnconstrainedBox(
      key: rootKey,
      child: tag,
    );
  }

  Widget _plain(MSXTagVisual visual) {
    final gap = showClose ? MSXUIConstants.spacing2 : visual.iconGap;
    return Container(
      height: visual.height,
      padding: EdgeInsets.only(
        left: visual.startPadding,
        right: visual.endPadding,
      ),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(visual.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _spaced([
          if (prefix != null) _box(prefixKey, visual.iconSize, prefix!),
          if (_hasLabel) _label(visual, visual.foreground, label!, labelKey),
          if (suffix != null) _box(suffixKey, visual.iconSize, suffix!),
          if (showInfo)
            _assetIcon(
              infoKey,
              MSXTagVisual.infoAsset,
              visual.accessorySize,
              visual.foreground,
              enabled ? onInfo : null,
            ),
          if (showClose)
            _assetIcon(
              closeKey,
              MSXTagVisual.closeAsset,
              visual.accessorySize,
              visual.foreground,
              enabled ? onClose : null,
            ),
        ], gap),
      ),
    );
  }

  Widget _pdIcon(MSXTagVisual visual) {
    final up =
        pdStyle == MSXTagPdStyle.greenUp || pdStyle == MSXTagPdStyle.redUp;
    return Container(
      width: visual.height,
      height: visual.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(visual.radius),
      ),
      child: _assetIcon(
        pdIconKey,
        up ? MSXTagVisual.riseAsset : MSXTagVisual.fallAsset,
        visual.iconSize,
        visual.foreground,
        null,
      ),
    );
  }

  Widget _pdQuote(MSXTagVisual visual) {
    return Container(
      height: visual.height,
      padding: EdgeInsets.only(
        left: visual.startPadding,
        right: visual.endPadding,
      ),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(visual.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _spaced([
          if (_hasLabel)
            _label(
              visual,
              visual.foreground,
              label!,
              labelKey,
              medium: false,
            ),
          if (_hasSecondary)
            _label(
              visual,
              visual.secondaryForeground,
              secondaryLabel!,
              secondaryLabelKey,
              medium: true,
            ),
        ], MSXUIConstants.spacing4),
      ),
    );
  }

  /// Primary 币标：圆形压在色条左缘，重叠 2/3，色条只保留右侧圆角
  Widget _primaryCoin(MSXTagVisual visual, MSXColors colors) {
    final bar = Container(
      height: visual.height <= MSXUIConstants.px_16
          ? MSXUIConstants.px_14
          : MSXUIConstants.px_16,
      padding: EdgeInsets.only(
        left: visual.startPadding,
        right: visual.endPadding,
      ),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(MSXUIConstants.radius2),
          bottomRight: Radius.circular(MSXUIConstants.radius2),
        ),
      ),
      alignment: Alignment.center,
      child: _hasLabel
          ? _label(visual, visual.foreground, label!, labelKey)
          : const SizedBox.shrink(),
    );
    return SizedBox(
      height: visual.coinSize,
      child: Stack(
        alignment: Alignment.centerLeft,
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding:
                EdgeInsets.only(left: visual.coinSize - visual.coinOverlap),
            child: bar,
          ),
          _coin(visual, colors.colorWhite),
        ],
      ),
    );
  }

  Widget _coin(MSXTagVisual visual, Color borderColor) {
    final url = coinUrl!;
    final image = url.startsWith('http')
        ? CachedNetworkImage(
            imageUrl: url,
            cacheKey: url,
            width: visual.coinSize,
            height: visual.coinSize,
            fit: BoxFit.cover,
          )
        : Image.asset(
            url,
            width: visual.coinSize,
            height: visual.coinSize,
            fit: BoxFit.cover,
          );
    return Container(
      key: coinKey,
      width: visual.coinSize,
      height: visual.coinSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor,
          width: visual.coinBorder,
        ),
      ),
      child: ClipOval(child: image),
    );
  }

  Widget _label(
    MSXTagVisual visual,
    Color color,
    String text,
    Key key, {
    bool? medium,
  }) {
    final useMedium =
        medium ?? (type == MSXTagType.primary || weight == MSXTagWeight.medium);
    final style = (useMedium
            ? (visual.fontSize >= MSXUIConstants.textSize12
                ? color.s12W500
                : color.s10W500)
            : (visual.fontSize >= MSXUIConstants.textSize12
                ? color.s12W400
                : color.s10W400))
        .copyWith(height: MSXTagVisual.lineHeight);
    final child = Text(
      text,
      key: key,
      maxLines: 1,
      softWrap: false,
      style: style,
    );
    if (!showDash || type != MSXTagType.standard) {
      return child;
    }
    return CustomPaint(
      key: dashKey,
      painter: _MSXTagDashPainter(color),
      child: child,
    );
  }

  Widget _box(Key key, double size, Widget child) {
    return SizedBox(
      key: key,
      width: size,
      height: size,
      child: child,
    );
  }

  Widget _assetIcon(
    Key key,
    String asset,
    double size,
    Color color,
    VoidCallback? onTap,
  ) {
    Widget icon = SvgPicture.asset(
      asset,
      key: key,
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
    if (onTap != null) {
      icon = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: icon,
      );
    }
    return SizedBox(width: size, height: size, child: icon);
  }
}

List<Widget> _spaced(List<Widget> items, double gap) {
  if (items.length <= 1) {
    return items;
  }
  final out = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    if (i > 0) {
      out.add(SizedBox(width: gap));
    }
    out.add(items[i]);
  }
  return out;
}

/// 贴文字底部绘制 2px 虚线，对齐设计稿 Dash
class _MSXTagDashPainter extends CustomPainter {
  const _MSXTagDashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var startX = 0.0;
    final y = size.height - 1;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, y),
        Offset(startX + MSXTagVisual.dashLength, y),
        paint,
      );
      startX += MSXTagVisual.dashLength + MSXTagVisual.dashSpacing;
    }
  }

  @override
  bool shouldRepaint(covariant _MSXTagDashPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
