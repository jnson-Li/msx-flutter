import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_tooltip.dart';

/// 按下即赢下手势，避免外层纵向滚动抢走横滑
class _EagerHorizontalDragGestureRecognizer
    extends HorizontalDragGestureRecognizer {
  _EagerHorizontalDragGestureRecognizer({super.debugOwner});

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

/// 样式，对应指南 Style
enum MSXSliderStyle {
  /// Default：只有轨道和节点
  standard,

  /// 节点下方展示档位文案
  text,

  /// 当前值上方展示 Tooltip
  tooltip,
}

/// 尺寸与间距，供渲染与单测共用
class MSXSliderVisual {
  const MSXSliderVisual();

  static const width = 240.0;
  static const trackHeight = MSXUIConstants.px_1_5;
  static const trackRowHeight = MSXUIConstants.px_12;
  static const thumbSize = MSXUIConstants.px_10;
  static const nodeSize = MSXUIConstants.px_6;
  static const hotspot = MSXUIConstants.px_24;
  static const hitPadding = (hotspot - trackRowHeight) / 2;
  static const labelGap = MSXUIConstants.spacing2;
  static const tooltipHeight = MSXUIConstants.px_18;
  static const tooltipRadius = MSXUIConstants.radius4;
  static const tooltipHPad = MSXUIConstants.spacing4;
  static const tooltipVPad = 1.0;
  static const nodeBorder = 1.0;
  static const thumbBorder = 1.0;
  static const lineHeight = 1.3;
  static const labelBox = 40.0;

  static TextStyle labelStyle(MSXColors colors) {
    return colors.textSecond.s10W400.copyWith(height: lineHeight);
  }

  static TextStyle tooltipStyle(MSXColors colors) {
    return MSXTooltipVisual.resolve(colors: colors)
        .foreground
        .s12W400
        .copyWith(height: lineHeight);
  }

  /// 至少 2 档；指南主推 3 / 5
  static int resolveSteps(int steps) {
    if (steps < 2) {
      return 2;
    }
    return steps;
  }

  static List<double> stopValues(int steps) {
    final count = resolveSteps(steps);
    return List<double>.generate(count, (index) {
      return index / (count - 1);
    });
  }

  static String percentLabel(double value) {
    return '${(value.clamp(0.0, 1.0) * 100).round()}%';
  }

  static int nearestIndex(double value, int steps) {
    final stops = stopValues(steps);
    var best = 0;
    var bestDist = (value - stops.first).abs();
    for (var i = 1; i < stops.length; i++) {
      final dist = (value - stops[i]).abs();
      if (dist < bestDist) {
        best = i;
        bestDist = dist;
      }
    }
    return best;
  }

  static double snap(double value, int steps) {
    final stops = stopValues(steps);
    return stops[nearestIndex(value, steps)];
  }

  static String labelAt(int index, int steps, List<String>? labels) {
    if (labels != null &&
        index >= 0 &&
        index < labels.length &&
        labels[index].isNotEmpty) {
      return labels[index];
    }
    return percentLabel(stopValues(steps)[index]);
  }

  static List<double> nodeCenters(double width, int steps) {
    final count = resolveSteps(steps);
    final start = thumbSize / 2;
    final end = width - thumbSize / 2;
    if (count == 1) {
      return <double>[start];
    }
    final span = end - start;
    return List<double>.generate(count, (index) {
      return start + span * index / (count - 1);
    });
  }
}

/// 设计系统 Slider，还原 Figma 离散进度滑动条
///
/// 默认 Style=Default、Steps=5。进度为 0~1，展示文案由档位推导，
/// 调用方可通过 [labels] / [tooltipLabel] 覆盖，组件不写业务文案。
class MSXSlider extends StatefulWidget {
  const MSXSlider({
    super.key,
    this.style = MSXSliderStyle.standard,
    this.value = 0,
    this.steps = 5,
    this.enabled = true,
    this.labels,
    this.tooltipLabel,
    this.onChanged,
  });

  final MSXSliderStyle style;

  /// 0~1，交互后会吸附到最近档位
  final double value;

  /// 节点数，指南为 3 / 5
  final int steps;

  final bool enabled;

  /// 覆盖各档文案；缺省按百分比生成
  final List<String>? labels;

  /// 覆盖当前 Tooltip；空则用当前百分比
  final String? tooltipLabel;

  final ValueChanged<double>? onChanged;

  static const rootKey = Key('msx_slider');
  static const trackKey = Key('msx_slider_track');
  static const tooltipKey = Key('msx_slider_tooltip');

  static Key nodeKey(int index) => Key('msx_slider_node_$index');

  static Key labelKey(int index) => Key('msx_slider_label_$index');

  @override
  State<MSXSlider> createState() => _MSXSliderState();
}

class _MSXSliderState extends State<MSXSlider> {
  late double _value;

  @override
  void initState() {
    super.initState();
    _value = widget.value.clamp(0.0, 1.0);
  }

  @override
  void didUpdateWidget(covariant MSXSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _value = widget.value.clamp(0.0, 1.0);
    }
  }

  int get _steps => MSXSliderVisual.resolveSteps(widget.steps);

  int get _activeIndex => MSXSliderVisual.nearestIndex(_value, _steps);

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : MSXSliderVisual.width;
        return _buildSlider(context, colors, width);
      },
    );
  }

  /// 纵向：可选 Tooltip、轨道节点、可选档位文案
  Widget _buildSlider(BuildContext context, MSXColors colors, double width) {
    var centers = MSXSliderVisual.nodeCenters(width, _steps);
    if (Directionality.of(context) == TextDirection.rtl) {
      centers = centers.map((center) => width - center).toList();
    }
    final showTooltip = widget.style == MSXSliderStyle.tooltip;
    final showLabels = widget.style == MSXSliderStyle.text;
    return RawGestureDetector(
      key: MSXSlider.rootKey,
      behavior: HitTestBehavior.opaque,
      gestures: widget.enabled
          ? <Type, GestureRecognizerFactory>{
              _EagerHorizontalDragGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                      _EagerHorizontalDragGestureRecognizer>(
                () => _EagerHorizontalDragGestureRecognizer(debugOwner: this),
                (instance) {
                  instance.onStart = (details) {
                    _seek(details.localPosition, width);
                  };
                  instance.onUpdate = (details) {
                    _seek(details.localPosition, width);
                  };
                },
              ),
            }
          : const <Type, GestureRecognizerFactory>{},
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showTooltip)
              _buildTooltip(colors, width, centers[_activeIndex]),
            Padding(
              padding: EdgeInsets.only(
                top: showTooltip ? 0 : MSXSliderVisual.hitPadding,
                bottom: showLabels ? 0 : MSXSliderVisual.hitPadding,
              ),
              child: _buildTrack(colors, width, centers),
            ),
            if (showLabels) ...[
              const SizedBox(height: MSXSliderVisual.labelGap),
              _buildLabels(colors, width, centers),
            ],
          ],
        ),
      ),
    );
  }

  void _seek(Offset local, double width) {
    if (!widget.enabled) {
      return;
    }
    var dx = local.dx;
    if (Directionality.of(context) == TextDirection.rtl) {
      dx = width - dx;
    }
    final start = MSXSliderVisual.thumbSize / 2;
    final end = width - MSXSliderVisual.thumbSize / 2;
    final raw =
        end <= start ? 0.0 : ((dx - start) / (end - start)).clamp(0.0, 1.0);
    final next = MSXSliderVisual.snap(raw, _steps);
    if (next == MSXSliderVisual.snap(_value, _steps)) {
      return;
    }
    setState(() {
      _value = next;
    });
    widget.onChanged?.call(next);
  }

  Widget _buildTooltip(MSXColors colors, double width, double thumbCenter) {
    final visual = MSXTooltipVisual.resolve(colors: colors);
    final text = (widget.tooltipLabel != null &&
            widget.tooltipLabel!.isNotEmpty)
        ? widget.tooltipLabel!
        : MSXSliderVisual.percentLabel(MSXSliderVisual.snap(_value, _steps));
    final painter = TextPainter(
      text: TextSpan(text: text, style: MSXSliderVisual.tooltipStyle(colors)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final bubbleWidth = painter.width + MSXSliderVisual.tooltipHPad * 2;
    final left = (thumbCenter - bubbleWidth / 2)
        .clamp(0.0, (width - bubbleWidth).clamp(0.0, width));
    return SizedBox(
      height: MSXSliderVisual.tooltipHeight,
      width: width,
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: 0,
            child: Container(
              key: MSXSlider.tooltipKey,
              height: MSXSliderVisual.tooltipHeight,
              padding: const EdgeInsets.symmetric(
                horizontal: MSXSliderVisual.tooltipHPad,
                vertical: MSXSliderVisual.tooltipVPad,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: visual.background,
                borderRadius:
                    BorderRadius.circular(MSXSliderVisual.tooltipRadius),
              ),
              child: Text(text, style: MSXSliderVisual.tooltipStyle(colors)),
            ),
          ),
        ],
      ),
    );
  }

  /// 12 高轨道：已走完为 textFirst，未走完为 borderSubtle
  Widget _buildTrack(
    MSXColors colors,
    double width,
    List<double> centers,
  ) {
    final active = widget.enabled ? colors.textFirst : colors.textDisable;
    final inactive = colors.borderSubtle;
    final fill = colors.bgFirst;
    return SizedBox(
      key: MSXSlider.trackKey,
      height: MSXSliderVisual.trackRowHeight,
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < centers.length - 1; i++)
            Positioned(
              left: centers[i],
              top: (MSXSliderVisual.trackRowHeight -
                      MSXSliderVisual.trackHeight) /
                  2,
              width: centers[i + 1] - centers[i],
              child: Container(
                height: MSXSliderVisual.trackHeight,
                color: i < _activeIndex ? active : inactive,
              ),
            ),
          for (var i = 0; i < centers.length; i++)
            _buildNode(
              colors: colors,
              center: centers[i],
              index: i,
              fill: fill,
              active: active,
              inactive: inactive,
            ),
        ],
      ),
    );
  }

  Widget _buildNode({
    required MSXColors colors,
    required double center,
    required int index,
    required Color fill,
    required Color active,
    required Color inactive,
  }) {
    final isThumb = index == _activeIndex;
    final isCompleted = index < _activeIndex;
    final size = isThumb ? MSXSliderVisual.thumbSize : MSXSliderVisual.nodeSize;
    final Color border;
    final Color background;
    if (isThumb) {
      background = widget.enabled ? colors.primary : colors.primaryDisable;
      border = active;
    } else if (isCompleted) {
      background = fill;
      border = active;
    } else {
      background = fill;
      border = inactive;
    }
    return Positioned(
      key: MSXSlider.nodeKey(index),
      left: center - size / 2,
      top: (MSXSliderVisual.trackRowHeight - size) / 2,
      width: size,
      height: size,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: background,
          border: Border.all(
            color: border,
            width: isThumb
                ? MSXSliderVisual.thumbBorder
                : MSXSliderVisual.nodeBorder,
          ),
        ),
      ),
    );
  }

  /// 档位文案：首尾贴边，中间相对节点居中
  Widget _buildLabels(
    MSXColors colors,
    double width,
    List<double> centers,
  ) {
    final style = MSXSliderVisual.labelStyle(colors);
    return SizedBox(
      width: width,
      height: MSXUIConstants.textSize10 * MSXSliderVisual.lineHeight,
      child: Stack(
        children: [
          for (var i = 0; i < centers.length; i++)
            _labelAt(i, centers[i], width, style),
        ],
      ),
    );
  }

  Widget _labelAt(int index, double center, double width, TextStyle style) {
    final last = index == _steps - 1;
    final first = index == 0;
    final text = MSXSliderVisual.labelAt(index, _steps, widget.labels);
    final align =
        first ? TextAlign.left : (last ? TextAlign.right : TextAlign.center);
    double left;
    if (first) {
      left = 0;
    } else if (last) {
      left = width - MSXSliderVisual.labelBox;
    } else {
      left = center - MSXSliderVisual.labelBox / 2;
    }
    return Positioned(
      left: left,
      width: MSXSliderVisual.labelBox,
      child: Text(
        text,
        key: MSXSlider.labelKey(index),
        textAlign: align,
        maxLines: 1,
        style: style,
      ),
    );
  }
}
