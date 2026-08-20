import 'dart:math' as math;
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:flutter/services.dart';

typedef ValueChangedCallback = void Function(int value, int ltvValue);

class MSXJCModularNodeSlisder extends StatefulWidget {

  /// 滑杆的宽度
  final double width;
  /// 滑杆的高度
  final double height;
  /// 最大值
  final int maxValue;
  /// 滑块的宽度
  final double sliderWidth;
  /// 节点的宽度
  final double nodeWidth;
  /// 回调
  final ValueChangedCallback? valueChanged;
  /// 是否可以滑动，默认可以滑动
  final bool isEnabled;
  /// 是否显示气泡
  final bool isShowBubble;
  /// 气泡单位
  final String bubbleUnit;
  /// 滑动结束的回调
  final ValueChangedCallback? onTapEnd;
  /// 是否打开震动（默认是打开的）
  final bool? enableVibrate;
  /// 气泡是否一直显示
  final bool alwaysDisplayBubble;
  /// 当前质押率
  final num? currentPledgeRatio;
  /// 初始质押率
  final num? initialPledgeRate;
  /// 预警质押率
  final num? earlyWarningPledgeRate;
  /// 强平质押率
  final num? forceLiquidatePledgeRate;

  MSXJCModularNodeSlisder({
    super.key,
    this.valueChanged,
    this.width = double.infinity,
    this.height = 2.0,
    this.maxValue = 100,
    this.sliderWidth = 14,
    this.nodeWidth = 12,
    this.isEnabled = true,
    this.isShowBubble = false,
    this.bubbleUnit = "",
    this.onTapEnd,
    this.enableVibrate = true,
    this.alwaysDisplayBubble = false,
    this.currentPledgeRatio,
    this.initialPledgeRate,
    this.earlyWarningPledgeRate,
    this.forceLiquidatePledgeRate,
  });

  final GlobalKey<MSXJCModularNodeSlisderState> myWidgetKey = GlobalKey<MSXJCModularNodeSlisderState>();

  @override
  State<MSXJCModularNodeSlisder> createState() => MSXJCModularNodeSlisderState();
}

class MSXJCModularNodeSlisderState extends State<MSXJCModularNodeSlisder> {
  // 当前位置
  double dx = 0.0;
  // 最大值
  double maxX = 0.0;
  // 0-1
  double value = 0.0;
  // 节点数组
  final List _divisionsList = [];
  // 气泡是否显示
  late bool _showBubble = widget.alwaysDisplayBubble ? true : false;
  // 上一次的LTV值
  late int _lastLTVValuePercentage = 0;
  // 段数
  final int _divisions = 3;
  // 底部气泡的距离
  final double _bubbleSpace = 30;
  // 选中的风险等级
  late MSXJCRiskType _riskType = MSXJCRiskType.low;
  // 最小值
  final int _minValue = 1;
  // 最小值-百分比
  double get _minValuePer { return _minValue / 100.0; }
  // 当前质押率
  double get _currentPledgeRatio {
    return (widget.currentPledgeRatio?.toDouble() ?? 0) / 100;
  }
  int get _currentPledgeRatioRound {
    return widget.currentPledgeRatio?.round() ?? 0;
  }
  // 初始质押率
  double get _initialPledgeRate {
    return widget.initialPledgeRate?.toDouble() ?? 0;
  }
  double get _initialPledgeRateRound {
    return _initialPledgeRate * 100;
  }
  // 预警质押率
  double get _earlyWarningPledgeRate {
    return widget.earlyWarningPledgeRate?.toDouble() ?? 0;
  }
  double get _earlyWarningPledgeRateRound {
    return _earlyWarningPledgeRate * 100;
  }
  // 强平质押率
  double get _forceLiquidatePledgeRate {
    return widget.forceLiquidatePledgeRate?.toDouble() ?? 0;
  }
  double get _forceLiquidatePledgeRateRound {
    return _forceLiquidatePledgeRate * 100;
  }
  // 3段，每段的值
  static const _spaceValue = 1.0 / 3.0;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  void _initData() {
    for (int i = 0; i < _divisions + 1; i++) {
      _divisionsList.add(i);
    }
    // 根据当前质押率设置value
    value = _getValueByLtv(_currentPledgeRatio);
  }

  @override
  Widget build(BuildContext context) {
    double size = 4;
    double bubbleTipsWidth = 6;
    double bubbleWidth = 24;
    double left = size;
    left = (bubbleWidth - bubbleTipsWidth) * value;
    if (left < size) {
      left = size;
    } else if (left > (bubbleWidth - bubbleTipsWidth - size)) {
      left = bubbleWidth - size - bubbleTipsWidth;
    }
    double spacing = (widget.width - widget.nodeWidth * (_divisions + 1)) / _divisions;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        _topDetailWidget(),
        Positioned(
          top: 110 - widget.nodeWidth/2,
          child: GestureDetector(
            behavior: widget.isEnabled ? null : HitTestBehavior.opaque,
            child: Container(
              color: Colors.transparent,
              height: widget.nodeWidth + _bubbleSpace,
              width: widget.width,
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // slider
                      _customPaintWidget(),
                      // 节点-未选中的颜色
                      _nodeWidget(spacing),
                      // 滑块
                      _sliderAlignView(),
                    ],
                  ),
                  const SizedBox(height: 8,),
                  // 气泡
                  _sliderBubbleView(),
                ],
              ),
            ),
            onTapDown: (details) {
              double dxValue = getPoint(context, details.globalPosition).dx;
              int index = _getTapIndex(details, spacing);
              if (index != -1) {
                dxValue = widget.width * (index / _divisions);
              }
              updateDx(dxValue, widget.isShowBubble);
            },
            onTapUp: (details) {
              setValue(true, false);
              _checkUpValue();
            },
            onPanUpdate: (details) {
              updateDx(getPoint(context, details.globalPosition).dx, widget.isShowBubble);
            },
            onPanEnd: (details) {
              setValue(true, false);
              _checkUpValue();
            },
          ),
        ),
      ],
    );
  }

  // 节点-未选中的颜色
  Widget _nodeWidget(double spacing) {
    return SizedBox(
        width: widget.width,
        height: widget.nodeWidth,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: widget.nodeWidth,
              minHeight: widget.nodeWidth,
              maxWidth: widget.width
          ),
          child: Wrap(
            /// 横向间距
            spacing: spacing,
            /// 纵向间距
            runSpacing: double.infinity,
            alignment: WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: _divisionsList.map((valueS) {
              if (_riskType.value != _currentIndex) {
                _riskType = MSXJCRiskType.fromValue(_currentIndex) ?? MSXJCRiskType.high;
              }
              return Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  width: widget.nodeWidth,
                  height: widget.nodeWidth,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgFirst,
                    border: Border.all(
                      color: context.cvColors().blackWhiteA8,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(widget.nodeWidth / 2),
                  ),
                ),
              );
            }).toList(),
          ),
        )
    );
  }

  // 气泡提示
  Widget _sliderBubbleView() {
    if (_showBubble == false) {
      return const SizedBox();
    }
    return Align(
      alignment: FractionalOffset(value, 1.0),
      child: Text(
        "$_getSliderBubbleValue${widget.bubbleUnit}",
        style: context.h4().copyWith(
          color: _riskType.color(context),
          fontWeight: FontWeight.w500,
          height: 1,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  // 滑块
  Widget _customPaintWidget() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Row(
          children: [
            Container(
              width: widget.width/3,
              height: widget.height,
              decoration: BoxDecoration(
                color: MSXJCRiskType.low.color(context),
              ),
            ),
            Container(
              width: widget.width/3,
              height: widget.height,
              decoration: BoxDecoration(
                color: MSXJCRiskType.medium.color(context),
              ),
            ),
            Container(
              width: widget.width/3,
              height: widget.height,
              decoration: BoxDecoration(
                color: MSXJCRiskType.high.color(context),
              ),
            )
          ],
        ),
        Container(
          width: widget.width,
          height: widget.height,
          color: Colors.transparent,
          child: CustomPaint(
            painter: MSXSliderPainter(
                activeTrackColor: Colors.transparent,
                divisions: _divisions,
                getDx: (double maxDx) {
                  maxX = maxDx;
                  return value * 100;
                },
            ),
          ),
        ),
      ],
    );
  }

  // 线的颜色
  Color nodeLineColor({
    required int valueS,
  }) {
    if (valueS <= 1) {
      return MSXJCRiskType.low.color(context);
    } else if (valueS <= 2 && valueS > 1) {
      return MSXJCRiskType.medium.color(context);
    } else if (valueS <= 3 && valueS > 2) {
      return MSXJCRiskType.high.color(context);
    } else {
      return context.cvColors().blackWhiteA8;
    }
  }

  // 节点上面的UI
  Widget _topDetailWidget() {
    final initialPledgeRate = _initialPledgeRateRound.toDecimalString(scale: 2, isNeedGroupSeparator: false) ?? "0";
    final earlyWarningPledgeRate = _earlyWarningPledgeRateRound.toDecimalString(scale: 2, isNeedGroupSeparator: false) ?? "0";
    final forceLiquidatePledgeRate = _forceLiquidatePledgeRateRound.toDecimalString(scale: 2, isNeedGroupSeparator: false) ?? "0";
    return Container(
      padding: EdgeInsets.only(left: widget.nodeWidth/2.0, right: widget.nodeWidth/2.0, bottom: _bubbleSpace),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _detailPartWidget(
            stakingRat: initialPledgeRate,
            riskType: MSXJCRiskType.low,
          ),
          _linePartWidget(
            riskType: MSXJCRiskType.low,
          ),
          _detailPartWidget(
            stakingRat: earlyWarningPledgeRate,
            riskType: MSXJCRiskType.medium,
          ),
          _linePartWidget(
            riskType: MSXJCRiskType.medium,
          ),
          _detailPartWidget(
            stakingRat: forceLiquidatePledgeRate,
            riskType: MSXJCRiskType.high,
          ),
          _linePartWidget(
            riskType: MSXJCRiskType.high,
          ),
        ],
      ),
    );
  }

  Widget _detailPartWidget({
    required String stakingRat,
    required MSXJCRiskType riskType,
  }) {
    final partWidth = (widget.width - 1 * 3 - widget.nodeWidth)/3.0;
    const partHeight = 55.0;
    return Column(
      children: [
        Container(
          width: partWidth,
          height: partHeight,
          padding: const EdgeInsets.only(top: 3, right: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                  "$stakingRat%",
                  textAlign: TextAlign.right,
                  style: context.h3().copyWith(
                    color: riskType.color(context),
                    fontWeight: FontWeight.w500,
                    height: 1,
                  ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )
              ),
              const SizedBox(height: 6,),
              AutoSizeText(
                  riskType.subtitle(context),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  style: context.h4().copyWith(
                    color: context.cvColors().textSecond,
                    fontWeight: FontWeight.w400,
                    height: 1,
                  ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )
              ),
            ],
          ),
        ),
        Container(
          width: partWidth,
          height: partHeight,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 10),
          decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: riskType.colors(context),
              )
          ),
          child: Text(
              riskType.title(context),
              textAlign: TextAlign.right,
              style: context.h3().copyWith(
                color: riskType.color(context),
                fontWeight: FontWeight.w400,
                height: 1,
              ),
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )
          ),
        ),
      ],
    );
  }

  Widget _linePartWidget({
    required MSXJCRiskType riskType,
  }) {
    return Container(
        width: 1.0,
        height: 110.0,
        decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: riskType.lineColors(context),
            )
        )
    );
  }

  // 滑块
  Widget _sliderAlignView() {
    return Align(
      alignment: FractionalOffset(value, 0.5),
      child: Container(
        width: widget.sliderWidth,
        height: widget.sliderWidth,
        margin: const EdgeInsets.only(top: 0, bottom: 0),
        decoration: BoxDecoration(
          color: context.cvColors().textFirst,
          borderRadius: BorderRadius.circular(2),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 1,
              height: 4,
              color: context.cvColors().bgFirst,
            ),
            const SizedBox(
              width: 1,
              height: 4,
            ),
            Container(
              width: 1,
              height: 4,
              color: context.cvColors().bgFirst,
            ),
            const SizedBox(
              width: 1,
              height: 4,
            ),
            Container(
              width: 1,
              height: 4,
              color: context.cvColors().bgFirst,
            ),
          ],
        ),
      ),
    );
  }

  // 气泡提示框的显示值
  int get _getSliderBubbleValue {
    if (int.parse((widget.maxValue * value).toStringAsFixed(0)) <= _minValue) {
      return _minValue;
    }
    // 当前值
    double showValue = 1;
    int lastValue = 1;
    if (value <= _spaceValue) {
      // 第一段
      showValue = (_initialPledgeRate / _spaceValue) * value;
      lastValue = (widget.maxValue * showValue).truncate();
    } else if (value <= _spaceValue * 2) {
      // 第二段
      showValue = _initialPledgeRate + ((_earlyWarningPledgeRate - _initialPledgeRate) / _spaceValue) * (value - _spaceValue);
      lastValue = (widget.maxValue * showValue).truncate();
    } else if (value <= widget.maxValue) {
      // 第三段
      showValue = _earlyWarningPledgeRate + ((_forceLiquidatePledgeRate - _earlyWarningPledgeRate) / _spaceValue) * (value - _spaceValue * 2);
      lastValue = (widget.maxValue * showValue).truncate();
    } else {
      lastValue = _minValue;
    }
    return lastValue < _minValue ? _minValue : lastValue;
  }

  int get _currentIndex {
    if (_getSliderBubbleValue <= _initialPledgeRateRound) {
      return 0;
    }
    if (_getSliderBubbleValue <= _earlyWarningPledgeRateRound) {
      return 1;
    }
    if (_getSliderBubbleValue <= _forceLiquidatePledgeRateRound) {
      return 2;
    }
    return 0;
  }

  // 滑动结束，检查值
  void _checkUpValue() {
    final bubbleValue = _getSliderBubbleValue;
    // 若当前质押率在初始质押率之间，则只能在第一阶段内滑动
    if (_currentPledgeRatio <= _initialPledgeRate) {
      if (bubbleValue < _minValue) {
        setState(() {
          value = _minValue.toDouble();
        });
      } else if (bubbleValue > _initialPledgeRateRound) {
        final thisValue = _getValueByLtv(_initialPledgeRate);
        setState(() {
          value = thisValue;
        });
      }
    }
    // 若当前质押率超过初始质押率，且在第二阶段，则只能左滑不能右滑
    else if (_currentPledgeRatio > _initialPledgeRate &&
        _currentPledgeRatio < _earlyWarningPledgeRate) {
      // 处在第二阶段
      // 最大值是当前质押率
      if (bubbleValue > _currentPledgeRatioRound) {
        final thisValue = _getValueByLtv(_currentPledgeRatio);
        setState(() {
          value = thisValue;
        });
      }
    }
    // 若当前质押率超过初始质押率，且在第三阶段，则只能左滑不能右滑
    else if (_currentPledgeRatio > _earlyWarningPledgeRate &&
        _currentPledgeRatio < _forceLiquidatePledgeRate) {
      // 处在第三阶段
      // 最大值是当前质押率
      if (bubbleValue > _currentPledgeRatioRound) {
        final thisValue = _getValueByLtv(_currentPledgeRatio);
        setState(() {
          value = thisValue;
        });
      }
    }
    // 回调值
    widget.onTapEnd?.call((value * widget.maxValue).round(), _getSliderBubbleValue);
  }

  // 获取显示的最大质押率
  double get _maxLtvValueValue {
    // 若当前质押率在初始质押率之间，则只能在第一阶段内滑动
    if (_currentPledgeRatio <= _initialPledgeRate) {
      return _initialPledgeRate;
    }
    // 若当前质押率超过初始质押率，且在第二阶段，则只能左滑不能右滑
    else if (_currentPledgeRatio > _initialPledgeRate &&
        _currentPledgeRatio < _earlyWarningPledgeRate) {
      // 处在第二阶段
      // 最大值是当前质押率
      return _currentPledgeRatio;
    }
    // 若当前质押率超过初始质押率，且在第三阶段，则只能左滑不能右滑
    else if (_currentPledgeRatio > _earlyWarningPledgeRate &&
        _currentPledgeRatio < _forceLiquidatePledgeRate) {
      // 处在第三阶段
      // 最大值是当前质押率
      return _currentPledgeRatio;
    }
    return _initialPledgeRate;
  }

  // 判断点击在哪个点上，如果不在分段的点上返回-1
  int _getTapIndex(TapDownDetails details, double spacing) {
    double dx = details.localPosition.dx;
    double pointSize = widget.nodeWidth + spacing;
    for (int index = 0; index < _divisions + 1; index++) {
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

  void updateDx(double dxValue, bool isShow) {
    dx = dxValue;
    dx = dx < 0 ? 0 : dx;
    dx = dx > maxX ? maxX : dx;
    setValue(false, isShow);
  }

  // 更新质押率
  void updateLtvValue(double ltvValue) {
    if (ltvValue > _maxLtvValueValue || ltvValue < 0) {
      double val = _getValueByLtv(_maxLtvValueValue);
      setState(() {
        value = val;
      });
      return;
    }
    double val = _getValueByLtv(ltvValue);
    if (val < _minValuePer) {
      val = _minValuePer;
    } else if (val > 1) {
      val = 1;
    }
    setState(() {
      value = val;
    });
  }

  // 更新value值
  void setValue(bool isEnd, bool isShow) {
    setState(() {
      // 0-1
      value = dx / maxX;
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
    var lastValue = (value * widget.maxValue).round();
    if (lastValue < _minValue) {
      lastValue = _minValue;
    } else if (lastValue > widget.maxValue) {
      lastValue = widget.maxValue;
    }
    if (_lastLTVValuePercentage != _getSliderBubbleValue) {
      _lastLTVValuePercentage = _getSliderBubbleValue;
      if (widget.valueChanged != null) {
        widget.valueChanged!(lastValue, _getSliderBubbleValue);
      }
      if (widget.enableVibrate == true) {
        // 触发点击按钮的振动反馈
        HapticFeedback.lightImpact();
      }
    }
  }

  // 根据ltv设置value的值
  double _getValueByLtv(double ltvValue) {
    if (ltvValue <= _initialPledgeRate) {
      // 第一段
      return ltvValue / (_initialPledgeRate / _spaceValue);
    } else if (ltvValue <= _earlyWarningPledgeRate) {
      // 第二段
      return ((ltvValue - _initialPledgeRate) / ((_earlyWarningPledgeRate - _initialPledgeRate) / _spaceValue)) + _spaceValue;
    } else if (ltvValue <= _forceLiquidatePledgeRate) {
      // 第三段
      return (ltvValue - _earlyWarningPledgeRate) / ((_forceLiquidatePledgeRate - _earlyWarningPledgeRate) / _spaceValue) + _spaceValue * 2;
    } else {
      return _minValuePer;
    }
  }
}

/// slider通道
class MSXSliderPainter extends CustomPainter {
  // 激活轨道颜色
  final Color? activeTrackColor;
  // 获取当前值
  final double Function(double maxDx) getDx;
  // 段数
  final int divisions;

  MSXSliderPainter({
    required this.getDx,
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

    double dx = getDx(width);
    Offset endPoint = Offset.zero;

    ///
    double centerW = height / 2;

    /// 通过canvas画线
    endPoint = Offset(dx, centerW);
    canvas.drawLine(Offset(0, centerW), endPoint, lineP);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return false;
  }
}

/// 气泡向下的箭头
class MSXJCDownArrowPainter extends CustomPainter {

  // 气泡背景颜色
  final Color bgColor;

  MSXJCDownArrowPainter({
    required this.bgColor
  });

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

enum MSXJCRiskType {
  low(0),       // 低风险
  medium(1),    // 中风险
  high(2);      // 高风险

  const MSXJCRiskType(this.value);

  final int value;

  static MSXJCRiskType? fromValue(dynamic value) => MSXJCRiskType.values.firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXJCRiskType.low:
        return context.l10n().low_risk;
      case MSXJCRiskType.medium:
        return context.l10n().medium_risk;
      case MSXJCRiskType.high:
        return context.l10n().high_risk;
    }
  }

  String subtitle(BuildContext context) {
    switch (this) {
      case MSXJCRiskType.low:
        // 初始质押率
        return context.l10n().init_staking_rate;
      case MSXJCRiskType.medium:
        // 预警质押率
        return context.l10n().warinng_staking_rate;
      case MSXJCRiskType.high:
        // 强平质押率
        return context.l10n().force_close_staking_rate;
    }
  }

  List<Color> colors(BuildContext context) {
    switch (this) {
      case MSXJCRiskType.low:
        return [
          context.cvColors().greenA006,
          context.cvColors().greenA20,
        ];
      case MSXJCRiskType.medium:
        return [
          context.cvColors().mainA006,
          context.cvColors().mainA20,
        ];
      case MSXJCRiskType.high:
        return [
          context.cvColors().redA006,
          context.cvColors().redA20,
        ];
    }
  }

  List<Color> lineColors(BuildContext context) {
    switch (this) {
      case MSXJCRiskType.low:
        return [
          context.cvColors().greenA03,
          context.cvColors().green,
        ];
      case MSXJCRiskType.medium:
        return [
          context.cvColors().mainA03,
          context.cvColors().main,
        ];
      case MSXJCRiskType.high:
        return [
          context.cvColors().redA03,
          context.cvColors().red,
        ];
    }
  }

  Color color(BuildContext context) {
    switch (this) {
      case MSXJCRiskType.low:
        return context.cvColors().green;
      case MSXJCRiskType.medium:
        return context.cvColors().main;
      case MSXJCRiskType.high:
        return context.cvColors().red;
    }
  }

}
