import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_avatar.dart';
import 'package:msx/msx_widgets/msx_countdown.dart';

/// 字阶，对应设计稿 Size=10 / 12 / 14
enum MSXDescriptionSize {
  /// 10px，交易 K 线，无图标
  xSmall,

  /// 12px
  small,

  /// 14px
  medium,
}

/// 排布，对应指南 Position 与组件 Layout
enum MSXDescriptionLayout {
  /// Left-right
  leftRight,

  /// 仅左侧
  left,

  /// 仅右侧
  right,

  /// Up / Subtext
  up,
}

/// 由 Size 推导的字号、图标与标签几何，供渲染与单测共用
class MSXDescriptionVisual {
  const MSXDescriptionVisual({
    required this.size,
    required this.fontSize,
    required this.leftInfoSize,
    required this.leftIconSize,
    required this.rightInfoSize,
    required this.rightIconSize,
    required this.arrowSize,
    required this.coinSize,
    required this.avatarSize,
    required this.tagFontSize,
    required this.tagHeight,
    required this.tagVerticalPadding,
    required this.allowsDecorations,
    required this.allowsAvatar,
    required this.rightMedium,
  });

  final MSXDescriptionSize size;
  final double fontSize;
  final double leftInfoSize;
  final double leftIconSize;
  final double rightInfoSize;
  final double rightIconSize;
  final double arrowSize;
  final double coinSize;
  final double avatarSize;
  final double tagFontSize;
  final double tagHeight;
  final double tagVerticalPadding;
  final bool allowsDecorations;
  final bool allowsAvatar;
  final bool rightMedium;

  static const gap = MSXUIConstants.spacing4;
  static const countdownGap = MSXUIConstants.spacing8;
  static const lineHeight = 1.3;
  static const tagRadius = MSXUIConstants.radius2;
  static const tagHorizontalPadding = MSXUIConstants.px_4;
  static const dashLength = 2.0;
  static const dashSpacing = 2.0;
  static const xSmallWidth = MSXUIConstants.px_160;

  static const couponAsset = 'assets/images/icon/coupon.svg';
  static const copyAsset = 'assets/images/icon/copy.svg';
  static const infoAsset = 'assets/images/icon/circle_filled_info.svg';
  static const arrowAsset = 'assets/images/icon/chevron_right.svg';
  static const giftAsset = 'assets/images/icon/gift_2.svg';

  static MSXDescriptionVisual resolve(MSXDescriptionSize size) {
    if (size == MSXDescriptionSize.xSmall) {
      return const MSXDescriptionVisual(
        size: MSXDescriptionSize.xSmall,
        fontSize: MSXUIConstants.textSize10,
        leftInfoSize: 0,
        leftIconSize: 0,
        rightInfoSize: 0,
        rightIconSize: 0,
        arrowSize: 0,
        coinSize: 0,
        avatarSize: 0,
        tagFontSize: 0,
        tagHeight: 0,
        tagVerticalPadding: 0,
        allowsDecorations: false,
        allowsAvatar: false,
        rightMedium: false,
      );
    }
    if (size == MSXDescriptionSize.small) {
      return const MSXDescriptionVisual(
        size: MSXDescriptionSize.small,
        fontSize: MSXUIConstants.textSize12,
        leftInfoSize: MSXUIConstants.px_14,
        leftIconSize: MSXUIConstants.px_16,
        rightInfoSize: MSXUIConstants.px_12,
        rightIconSize: MSXUIConstants.px_12,
        arrowSize: MSXUIConstants.px_14,
        coinSize: MSXUIConstants.px_16,
        avatarSize: 0,
        tagFontSize: MSXUIConstants.textSize10,
        tagHeight: MSXUIConstants.px_16,
        tagVerticalPadding: MSXUIConstants.px_1_5,
        allowsDecorations: true,
        allowsAvatar: false,
        rightMedium: true,
      );
    }
    return const MSXDescriptionVisual(
      size: MSXDescriptionSize.medium,
      fontSize: MSXUIConstants.textSize14,
      leftInfoSize: MSXUIConstants.px_14,
      leftIconSize: MSXUIConstants.px_16,
      rightInfoSize: MSXUIConstants.px_12,
      rightIconSize: MSXUIConstants.px_16,
      arrowSize: MSXUIConstants.px_14,
      coinSize: MSXUIConstants.px_20,
      avatarSize: MSXUIConstants.px_20,
      tagFontSize: MSXUIConstants.textSize12,
      tagHeight: 0,
      tagVerticalPadding: MSXUIConstants.px_2,
      allowsDecorations: true,
      allowsAvatar: true,
      rightMedium: true,
    );
  }

  TextStyle leftStyle(MSXColors colors) {
    switch (size) {
      case MSXDescriptionSize.xSmall:
        return colors.textSecond.s10W400.copyWith(height: lineHeight);
      case MSXDescriptionSize.small:
        return colors.textSecond.s12W400.copyWith(height: lineHeight);
      case MSXDescriptionSize.medium:
        return colors.textSecond.s14W400.copyWith(height: lineHeight);
    }
  }

  TextStyle rightStyle(MSXColors colors) {
    switch (size) {
      case MSXDescriptionSize.xSmall:
        return colors.textFirst.s10W400.copyWith(height: lineHeight);
      case MSXDescriptionSize.small:
        return colors.textFirst.s12W500.copyWith(height: lineHeight);
      case MSXDescriptionSize.medium:
        return colors.textFirst.s14W500.copyWith(height: lineHeight);
    }
  }

  TextStyle tagStyle(MSXColors colors) {
    if (tagFontSize == MSXUIConstants.textSize10) {
      return colors.colorBlack.s10W500.copyWith(height: lineHeight);
    }
    return colors.colorBlack.s12W500.copyWith(height: lineHeight);
  }
}

/// 左侧文案，对应 Description/Left：可选 prefix / info / suffix / 虚线
class MSXDescriptionLeft extends StatelessWidget {
  const MSXDescriptionLeft({
    super.key,
    required this.text,
    this.size = MSXDescriptionSize.medium,
    this.info = true,
    this.prefix = false,
    this.suffix = false,
    this.underline = false,
    this.prefixAsset,
    this.suffixAsset,
    this.onInfoTap,
    this.onPrefixTap,
    this.onSuffixTap,
  });

  final String text;
  final MSXDescriptionSize size;
  final bool info;
  final bool prefix;
  final bool suffix;
  final bool underline;
  final String? prefixAsset;
  final String? suffixAsset;
  final VoidCallback? onInfoTap;
  final VoidCallback? onPrefixTap;
  final VoidCallback? onSuffixTap;

  static const rootKey = Key('msx_description_left');
  static const textKey = Key('msx_description_left_text');
  static const infoKey = Key('msx_description_left_info');
  static const prefixKey = Key('msx_description_left_prefix');
  static const suffixKey = Key('msx_description_left_suffix');
  static const underlineKey = Key('msx_description_left_underline');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXDescriptionVisual.resolve(size);
    final showDecorations = visual.allowsDecorations;
    final showInfo = showDecorations && info && !underline;
    final showPrefix = showDecorations && prefix;
    final showSuffix = showDecorations && suffix;
    final style = visual.leftStyle(colors);

    // 左侧簇：16 prefix + 文案（可虚线）+ info + 16 suffix，间距 4
    return Row(
      key: rootKey,
      mainAxisSize: MainAxisSize.min,
      children: _spaced([
        if (showPrefix)
          _MSXDescriptionIcon(
            key: prefixKey,
            asset: _assetOr(prefixAsset, MSXDescriptionVisual.couponAsset),
            size: visual.leftIconSize,
            color: colors.textFirst,
            onTap: onPrefixTap,
          ),
        Flexible(
          fit: FlexFit.loose,
          child: _buildLabel(style, colors),
        ),
        if (showInfo)
          _MSXDescriptionIcon(
            key: infoKey,
            asset: MSXDescriptionVisual.infoAsset,
            size: visual.leftInfoSize,
            color: colors.textSecond,
            onTap: onInfoTap,
          ),
        if (showSuffix)
          _MSXDescriptionIcon(
            key: suffixKey,
            asset: _assetOr(suffixAsset, MSXDescriptionVisual.copyAsset),
            size: visual.leftIconSize,
            color: colors.textFirst,
            onTap: onSuffixTap,
          ),
      ], MSXDescriptionVisual.gap),
    );
  }

  Widget _buildLabel(TextStyle style, MSXColors colors) {
    final label = Text(
      text,
      key: textKey,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (!underline) {
      return label;
    }
    return CustomPaint(
      key: underlineKey,
      painter: _MSXDescriptionDashPainter(style.color ?? colors.textSecond),
      child: label,
    );
  }
}

/// 右侧内容，对应 Description/Right：Tag / 币种 / 头像 / 倒计时 / 箭头
class MSXDescriptionRight extends StatelessWidget {
  const MSXDescriptionRight({
    super.key,
    this.text,
    this.size = MSXDescriptionSize.medium,
    this.arrow = true,
    this.info = false,
    this.prefix = false,
    this.suffix = false,
    this.avatar = false,
    this.avatarUrl,
    this.coin = false,
    this.coinAsset,
    this.prefixTag,
    this.suffixTag,
    this.countdown = false,
    this.countdownRemaining,
    this.countdownEndTime,
    this.countdownAutoTick = true,
    this.onCountdownFinished,
    this.prefixAsset,
    this.suffixAsset,
    this.onInfoTap,
    this.onPrefixTap,
    this.onSuffixTap,
    this.onArrowTap,
    this.onPrefixTagTap,
    this.onSuffixTagTap,
  })  : assert(
          !coin || (coinAsset != null && coinAsset != ''),
          'coin 为 true 时必须传入 coinAsset',
        ),
        assert(
          !countdown || countdownRemaining != null || countdownEndTime != null,
          'countdown 为 true 时必须传入 countdownRemaining 或 countdownEndTime',
        );

  final String? text;
  final MSXDescriptionSize size;
  final bool arrow;
  final bool info;
  final bool prefix;
  final bool suffix;
  final bool avatar;
  final String? avatarUrl;
  final bool coin;
  final String? coinAsset;
  final String? prefixTag;
  final String? suffixTag;
  final bool countdown;
  final Duration? countdownRemaining;
  final DateTime? countdownEndTime;
  final bool countdownAutoTick;
  final VoidCallback? onCountdownFinished;
  final String? prefixAsset;
  final String? suffixAsset;
  final VoidCallback? onInfoTap;
  final VoidCallback? onPrefixTap;
  final VoidCallback? onSuffixTap;
  final VoidCallback? onArrowTap;
  final VoidCallback? onPrefixTagTap;
  final VoidCallback? onSuffixTagTap;

  static const rootKey = Key('msx_description_right');
  static const textKey = Key('msx_description_right_text');
  static const infoKey = Key('msx_description_right_info');
  static const prefixKey = Key('msx_description_right_prefix');
  static const suffixKey = Key('msx_description_right_suffix');
  static const arrowKey = Key('msx_description_right_arrow');
  static const avatarKey = Key('msx_description_right_avatar');
  static const coinKey = Key('msx_description_right_coin');
  static const prefixTagKey = Key('msx_description_right_prefix_tag');
  static const suffixTagKey = Key('msx_description_right_suffix_tag');
  static const countdownKey = Key('msx_description_right_countdown');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXDescriptionVisual.resolve(size);
    if (visual.allowsDecorations && countdown) {
      return Row(
        key: rootKey,
        mainAxisSize: MainAxisSize.min,
        children: [
          MSXCountdown(
            key: countdownKey,
            remaining: countdownRemaining,
            endTime: countdownEndTime,
            style: MSXCountdownStyle.gray,
            time: MSXCountdownTime.ddhhmmss,
            autoTick: countdownAutoTick,
            onFinished: onCountdownFinished,
          ),
        ],
      );
    }

    final showDecorations = visual.allowsDecorations;
    final items = <Widget>[];

    // 14：头像/币种在文案簇外；12：Tag 在币种前。10 仅文案。
    if (showDecorations && visual.allowsAvatar && avatar) {
      items.add(
        SizedBox(
          key: avatarKey,
          width: visual.avatarSize,
          height: visual.avatarSize,
          child: MSXAvatar(
            size: MSXAvatarSize.size20,
            imageUrl: avatarUrl,
          ),
        ),
      );
    }
    if (showDecorations && size == MSXDescriptionSize.small) {
      final tag = _tagOrNull(
        prefixTag,
        visual,
        colors,
        prefixTagKey,
        onPrefixTagTap,
      );
      if (tag != null) {
        items.add(tag);
      }
    }
    if (showDecorations && coin) {
      items.add(_coin(visual));
    }
    if (showDecorations && size == MSXDescriptionSize.medium) {
      final tag = _tagOrNull(
        prefixTag,
        visual,
        colors,
        prefixTagKey,
        onPrefixTagTap,
      );
      if (tag != null) {
        items.add(tag);
      }
    }
    if (showDecorations && prefix) {
      items.add(
        _MSXDescriptionIcon(
          key: prefixKey,
          asset: _assetOr(prefixAsset, MSXDescriptionVisual.couponAsset),
          size: visual.rightIconSize,
          color: colors.textFirst,
          onTap: onPrefixTap,
        ),
      );
    }

    final label = text != null && text!.isNotEmpty
        ? Text(
            text!,
            key: textKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: visual.rightStyle(colors),
          )
        : null;
    if (label != null) {
      items.add(label);
    }
    if (showDecorations && info) {
      items.add(
        _MSXDescriptionIcon(
          key: infoKey,
          asset: MSXDescriptionVisual.infoAsset,
          size: visual.rightInfoSize,
          color: colors.textSecond,
          onTap: onInfoTap,
        ),
      );
    }
    if (showDecorations && suffix) {
      items.add(
        _MSXDescriptionIcon(
          key: suffixKey,
          asset: _assetOr(suffixAsset, MSXDescriptionVisual.copyAsset),
          size: visual.rightIconSize,
          color: colors.textFirst,
          onTap: onSuffixTap,
        ),
      );
    }
    if (showDecorations) {
      final tag = _tagOrNull(
        suffixTag,
        visual,
        colors,
        suffixTagKey,
        onSuffixTagTap,
      );
      if (tag != null) {
        items.add(tag);
      }
    }
    if (showDecorations && arrow) {
      items.add(
        _MSXDescriptionIcon(
          key: arrowKey,
          asset: MSXDescriptionVisual.arrowAsset,
          size: visual.arrowSize,
          color: colors.textFirst,
          onTap: onArrowTap,
        ),
      );
    }

    return Row(
      key: rootKey,
      mainAxisSize: MainAxisSize.min,
      children: _spaced(items, MSXDescriptionVisual.gap),
    );
  }

  Widget _coin(MSXDescriptionVisual visual) {
    final asset = coinAsset!;
    final image = asset.endsWith('.svg')
        ? SvgPicture.asset(
            asset,
            width: visual.coinSize,
            height: visual.coinSize,
            fit: BoxFit.contain,
          )
        : Image.asset(
            asset,
            width: visual.coinSize,
            height: visual.coinSize,
            fit: BoxFit.cover,
          );
    return ClipOval(
      key: coinKey,
      child: SizedBox(
        width: visual.coinSize,
        height: visual.coinSize,
        child: image,
      ),
    );
  }

  Widget? _tagOrNull(
    String? value,
    MSXDescriptionVisual visual,
    MSXColors colors,
    Key key,
    VoidCallback? onTap,
  ) {
    if (value == null || value.isEmpty) {
      return null;
    }
    return _MSXDescriptionTag(
      key: key,
      text: value,
      visual: visual,
      colors: colors,
      onTap: onTap,
    );
  }
}

/// 设计系统 Description 描述列表，还原 Figma 左右 / 上 / 字阶 / 虚线 / 倒计时
///
/// 默认 Size=14、Layout=Left-right、左侧 info、右侧 arrow。
/// 文案、Tag、币种图和倒计时剩余全部由调用方传入，组件不内置业务数据。
class MSXDescription extends StatelessWidget {
  const MSXDescription({
    super.key,
    this.leftText,
    this.rightText,
    this.size = MSXDescriptionSize.medium,
    this.layout = MSXDescriptionLayout.leftRight,
    this.leftInfo = true,
    this.leftPrefix = false,
    this.leftSuffix = false,
    this.underline = false,
    this.leftPrefixAsset,
    this.leftSuffixAsset,
    this.arrow = true,
    this.rightInfo = false,
    this.rightPrefix = false,
    this.rightSuffix = false,
    this.avatar = false,
    this.avatarUrl,
    this.coin = false,
    this.coinAsset,
    this.prefixTag,
    this.suffixTag,
    this.countdown = false,
    this.countdownRemaining,
    this.countdownEndTime,
    this.countdownAutoTick = true,
    this.onCountdownFinished,
    this.rightPrefixAsset,
    this.rightSuffixAsset,
    this.onTap,
    this.onLeftInfoTap,
    this.onLeftPrefixTap,
    this.onLeftSuffixTap,
    this.onRightInfoTap,
    this.onRightPrefixTap,
    this.onRightSuffixTap,
    this.onArrowTap,
    this.onPrefixTagTap,
    this.onSuffixTagTap,
  })  : assert(
          !coin || (coinAsset != null && coinAsset != ''),
          'coin 为 true 时必须传入 coinAsset',
        ),
        assert(
          !countdown || countdownRemaining != null || countdownEndTime != null,
          'countdown 为 true 时必须传入 countdownRemaining 或 countdownEndTime',
        );

  final String? leftText;
  final String? rightText;
  final MSXDescriptionSize size;
  final MSXDescriptionLayout layout;
  final bool leftInfo;
  final bool leftPrefix;
  final bool leftSuffix;
  final bool underline;
  final String? leftPrefixAsset;
  final String? leftSuffixAsset;
  final bool arrow;
  final bool rightInfo;
  final bool rightPrefix;
  final bool rightSuffix;
  final bool avatar;
  final String? avatarUrl;
  final bool coin;
  final String? coinAsset;
  final String? prefixTag;
  final String? suffixTag;
  final bool countdown;
  final Duration? countdownRemaining;
  final DateTime? countdownEndTime;
  final bool countdownAutoTick;
  final VoidCallback? onCountdownFinished;
  final String? rightPrefixAsset;
  final String? rightSuffixAsset;
  final VoidCallback? onTap;
  final VoidCallback? onLeftInfoTap;
  final VoidCallback? onLeftPrefixTap;
  final VoidCallback? onLeftSuffixTap;
  final VoidCallback? onRightInfoTap;
  final VoidCallback? onRightPrefixTap;
  final VoidCallback? onRightSuffixTap;
  final VoidCallback? onArrowTap;
  final VoidCallback? onPrefixTagTap;
  final VoidCallback? onSuffixTagTap;

  static const rootKey = Key('msx_description');

  bool get _showLeft {
    if (layout == MSXDescriptionLayout.right) {
      return false;
    }
    return leftText != null && leftText!.isNotEmpty;
  }

  bool get _showRight {
    if (layout == MSXDescriptionLayout.left ||
        layout == MSXDescriptionLayout.up) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isUp = layout == MSXDescriptionLayout.up;
    final compact = size == MSXDescriptionSize.xSmall &&
        layout == MSXDescriptionLayout.leftRight;

    // 整行：Left-right 两端对齐；Up / 单侧 hug。10px K 线固定 160 宽。
    Widget row = Row(
      key: rootKey,
      mainAxisAlignment: isUp || layout == MSXDescriptionLayout.left
          ? MainAxisAlignment.start
          : layout == MSXDescriptionLayout.right
              ? MainAxisAlignment.end
              : MainAxisAlignment.spaceBetween,
      children: [
        if (_showLeft)
          Flexible(
            child: MSXDescriptionLeft(
              text: leftText!,
              size: size,
              info: leftInfo,
              prefix: leftPrefix,
              suffix: leftSuffix,
              underline: underline,
              prefixAsset: leftPrefixAsset ??
                  (isUp ? MSXDescriptionVisual.giftAsset : null),
              suffixAsset: leftSuffixAsset ??
                  (isUp ? MSXDescriptionVisual.giftAsset : null),
              onInfoTap: onLeftInfoTap,
              onPrefixTap: onLeftPrefixTap,
              onSuffixTap: onLeftSuffixTap,
            ),
          ),
        if (_showRight)
          MSXDescriptionRight(
            text: rightText,
            size: size,
            arrow: arrow,
            info: rightInfo,
            prefix: rightPrefix,
            suffix: rightSuffix,
            avatar: avatar,
            avatarUrl: avatarUrl,
            coin: coin,
            coinAsset: coinAsset,
            prefixTag: prefixTag,
            suffixTag: suffixTag,
            countdown: countdown,
            countdownRemaining: countdownRemaining,
            countdownEndTime: countdownEndTime,
            countdownAutoTick: countdownAutoTick,
            onCountdownFinished: onCountdownFinished,
            prefixAsset: rightPrefixAsset,
            suffixAsset: rightSuffixAsset,
            onInfoTap: onRightInfoTap,
            onPrefixTap: onRightPrefixTap,
            onSuffixTap: onRightSuffixTap,
            onArrowTap: onArrowTap,
            onPrefixTagTap: onPrefixTagTap,
            onSuffixTagTap: onSuffixTagTap,
          ),
      ],
    );

    if (compact) {
      row = SizedBox(width: MSXDescriptionVisual.xSmallWidth, child: row);
    } else if (layout == MSXDescriptionLayout.leftRight) {
      row = SizedBox(width: double.infinity, child: row);
    }

    row = Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: row,
    );
    if (onTap == null) {
      return row;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: row,
    );
  }
}

class _MSXDescriptionIcon extends StatelessWidget {
  const _MSXDescriptionIcon({
    super.key,
    required this.asset,
    required this.size,
    required this.color,
    this.onTap,
  });

  final String asset;
  final double size;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = SvgPicture.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      theme: SvgTheme(currentColor: color),
    );
    final boxed = SizedBox(width: size, height: size, child: icon);
    if (onTap == null) {
      return boxed;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: boxed,
    );
  }
}

class _MSXDescriptionTag extends StatelessWidget {
  const _MSXDescriptionTag({
    super.key,
    required this.text,
    required this.visual,
    required this.colors,
    this.onTap,
  });

  final String text;
  final MSXDescriptionVisual visual;
  final MSXColors colors;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tag = Container(
      height: visual.tagHeight > 0 ? visual.tagHeight : null,
      padding: EdgeInsets.symmetric(
        horizontal: MSXDescriptionVisual.tagHorizontalPadding,
        vertical: visual.tagVerticalPadding,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(MSXDescriptionVisual.tagRadius),
      ),
      child: Text(text, style: visual.tagStyle(colors)),
    );
    if (onTap == null) {
      return tag;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: tag,
    );
  }
}

/// 贴文字底部绘制 2px 虚线，对齐设计稿 Underline
class _MSXDescriptionDashPainter extends CustomPainter {
  const _MSXDescriptionDashPainter(this.color);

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
        Offset(startX + MSXDescriptionVisual.dashLength, y),
        paint,
      );
      startX +=
          MSXDescriptionVisual.dashLength + MSXDescriptionVisual.dashSpacing;
    }
  }

  @override
  bool shouldRepaint(covariant _MSXDescriptionDashPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

String _assetOr(String? asset, String fallback) {
  if (asset != null && asset.isNotEmpty) {
    return asset;
  }
  return fallback;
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
