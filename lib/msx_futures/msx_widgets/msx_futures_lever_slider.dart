import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_widgets/msx_custom_rounded_rect_slider_track_shape.dart';
import 'package:msx/msx_widgets/msx_stroke_circle.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';

SliderThemeData getFuturesSliderThemeData(BuildContext context) {
  return SliderThemeData(
    trackHeight: 4,
    overlayShape: SliderComponentShape.noOverlay,
    trackShape: MSXCustomRoundedRectSliderTrackShape(),
    thumbShape: MSXStrokeCircle(innerColor: context.cvColors().bgFirst, pressedElevation: 2),
    activeTrackColor: context.cvColors().main,
    inactiveTrackColor: context.cvColors().blackWhiteA8,
    tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 3),
    activeTickMarkColor: Colors.white,
    inactiveTickMarkColor: Colors.white,
  );
}

class MSXFuturesLeverSliderWidget extends StatefulWidget {
  const MSXFuturesLeverSliderWidget({
    super.key,
    this.sliderHeight,
    this.isShowBubble,
    this.alwaysDisplayBubble,
    this.textStyle,
    this.isInsideText,
    this.bubbleUnit = "x",
    this.minLever = 1,
    required this.maxLever,
    required this.currentLever,
    required this.valueChanged,
  });

  // 滑条高度
  final double? sliderHeight;
  // 是否展示气泡
  final bool? isShowBubble;
  // 气泡是否一直显示
  final bool? alwaysDisplayBubble;
  // 是否为内部文字样式
  final bool? isInsideText;
  // 文字样式
  final TextStyle? textStyle;

  // 最大杠杆倍数
  final int maxLever;
  // 当前杠杆倍数
  final int currentLever;

  // 杠杆值变化回调
  final Function(int) valueChanged;

  //单位 默认x
  final String bubbleUnit;

  //滑块能划到的最小值 默认1
  final int minLever;

  @override
  State<MSXFuturesLeverSliderWidget> createState() => MSX_FuturesLeverSliderWidgetState();
}

class MSX_FuturesLeverSliderWidgetState extends State<MSXFuturesLeverSliderWidget> {
  // 滑条组件key
  final _slisderStateKey = GlobalKey<MSXJCDiamondNodeSlisderState>();
  // 分段数量
  int get _segments {
    // final value = (widget.maxLever.decimal / widget.segmentWidth.decimal).ceil().toInt();
    return 5;
  }

  // 分段宽度
  int get _segmentWidth {
    final max = widget.maxLever;
    var res = (max / 5).floor();
    return res > 0 ? res : widget.minLever;
  }

  // 滑条组件key
  @override
  Widget build(BuildContext context) {
    return _body();
  }

  @override
  void didUpdateWidget(covariant MSXFuturesLeverSliderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = (widget.currentLever.decimal / widget.maxLever.decimal).toDouble();
    _slisderStateKey.currentState?.updateValue(value);
  }

  Widget _body() {
    if (widget.isInsideText == true) {
      return LayoutBuilder(builder: (context, constraints) {
        return Stack(
          children: [
            _sliderWidget(),
            Positioned(
              bottom: 0,
              width: constraints.maxWidth,
              child: _textItemsWidget(),
            ),
          ],
        );
      });
    }
    return Column(
      children: [
        _sliderWidget(),
        _textItemsWidget(),
      ],
    );
  }

  Widget _sliderWidget() {
    return LayoutBuilder(builder: (context, constraints) {
      return SizedBox(
        width: context.width - 32,
        height: widget.isShowBubble == true ? 50 : 20,
        child: Row(
          children: [
            MSXJCDiamondNodeSlisder(
              key: _slisderStateKey,
              value: (widget.currentLever.decimal / widget.maxLever.decimal).toDouble(),
              maxValue: widget.maxLever,
              minValue: widget.minLever,
              divisions: _segments,
              bubbleUnit: widget.bubbleUnit,
              isShowBubble: widget.isShowBubble ?? false,
              alwaysDisplayBubble: widget.alwaysDisplayBubble ?? false,
              width: constraints.maxWidth,
              valueChanged: widget.valueChanged,
            ),
          ],
        ),
      );
    });
  }

  Widget _textItemsWidget() {
    final segments = _segments;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      mainAxisSize: MainAxisSize.max,
      children: List.generate(segments + 1, (index) {
        final text = (index == 0)
            ? widget.minLever
            : (index == segments)
                ? widget.maxLever
                : index * _segmentWidth;
        final isBothEnds = (index == 0 || index == segments);
        return Expanded(
          flex: isBothEnds ? 1 : 2,
          child: Container(
            alignment: index == 0
                ? Alignment.centerLeft
                : index == segments
                    ? Alignment.centerRight
                    : Alignment.center,
            margin: const EdgeInsets.only(left: 1),
            child: FittedBox(
              child: Text("${text}${widget.bubbleUnit}",
                  style: widget.textStyle ?? context.cvColors().textThird.s12W400),
            ),
          ),
        );
      }).toList(),
    );
  }
}
