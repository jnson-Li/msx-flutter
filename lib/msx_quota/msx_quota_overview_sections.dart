import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_quota/msx_quota_overview_mock.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 美股总览顶部：三大指数、名人持仓、宏观数据。数据暂用本地 mock。
/// 总览页先不挂这个组件，恢复时把 MSXQuotaHotRankPage 里的注释打开。
class MSXQuotaOverviewSections extends StatefulWidget {
  const MSXQuotaOverviewSections({super.key});

  @override
  State<MSXQuotaOverviewSections> createState() =>
      _MSXQuotaOverviewSectionsState();
}

class _MSXQuotaOverviewSectionsState extends State<MSXQuotaOverviewSections> {
  int _macroIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final macro = msxQuotaMacroMocks[_macroIndex];
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _MSXQuotaIndexRow(),
          const SizedBox(height: 24),
          _sectionTitle(context, l10n.quota_celebrity_holdings,
              showArrow: true),
          const SizedBox(height: 12),
          const _MSXQuotaHoldingList(),
          const SizedBox(height: 24),
          _sectionTitle(context, l10n.quota_macro_data, showArrow: false),
          const SizedBox(height: 12),
          _macroTabs(context, l10n),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _MSXQuotaMacroCard(
              data: macro,
              valueLabel: _macroValueLabel(l10n, macro.kind),
              changeLabel: _macroChangeLabel(l10n, macro.kind),
            ),
          ),
        ],
      ),
    );
  }

  /// 宏观数据四个胶囊。选中项用灰色底，未选中只有灰色字。
  Widget _macroTabs(BuildContext context, Lt l10n) {
    final labels = [
      l10n.quota_macro_retail,
      l10n.quota_macro_cpi,
      l10n.quota_macro_nonfarm,
      l10n.quota_macro_pce,
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: labels.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = index == _macroIndex;
          return GestureDetector(
            onTap: () => setState(() => _macroIndex = index),
            child: Container(
              height: 28,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: selected ? context.cvColors().container : null,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                labels[index],
                style: (selected
                        ? context.cvColors().textFirst
                        : context.cvColors().textThird)
                    .s12W400,
              ),
            ),
          );
        },
      ),
    );
  }
}

Widget _sectionTitle(BuildContext context, String title,
    {required bool showArrow}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: SizedBox(
      height: 24,
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: context.cvColors().textFirst.s16W600),
          ),
          if (showArrow)
            SvgPicture.asset(
              ImagesIconAsset.assetSvgChevronRight,
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
        ],
      ),
    ),
  );
}

/// 三大指数横排。卡片均分宽度，涨跌颜色跟随用户涨跌色设置。
class _MSXQuotaIndexRow extends StatelessWidget {
  const _MSXQuotaIndexRow();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final names = [
      l10n.quota_index_dow,
      l10n.quota_index_nasdaq,
      l10n.quota_index_sp500,
    ];
    return SizedBox(
      height: 140,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (var i = 0; i < msxQuotaIndexMocks.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _MSXQuotaIndexCard(
                  name: names[i],
                  data: msxQuotaIndexMocks[i],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MSXQuotaIndexCard extends StatelessWidget {
  const _MSXQuotaIndexCard({required this.name, required this.data});

  final String name;
  final MSXQuotaIndexMock data;

  @override
  Widget build(BuildContext context) {
    final color = _trendColor(context, data.changePercent);
    return Container(
      height: 136,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cvColors().layerCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textSecond.s12W500,
          ),
          const SizedBox(height: 8),
          Text(
            data.price,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: color.s16W600,
          ),
          Text(msxQuotaSignedPercent(data.changePercent), style: color.s12W500),
          const Spacer(),
          MSXSparklineChartView(
            data: data.spark,
            color: color,
            size: const Size(double.infinity, 28),
          ),
        ],
      ),
    );
  }
}

/// 名人持仓两张通栏卡片。头像先用名称首字，接口接入后再换图片。
class _MSXQuotaHoldingList extends StatelessWidget {
  const _MSXQuotaHoldingList();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (var i = 0; i < msxQuotaHoldingMocks.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _MSXQuotaHoldingCard(data: msxQuotaHoldingMocks[i]),
          ],
        ],
      ),
    );
  }
}

class _MSXQuotaHoldingCard extends StatelessWidget {
  const _MSXQuotaHoldingCard({required this.data});

  final MSXQuotaHoldingMock data;

  @override
  Widget build(BuildContext context) {
    final color = _trendColor(context, data.changePercent);
    final initial = data.name.isEmpty ? '' : data.name.substring(0, 1);
    final colors = context.cvColors();
    // 亮色用设计稿的浅描边。暗色卡片和浅描边同色，改用更深一档才能看见头像圈。
    final avatarBorder = identical(colors, MSXColors.dark())
        ? colors.borderStrong
        : colors.borderBorder;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cvColors().layerCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.bgFirst,
                  shape: BoxShape.circle,
                  border: Border.all(color: avatarBorder),
                ),
                child:
                    Text(initial, style: context.cvColors().textFirst.s16W600),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  data.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.cvColors().textFirst.s16W500,
                ),
              ),
              SvgPicture.asset(
                ImagesIconAsset.assetSvgChevronRight,
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcIn,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      msxQuotaSignedPercent(data.changePercent),
                      style: color.s20W600,
                    ),
                    Text(
                      context.l10n().quota_holding_day_return,
                      style: context.cvColors().textThird.s14W400,
                    ),
                  ],
                ),
              ),
              MSXSparklineChartView(
                data: data.spark,
                color: color,
                size: const Size(136, 44),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 宏观数据通栏图。左轴是数值，右轴是环比，两条线共用同一组时间点。
class _MSXQuotaMacroCard extends StatelessWidget {
  const _MSXQuotaMacroCard({
    required this.data,
    required this.valueLabel,
    required this.changeLabel,
  });

  final MSXQuotaMacroMock data;
  final String valueLabel;
  final String changeLabel;

  @override
  Widget build(BuildContext context) {
    final valueColor = context.cvColors().positive;
    final changeColor = context.cvColors().textSecond;
    return Container(
      height: 288,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cvColors().layerCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Expanded(
            child: CustomPaint(
              painter: _MSXQuotaMacroPainter(
                data: data,
                axisColor: context.cvColors().textThird,
                gridColor: context.cvColors().textThird.withValues(alpha: 0.35),
                valueColor: valueColor,
                changeColor: changeColor,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legend(context, valueColor, valueLabel),
              const SizedBox(width: 12),
              _legend(context, changeColor, changeLabel),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: context.cvColors().textSecond.s12W400),
      ],
    );
  }
}

class _MSXQuotaMacroPainter extends CustomPainter {
  const _MSXQuotaMacroPainter({
    required this.data,
    required this.axisColor,
    required this.gridColor,
    required this.valueColor,
    required this.changeColor,
  });

  final MSXQuotaMacroMock data;
  final Color axisColor;
  final Color gridColor;
  final Color valueColor;
  final Color changeColor;

  @override
  void paint(Canvas canvas, Size size) {
    const leftWidth = 44.0;
    const rightWidth = 40.0;
    const bottomHeight = 28.0;
    final ticks = data.leftTicks.length;
    if (ticks < 2 || data.leftSeries.length < 2) {
      return;
    }
    final plot = Rect.fromLTWH(
      leftWidth,
      8,
      size.width - leftWidth - rightWidth,
      size.height - bottomHeight - 8,
    );
    final text = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i < ticks; i++) {
      final y = plot.top + plot.height * i / (ticks - 1);
      _paintLabel(text, canvas, data.leftTicks[i], 0, y, leftWidth - 4);
      _paintLabel(
        text,
        canvas,
        i < data.rightTicks.length ? data.rightTicks[i] : '',
        plot.right + 8,
        y,
        rightWidth - 8,
      );
      _dash(canvas, Offset(plot.left, y), Offset(plot.right, y));
    }
    _series(canvas, plot, data.leftSeries, valueColor);
    _series(canvas, plot, data.rightSeries, changeColor);
    if (data.years.isEmpty) {
      return;
    }
    final yearGap =
        data.years.length == 1 ? 0.0 : plot.width / (data.years.length - 1);
    for (var i = 0; i < data.years.length; i++) {
      text.text = TextSpan(
        text: data.years[i],
        style: TextStyle(color: axisColor, fontSize: 12, height: 1.3),
      );
      text.layout();
      text.paint(
        canvas,
        Offset(plot.left + yearGap * i - text.width / 2, plot.bottom + 8),
      );
    }
  }

  void _paintLabel(
    TextPainter text,
    Canvas canvas,
    String label,
    double x,
    double y,
    double width,
  ) {
    text.text = TextSpan(
      text: label,
      style: TextStyle(color: axisColor, fontSize: 12, height: 1.3),
    );
    text.layout(maxWidth: width);
    text.paint(canvas, Offset(x, y - text.height / 2));
  }

  void _dash(Canvas canvas, Offset start, Offset end) {
    const dash = 3.0;
    const gap = 3.0;
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    var x = start.dx;
    while (x < end.dx) {
      final next = (x + dash).clamp(start.dx, end.dx);
      canvas.drawLine(Offset(x, start.dy), Offset(next, start.dy), paint);
      x += dash + gap;
    }
  }

  void _series(Canvas canvas, Rect plot, List<double> values, Color color) {
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final span = maxValue == minValue ? 1.0 : maxValue - minValue;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = plot.left + plot.width * i / (values.length - 1);
      final y = plot.bottom - ((values[i] - minValue) / span) * plot.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MSXQuotaMacroPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.axisColor != axisColor ||
        oldDelegate.valueColor != valueColor ||
        oldDelegate.changeColor != changeColor;
  }
}

Color _trendColor(BuildContext context, double changePercent) {
  if (changePercent > 0) {
    return context.cvColors().positive;
  }
  if (changePercent < 0) {
    return context.cvColors().negative;
  }
  return context.cvColors().textFirst;
}

String _macroValueLabel(Lt l10n, MSXQuotaMacroKind kind) {
  switch (kind) {
    case MSXQuotaMacroKind.retail:
      return l10n.quota_macro_retail_value;
    case MSXQuotaMacroKind.cpi:
      return l10n.quota_macro_cpi_value;
    case MSXQuotaMacroKind.nonfarm:
      return l10n.quota_macro_nonfarm_value;
    case MSXQuotaMacroKind.pce:
      return l10n.quota_macro_pce_value;
  }
}

String _macroChangeLabel(Lt l10n, MSXQuotaMacroKind kind) {
  switch (kind) {
    case MSXQuotaMacroKind.retail:
      return l10n.quota_macro_retail_mom;
    case MSXQuotaMacroKind.cpi:
      return l10n.quota_macro_cpi_mom;
    case MSXQuotaMacroKind.nonfarm:
      return l10n.quota_macro_nonfarm_mom;
    case MSXQuotaMacroKind.pce:
      return l10n.quota_macro_pce_mom;
  }
}
