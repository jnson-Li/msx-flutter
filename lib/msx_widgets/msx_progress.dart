import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 形态，对应设计稿 Type
enum MSXProgressType {
  line,
  round,
}

/// 线性高度，对应 Line Size
enum MSXProgressLineSize {
  /// 4px
  xSmall,

  /// 6px，Web3
  small,
}

/// 环形直径，对应 Round Size
enum MSXProgressRoundSize {
  /// 32px
  medium,

  /// 56px
  large,
}

/// 线性语义，对应 Properties Text / Trade / Web3
enum MSXProgressVariant {
  /// 单色进度
  standard,

  /// 多空对比
  trade,

  /// Web3 6px 圆角对比条
  web3,
}

/// 尺寸与间距，供渲染与单测共用
class MSXProgressVisual {
  const MSXProgressVisual();

  static const lineWidth = 343.0;
  static const textGap = MSXUIConstants.spacing4;
  static const xSmallHeight = MSXUIConstants.px_4;
  static const smallHeight = MSXUIConstants.px_6;
  static const lineRadius = MSXUIConstants.px_1;
  static const fillEndRadius = MSXUIConstants.px_2;
  static const pillRadius = MSXUIConstants.radius999;

  /// Trade 斜缝：两段 1×4 三角拼成 `\`，总占位 2
  static const tradeSlash = MSXUIConstants.px_1;
  static const tradeGap = MSXUIConstants.px_2;
  static const mediumSize = MSXUIConstants.px_32;
  static const largeSize = MSXUIConstants.px_56;
  static const mediumStroke = MSXUIConstants.px_2;
  static const largeStroke = MSXUIConstants.px_3;
  static const lineHeight = 1.3;

  static double lineBarHeight(
      MSXProgressLineSize size, MSXProgressVariant variant) {
    if (variant == MSXProgressVariant.web3 ||
        size == MSXProgressLineSize.small) {
      return smallHeight;
    }
    return xSmallHeight;
  }

  static double roundSizeOf(MSXProgressRoundSize size) {
    if (size == MSXProgressRoundSize.large) {
      return largeSize;
    }
    return mediumSize;
  }

  static double roundStrokeOf(MSXProgressRoundSize size) {
    if (size == MSXProgressRoundSize.large) {
      return largeStroke;
    }
    return mediumStroke;
  }

  static TextStyle lineLabelStyle(MSXColors colors) {
    return colors.textThird.s10W500.copyWith(height: lineHeight);
  }

  static TextStyle tradeBuyStyle(MSXColors colors) {
    return colors.tradeBuy.s12W500.copyWith(height: lineHeight);
  }

  static TextStyle tradeSellStyle(MSXColors colors) {
    return colors.tradeSell.s12W500.copyWith(height: lineHeight);
  }

  static TextStyle roundLabelStyle(
    MSXColors colors,
    MSXProgressRoundSize size,
  ) {
    if (size == MSXProgressRoundSize.large) {
      return colors.textFirst.s16W600.copyWith(height: lineHeight);
    }
    return colors.textFirst.s14W600.copyWith(height: lineHeight);
  }
}

/// 设计系统 Progress，还原 Figma 进度条
///
/// 进度比例与文案均由调用方传入，组件不提供 25% / L 64% 等占位数据。
class MSXProgress extends StatelessWidget {
  const MSXProgress({
    super.key,
    this.type = MSXProgressType.line,
    this.lineSize = MSXProgressLineSize.xSmall,
    this.roundSize = MSXProgressRoundSize.medium,
    this.variant = MSXProgressVariant.standard,
    this.value = 0,
    this.label,
    this.leftLabel,
    this.rightLabel,
    this.showText = true,
  });

  final MSXProgressType type;
  final MSXProgressLineSize lineSize;
  final MSXProgressRoundSize roundSize;
  final MSXProgressVariant variant;

  /// 0~1。standard / round 为已完成比例；trade / web3 为左侧（买）占比
  final double value;

  /// 线性右侧或环形中心文案；空则不展示
  final String? label;

  /// Trade 左侧文案
  final String? leftLabel;

  /// Trade 右侧文案
  final String? rightLabel;

  final bool showText;

  static const rootKey = Key('msx_progress');
  static const barKey = Key('msx_progress_bar');
  static const fillKey = Key('msx_progress_fill');
  static const buyKey = Key('msx_progress_buy');
  static const sellKey = Key('msx_progress_sell');
  static const labelKey = Key('msx_progress_label');
  static const leftLabelKey = Key('msx_progress_left_label');
  static const rightLabelKey = Key('msx_progress_right_label');
  static const roundKey = Key('msx_progress_round');

  double get _t => value.clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    if (type == MSXProgressType.round) {
      return _buildRound(colors);
    }
    return _buildLine(colors);
  }

  Widget _buildLine(MSXColors colors) {
    final height = MSXProgressVisual.lineBarHeight(lineSize, variant);
    final isSplit = variant == MSXProgressVariant.trade ||
        variant == MSXProgressVariant.web3;
    final left = leftLabel?.trim() ?? '';
    final right = rightLabel?.trim() ?? '';
    final center = label?.trim() ?? '';
    final showLeft = showText && isSplit && left.isNotEmpty;
    final showRight = showText && isSplit && right.isNotEmpty;
    final showCenter = showText && !isSplit && center.isNotEmpty;

    // 线性：轨道拉满，文案 hug；Trade 为左文案 + 条 + 右文案，间距 4
    return Row(
      key: rootKey,
      children: [
        if (showLeft) ...[
          Text(
            left,
            key: leftLabelKey,
            maxLines: 1,
            style: MSXProgressVisual.tradeBuyStyle(colors),
          ),
          const SizedBox(width: MSXProgressVisual.textGap),
        ],
        Expanded(
          child: isSplit
              ? _splitBar(colors, height)
              : _standardBar(colors, height),
        ),
        if (showCenter) ...[
          const SizedBox(width: MSXProgressVisual.textGap),
          Text(
            center,
            key: labelKey,
            maxLines: 1,
            style: MSXProgressVisual.lineLabelStyle(colors),
          ),
        ],
        if (showRight) ...[
          const SizedBox(width: MSXProgressVisual.textGap),
          Text(
            right,
            key: rightLabelKey,
            maxLines: 1,
            style: MSXProgressVisual.tradeSellStyle(colors),
          ),
        ],
      ],
    );
  }

  Widget _standardBar(MSXColors colors, double height) {
    return SizedBox(
      key: barKey,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MSXProgressVisual.lineRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: colors.borderDefault),
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: _t,
                heightFactor: 1,
                child: DecoratedBox(
                  key: fillKey,
                  decoration: BoxDecoration(
                    color: colors.borderInput,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(MSXProgressVisual.lineRadius),
                      right: Radius.circular(MSXProgressVisual.fillEndRadius),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _splitBar(MSXColors colors, double height) {
    if (variant == MSXProgressVariant.trade) {
      return SizedBox(
        key: barKey,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(MSXProgressVisual.pillRadius),
          child: CustomPaint(
            key: buyKey,
            painter: _MSXProgressTradeBarPainter(
              buyRatio: _t,
              buyColor: colors.tradeBuy,
              sellColor: colors.tradeSell,
            ),
          ),
        ),
      );
    }

    final buy = _t;
    final sell = 1 - buy;
    // Web3：绿红直接相接，圆角胶囊
    return SizedBox(
      key: barKey,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MSXProgressVisual.pillRadius),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (buy > 0)
              Expanded(
                flex: math.max(1, (buy * 1000).round()),
                child: ColoredBox(key: buyKey, color: colors.tradeBuy),
              ),
            if (sell > 0)
              Expanded(
                flex: math.max(1, (sell * 1000).round()),
                child: ColoredBox(key: sellKey, color: colors.tradeSell),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRound(MSXColors colors) {
    final size = MSXProgressVisual.roundSizeOf(roundSize);
    final stroke = MSXProgressVisual.roundStrokeOf(roundSize);
    final text = label?.trim() ?? '';
    final showLabel = showText && text.isNotEmpty;

    return SizedBox(
      key: rootKey,
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            key: roundKey,
            size: Size.square(size),
            painter: _MSXProgressRingPainter(
              value: _t,
              strokeWidth: stroke,
              trackColor: colors.borderDefault,
              fillColor: colors.success,
            ),
          ),
          if (showLabel)
            Text(
              text,
              key: labelKey,
              maxLines: 1,
              style: MSXProgressVisual.roundLabelStyle(colors, roundSize),
            ),
        ],
      ),
    );
  }
}

/// Trade 中间斜缝：对齐 Figma 两段 1×4 三角（绿 `M0 0H1L0 4`、红 `M1 0V4H0L1 0`）
class _MSXProgressTradeBarPainter extends CustomPainter {
  const _MSXProgressTradeBarPainter({
    required this.buyRatio,
    required this.buyColor,
    required this.sellColor,
  });

  final double buyRatio;
  final Color buyColor;
  final Color sellColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) {
      return;
    }
    if (buyRatio <= 0) {
      canvas.drawRect(Offset.zero & size, Paint()..color = sellColor);
      return;
    }
    if (buyRatio >= 1) {
      canvas.drawRect(Offset.zero & size, Paint()..color = buyColor);
      return;
    }

    final slash = MSXProgressVisual.tradeSlash;
    final gap = MSXProgressVisual.tradeGap;
    final buyW = math.max(0.0, (w - gap) * buyRatio);

    // 绿段右缘多出上宽 1 的三角，红段左缘多出下宽 1 的三角，中间露出 `\` 缝
    final buyPath = Path()
      ..moveTo(0, 0)
      ..lineTo(buyW + slash, 0)
      ..lineTo(buyW, h)
      ..lineTo(0, h)
      ..close();
    final sellPath = Path()
      ..moveTo(buyW + gap, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..lineTo(buyW + slash, h)
      ..close();
    canvas.drawPath(buyPath, Paint()..color = buyColor);
    canvas.drawPath(sellPath, Paint()..color = sellColor);
  }

  @override
  bool shouldRepaint(covariant _MSXProgressTradeBarPainter oldDelegate) {
    return buyRatio != oldDelegate.buyRatio ||
        buyColor != oldDelegate.buyColor ||
        sellColor != oldDelegate.sellColor;
  }
}

/// 从 12 点方向绘制确定圆弧，描边落在 32 / 56 外框内
class _MSXProgressRingPainter extends CustomPainter {
  const _MSXProgressRingPainter({
    required this.value,
    required this.strokeWidth,
    required this.trackColor,
    required this.fillColor,
  });

  final double value;
  final double strokeWidth;
  final Color trackColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);
    if (value <= 0) {
      return;
    }
    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, fill);
  }

  @override
  bool shouldRepaint(covariant _MSXProgressRingPainter oldDelegate) {
    return value != oldDelegate.value ||
        strokeWidth != oldDelegate.strokeWidth ||
        trackColor != oldDelegate.trackColor ||
        fillColor != oldDelegate.fillColor;
  }
}
