import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXJCDiamondNodeSlisder extends StatefulWidget {
  /// 滑杆的宽度
  final double width;

  /// 滑杆的高度
  final double height;

  /// 最大值
  final int? maxValue;

  /// 最小值
  final int? minValue;

  /// 段数
  final int divisions;

  /// 滑块的宽度
  final double sliderWidth;

  /// 节点的宽度
  final double nodeWidth;

  /// 滑动跳到节点
  final bool toNodeBool;

  /// 回调
  final Function(int) valueChanged;

  /// 指定初始化的值 0-1
  final double value;

  /// 是否可以滑动，默认可以滑动
  final bool isEnabled;

  /// 是否显示气泡
  final bool isShowBubble;

  /// 气泡单位
  final String bubbleUnit;

  /// 滑动结束的回调
  final Function(int)? onTapEnd;

  /// 是否打开震动（默认是打开的）
  final bool? enableVibrate;

  /// 气泡是否一直显示
  final bool alwaysDisplayBubble;

  MSXJCDiamondNodeSlisder({
    super.key,
    required this.valueChanged,
    this.width = double.infinity,
    this.height = 2.0,
    this.divisions = 4,
    this.maxValue = 100,
    this.minValue = 0,
    this.sliderWidth = 10,
    this.nodeWidth = 8,
    this.toNodeBool = false,
    this.value = 0,
    this.isEnabled = true,
    this.isShowBubble = false,
    this.bubbleUnit = "",
    this.onTapEnd,
    this.enableVibrate = true,
    this.alwaysDisplayBubble = false,
  });

  ///
  final GlobalKey<MSXJCDiamondNodeSlisderState> myWidgetKey =
      GlobalKey<MSXJCDiamondNodeSlisderState>();

  @override
  State<MSXJCDiamondNodeSlisder> createState() => MSXJCDiamondNodeSlisderState();
}

class MSXJCDiamondNodeSlisderState extends State<MSXJCDiamondNodeSlisder> {
  ///
  double dx = 0.0;

  ///
  double maxX = 0.0;

  /// 0-1
  double value = 0.0;

  /// 节点数组
  late final List<int> _divisionsList;

  /// 气泡是否显示
  late bool _showBubble;

  ///
  late int _lastValueChange;

  @override
  void initState() {
    super.initState();
    _divisionsList = List<int>.generate(widget.divisions + 1, (index) => index);
    value = widget.value.isNaN ? 0.0 : widget.value.clamp(0.0, 1.0);
    _showBubble = widget.alwaysDisplayBubble;
    _lastValueChange = 0;
  }

  @override
  Widget build(BuildContext context) {
    double size = 4;
    double bubbleTipsWidth = 6;
    double bubbleWidth = 30;
    double left = size;
    left = (bubbleWidth - bubbleTipsWidth) * value;
    if (left < size) {
      left = size;
    } else if (left > (bubbleWidth - bubbleTipsWidth - size)) {
      left = bubbleWidth - size - bubbleTipsWidth;
    }
    double spacing =
        (widget.width - widget.nodeWidth * (widget.divisions + 1)) /
            widget.divisions;
    return GestureDetector(
      behavior: widget.isEnabled ? null : HitTestBehavior.opaque,
      child: Container(
        color: context.cvColors().bgFirst,
        // height: 16 + 20 + 20,
        width: widget.width,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 气泡
            _showBubble
                ? Align(
                    alignment: FractionalOffset(value, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 上面的文字
                        Container(
                          width: bubbleWidth,
                          height: 16,
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.cvColors().black,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(4),
                            ),
                          ),
                          child: Text(
                            (int.parse((widget.maxValue! * value)
                                        .toStringAsFixed(0)) <=
                                    widget.minValue!)
                                ? '${widget.minValue}${widget.bubbleUnit}'
                                : '${(widget.maxValue! * value).toStringAsFixed(0)}${widget.bubbleUnit}',
                            style: context.cvColors().textWhite.s10W500,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        // 下面的尖头
                        Container(
                          width: bubbleTipsWidth,
                          height: 3,
                          margin: EdgeInsets.only(left: left),
                          child: CustomPaint(
                            painter: MSXJCDownArrowPainter(
                                bgColor: context.cvColors().black),
                          ),
                        ),
                      ],
                    ),
                  )
                : Container(),
            // slider
            Container(
              width: widget.width,
              height: widget.height,
              decoration: BoxDecoration(
                color: context.cvColors().borderStrong,
              ),
              child: CustomPaint(
                painter: MSXSliderPainter((double maxDx) {
                  maxX = maxDx;
                },
                    progress: value,
                    activeTrackColor: context.cvColors().textFirst,
                    divisions: widget.divisions),
              ),
            ),

            // 节点-未选中的颜色
            SizedBox(
                width: widget.width,
                height: widget.nodeWidth,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: widget.nodeWidth,
                      minHeight: widget.nodeWidth,
                      maxWidth: widget.width),
                  child: Wrap(
                    /// 横向间距
                    spacing: spacing,

                    /// 纵向间距
                    runSpacing: double.infinity,
                    alignment: WrapAlignment.start,
                    crossAxisAlignment: WrapCrossAlignment.start,
                    children: _divisionsList.map((valueS) {
                      double currentValue = double.parse(
                          (widget.maxValue! * value).toStringAsFixed(0));
                      double nodeValue = double.parse(
                              (widget.maxValue! / widget.divisions)
                                  .toString()) *
                          _divisionsList.indexOf(valueS);
                      return Transform.rotate(
                        angle: math.pi / 4,
                        // transform: Matrix4.rotationZ(math.pi /4),
                        // child: Container(
                        //   width: widget.sliderWidth,
                        //   height: widget.sliderWidth,
                        //   margin: const EdgeInsets.only(top: 0, bottom: 0),
                        //   decoration: BoxDecoration(
                        //     // color: context.cvColors().bgFirst,
                        //     color: currentValue >= nodeValue
                        //         ? context.cvColors().blackWhite
                        //         : context.cvColors().divideFirstLine,
                        //     border: Border.all(
                        //       // color: context.cvColors().textFirst,
                        //       color: currentValue >= nodeValue
                        //           ? context.cvColors().blackWhite
                        //           : context.cvColors().divideFirstLine,
                        //       width: 2,
                        //     ), // 边色与边宽度
                        //     borderRadius:
                        //         BorderRadius.circular(widget.sliderWidth / 2.0),
                        //   ),
                        //   alignment: Alignment.center,
                        // ),
                        child: Container(
                          width: widget.nodeWidth,
                          height: widget.nodeWidth,
                          decoration: BoxDecoration(
                            color: currentValue >= nodeValue
                                ? context.cvColors().textFirst
                                : context.cvColors().bgFirst,
                            border: Border.all(
                              color: currentValue >= nodeValue
                                  ? context.cvColors().textFirst
                                  : context.cvColors().borderStrong,
                              width: 2,
                            ),
                            borderRadius:
                                BorderRadius.circular(widget.nodeWidth / 2),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                )),
            // 滑块
            Align(
              alignment: FractionalOffset(value, 0.5),
              child: Transform.rotate(
                  angle: math.pi / 4,
                  child: Container(
                    width: widget.sliderWidth,
                    height: widget.sliderWidth,
                    margin: const EdgeInsets.only(top: 0, bottom: 0),
                    decoration: BoxDecoration(
                      color: context.cvColors().bgFirst,
                      border: Border.all(
                        color: context.cvColors().textFirst,
                        width: 2,
                      ), // 边色与边宽度
                      borderRadius:
                          BorderRadius.circular(widget.sliderWidth / 2.0),
                    ),
                    alignment: Alignment.center,
                  )),
            ),
          ],
        ),
      ),
      onTapDown: (details) {
        double dxValue = getPoint(context, details.globalPosition).dx;
        int index = _getTapIndex(details, spacing);
        if (index != -1) {
          dxValue = widget.width * (index / widget.divisions);
        }
        updateDx(dxValue, widget.isShowBubble);
      },
      onTapUp: (details) {
        setValue(true, false);
      },
      onPanUpdate: (details) {
        updateDx(
            getPoint(context, details.globalPosition).dx, widget.isShowBubble);
      },
      onPanEnd: (details) {
        setValue(true, false);
        widget.onTapEnd?.call(
            int.parse(((dx / maxX) * widget.maxValue!).toStringAsFixed(0)));
      },
    );
  }

  // 判断点击在哪个点上，如果不在分段的点上返回-1
  int _getTapIndex(TapDownDetails details, double spacing) {
    double dx = details.localPosition.dx;
    double pointSize = widget.nodeWidth + spacing;
    for (int index = 0; index < widget.divisions + 1; index++) {
      if (dx >= pointSize * index &&
          dx <= pointSize * index + widget.nodeWidth) {
        return index;
      }
    }
    return -1;
  }

  Offset getPoint(BuildContext context, Offset globalPosition) {
    RenderBox renderBox = context.findRenderObject() as RenderBox;
    return renderBox.globalToLocal(globalPosition);
  }

  /// 选择了全部
  void selectedAll() {
    setState(() {
      value = 1;
    });
  }

  /// 手动设置value值，0~1
  void updateValue(double val) {
    if (!val.isFinite || val < 0 || val > 1) return;
    setState(() {
      value = val;
      _lastValueChange = 0;
    });
  }

  void updateDx(double dxValue, bool isShow) {
    dx = dxValue;
    dx = dx < 0 ? 0 : dx;
    dx = dx > maxX ? maxX : dx;
    setValue(false, isShow);
  }

  // 更新value值
  void setValue(bool isEnd, bool isShow) {
    setState(() {
      // 0-1
      value = dx / maxX;
      if (widget.toNodeBool) {
        gotoNode();
      }
    });
    if (isShow) {
      setState(() {
        _showBubble = true;
      });
    } else {
      // 0.5秒以后再移除气泡
      if (widget.alwaysDisplayBubble == false) {
        Future.delayed(const Duration(milliseconds: 250), () {
          setState(() {
            _showBubble = false;
          });
        });
      }
    }

    /// 回调滑竿值-值取整数
    var lastValue =
        int.parse(((dx / maxX) * widget.maxValue!).toStringAsFixed(0));
    if (lastValue < widget.minValue!) {
      lastValue = widget.minValue!;
    } else if (lastValue > widget.maxValue!) {
      lastValue = widget.maxValue!;
    }
    if (_lastValueChange != lastValue) {
      _lastValueChange = lastValue;
      widget.valueChanged(lastValue);
      if (widget.enableVibrate == true) {
        // 触发点击按钮的振动反馈
        HapticFeedback.lightImpact();
        // Vibrate.canVibrate.then((value) {
        //   if (value) {
        //     Vibrate.feedback(FeedbackType.selection);
        //   }
        // });
      }
    }
  }

  // 直接跳到节点，无过渡
  void gotoNode() {
    int precent =
        int.parse(((dx / maxX) * widget.maxValue!).toStringAsFixed(0));
    double divisionsV = widget.maxValue! / widget.divisions;

    if (0 < precent && precent <= divisionsV * 1) {
      value = divisionsV * 1 / widget.maxValue!;
    } else if (divisionsV * 1 < precent && precent <= divisionsV * 2) {
      value = divisionsV * 2 / widget.maxValue!;
    } else if (divisionsV * 2 < precent && precent <= divisionsV * 3) {
      value = divisionsV * 3 / widget.maxValue!;
    } else if (divisionsV * 3 < precent && precent <= divisionsV * 4) {
      value = divisionsV * 4 / widget.maxValue!;
    } else if (divisionsV * 4 < precent && precent <= divisionsV * 5) {
      value = divisionsV * 5 / widget.maxValue!;
    } else if (divisionsV * 5 < value && value <= divisionsV * 6) {
      value = divisionsV * 6 / widget.maxValue!;
    } else if (divisionsV * 6 < value && value <= divisionsV * 7) {
      value = divisionsV * 7 / widget.maxValue!;
    } else if (divisionsV * 7 < value && value <= divisionsV * 8) {
      value = divisionsV * 8 / widget.maxValue!;
    } else if (divisionsV * 8 < value && value <= divisionsV * 9) {
      value = divisionsV * 9 / widget.maxValue!;
    } else if (divisionsV * 9 < value && value <= divisionsV * 10) {
      value = divisionsV * 10 / widget.maxValue!;
    }
  }
}

/// slider通道
class MSXSliderPainter extends CustomPainter {
  final Color? activeTrackColor;

  final ValueChanged<double> onTrackWidth;
  final double progress;
  final int divisions;

  MSXSliderPainter(
    this.onTrackWidth, {
    required this.progress,
    this.activeTrackColor,
    this.divisions = 4,
  });

  /// 初始化画笔
  var lineP = Paint()..strokeCap = StrokeCap.butt;

  @override
  void paint(Canvas canvas, Size size) {
    double width = size.width;
    double height = size.height;

    /// 背景线Paint
    lineP.strokeWidth = height;
    lineP.color = activeTrackColor!;

    onTrackWidth(width);
    final dx = progress * width;
    Offset endPoint = Offset.zero;

    ///
    double centerW = height / 2;

    /// 通过canvas画线
    endPoint = Offset(dx, centerW);
    canvas.drawLine(Offset(0, centerW), endPoint, lineP);
  }

  @override
  bool shouldRepaint(MSXSliderPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      activeTrackColor != oldDelegate.activeTrackColor;
}

/// 气泡向下的箭头
class MSXJCDownArrowPainter extends CustomPainter {
  // 气泡背景颜色
  final Color bgColor;

  MSXJCDownArrowPainter({required this.bgColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    paint.color = bgColor;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width / 2, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(MSXJCDownArrowPainter oldDelegate) => false;
}
