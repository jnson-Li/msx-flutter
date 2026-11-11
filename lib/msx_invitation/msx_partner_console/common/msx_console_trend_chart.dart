import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_trend_axis.dart';

/// 趋势图的一条曲线。
class MSXConsoleTrendSeries {
  const MSXConsoleTrendSeries({
    required this.name,
    required this.total,
    required this.values,
  });

  final String name;

  /// 图例上展示的合计值，已格式化
  final String total;

  /// 每天的原始十进制字符串，与 [MSXConsoleTrendData.dates] 一一对应
  final List<String> values;
}

/// 趋势图数据：横轴日期 + 最多三条曲线。
class MSXConsoleTrendData {
  const MSXConsoleTrendData({required this.dates, required this.series});

  final List<DateTime> dates;
  final List<MSXConsoleTrendSeries> series;

  Iterable<String> get allValues => series.expand((s) => s.values);
}

/// 数据看板趋势卡片：标题、统计周期下拉、图例、折线图和日期刻度。
class MSXConsoleTrendCard extends StatelessWidget {
  const MSXConsoleTrendCard({
    super.key,
    required this.title,
    required this.periodLabel,
    required this.onPeriodTap,
    required this.data,
    this.tip,
  });

  final String title;

  /// 标题说明，点击标题旁图标弹出
  final String? tip;
  final String periodLabel;
  final VoidCallback onPeriodTap;
  final MSXConsoleTrendData data;

  static const periodKey = Key('partner_console_trend_period');
  static const chartKey = Key('partner_console_trend_chart');
  static const arrowIcon = 'assets/images/icon/dropdown_arrow_down.svg';

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return MSXConsoleSectionCard(
      title: title,
      tip: tip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 统计周期行：左侧说明，右侧周期下拉
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n().partner_console_stat_period,
                  style: colors.textThird.s12W400.copyWith(height: 1.3),
                ),
              ),
              GestureDetector(
                key: periodKey,
                behavior: HitTestBehavior.opaque,
                onTap: onPeriodTap,
                child: SizedBox(
                  height: MSXUIConstants.px_28,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        periodLabel,
                        style: colors.textFirst.s14W500.copyWith(height: 1.3),
                      ),
                      const SizedBox(width: MSXUIConstants.spacing8),
                      SvgPicture.asset(
                        arrowIcon,
                        width: MSXUIConstants.px_14,
                        height: MSXUIConstants.px_14,
                        colorFilter: ColorFilter.mode(
                          colors.textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing12),
          MSXConsoleTrendChart(data: data),
        ],
      ),
    );
  }
}

/// 图例 + 绘图区 + 日期刻度。
///
/// 三条曲线依次使用涨色、二级色、主文字色；图例数值颜色依次为涨色、主文字色、三级色。
///
/// 与 Web 一致：点击图例切换对应曲线的显示，隐藏的图例置灰；Y 轴始终按全部曲线计算，不随隐藏重新缩放。
class MSXConsoleTrendChart extends StatefulWidget {
  const MSXConsoleTrendChart({super.key, required this.data});

  final MSXConsoleTrendData data;

  static const plotHeight = 152.0;
  static const axisWidth = 36.0;

  static Key legendKey(int index) => Key('partner_console_trend_legend_$index');

  /// 底部日期刻度：最多 4 个，均匀取首、尾和中间两个点。
  static List<DateTime> dateTicks(List<DateTime> dates) {
    if (dates.length <= 4) {
      return dates;
    }
    final last = dates.length - 1;
    return [
      dates.first,
      dates[(last / 3).round()],
      dates[(last * 2 / 3).round()],
      dates.last,
    ];
  }

  @override
  State<MSXConsoleTrendChart> createState() => _MSXConsoleTrendChartState();
}

class _MSXConsoleTrendChartState extends State<MSXConsoleTrendChart> {
  static final DateFormat _dateFormat = DateFormat('MM/dd');

  /// 被隐藏的曲线序号
  final Set<int> _hidden = {};

  MSXConsoleTrendData get data => widget.data;

  @override
  void didUpdateWidget(covariant MSXConsoleTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 外层刷新会重建数据对象，只有切换统计周期（日期或曲线数变化）时才恢复全部曲线
    final old = oldWidget.data;
    if (!listEquals(old.dates, data.dates) ||
        old.series.length != data.series.length) {
      _hidden.clear();
    }
  }

  void _toggle(int index) {
    setState(() {
      if (!_hidden.remove(index)) {
        _hidden.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final lineColors = [colors.tradeBuy, colors.textSecond, colors.textFirst];
    final valueColors = [colors.tradeBuy, colors.textFirst, colors.textThird];
    final axis = MSXConsoleTrendAxis.fromValues(data.allValues);
    const axisWidth = MSXConsoleTrendChart.axisWidth;
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.spacing12),
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 图例：色点 + 系列名，下方为合计值；点击切换对应曲线显示
          Row(
            children: [
              for (var i = 0; i < data.series.length; i++)
                Expanded(
                  child: GestureDetector(
                    key: MSXConsoleTrendChart.legendKey(i),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _toggle(i),
                    child: _LegendItem(
                      series: data.series[i],
                      dotColor: lineColors[i % lineColors.length],
                      valueColor: valueColors[i % valueColors.length],
                      hidden: _hidden.contains(i),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing8),
          SizedBox(
            key: MSXConsoleTrendCard.chartKey,
            height: MSXConsoleTrendChart.plotHeight,
            child: LineChart(_chartData(context, axis, lineColors)),
          ),
          const SizedBox(height: MSXUIConstants.spacing8),
          Padding(
            padding: const EdgeInsets.only(left: axisWidth),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final date in MSXConsoleTrendChart.dateTicks(data.dates))
                  Text(
                    _dateFormat.format(date),
                    style: colors.textThird.s12W400.copyWith(height: 1.3),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 绘图配置：刻度文案来自 [axis] 的精确值，曲线坐标在这里才转成 double。
  LineChartData _chartData(
    BuildContext context,
    MSXConsoleTrendAxis axis,
    List<Color> lineColors,
  ) {
    final colors = context.cvColors();
    final step = axis.step.toDouble();
    final labels = axis.labels;
    final maxX = data.dates.length > 1 ? data.dates.length - 1 : 1;
    return LineChartData(
      minX: 0,
      maxX: maxX.toDouble(),
      minY: 0,
      maxY: axis.max.toDouble(),
      lineTouchData: const LineTouchData(enabled: false),
      borderData: FlBorderData(show: false),
      gridData: FlGridData(
        drawVerticalLine: false,
        horizontalInterval: step,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: colors.borderSubtle, strokeWidth: 0.5),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        bottomTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: MSXConsoleTrendChart.axisWidth,
            interval: step,
            getTitlesWidget: (value, meta) {
              final index = (value / step).round();
              if (index < 0 || index >= labels.length) {
                return const SizedBox.shrink();
              }
              return Text(
                labels[index],
                style: colors.textThird.s12W400.copyWith(height: 1.3),
              );
            },
          ),
        ),
      ),
      lineBarsData: [
        for (var i = 0; i < data.series.length; i++)
          LineChartBarData(
            spots: _spots(data.series[i].values),
            isCurved: true,
            preventCurveOverShooting: true,
            show: !_hidden.contains(i),
            color: lineColors[i % lineColors.length],
            barWidth: 1.5,
            dotData: const FlDotData(show: false),
          ),
      ],
    );
  }

  /// 曲线坐标：原始十进制转 double 仅用于绘制位置，非法值按 0 绘制。
  static List<FlSpot> _spots(List<String> values) {
    return [
      for (var i = 0; i < values.length; i++)
        FlSpot(
          i.toDouble(),
          (Decimal.tryParse(values[i].trim()) ?? Decimal.zero).toDouble(),
        ),
    ];
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.series,
    required this.dotColor,
    required this.valueColor,
    required this.hidden,
  });

  final MSXConsoleTrendSeries series;
  final Color dotColor;
  final Color valueColor;

  /// 对应曲线已隐藏：色点和合计值改为三级色并整体降低透明度
  final bool hidden;

  static const hiddenOpacity = 0.4;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final item = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: MSXUIConstants.px_6,
              height: MSXUIConstants.px_6,
              decoration: BoxDecoration(
                color: hidden ? colors.textThird : dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: MSXUIConstants.spacing4),
            Flexible(
              child: Text(
                series.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: colors.textThird.s12W400.copyWith(height: 1.3),
              ),
            ),
          ],
        ),
        const SizedBox(height: MSXUIConstants.spacing8),
        Text(
          series.total,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (hidden ? colors.textThird : valueColor)
              .s14W500
              .copyWith(height: 1.3),
        ),
      ],
    );
    return hidden ? Opacity(opacity: hiddenOpacity, child: item) : item;
  }
}
