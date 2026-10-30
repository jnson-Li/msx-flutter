import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// 涨跌方向，决定价格与涨跌幅颜色，跟随用户涨跌色偏好
enum MSXQuoteTrend { up, down, flat }

/// 行情指标；文案由组件按语言渲染，数值由调用方格式化后传入
enum MSXStockQuoteMetric {
  /// 最高
  high,

  /// 今开
  open,

  /// 最低
  low,

  /// 昨收
  prevClose,

  /// 成交额
  turnover,

  /// 成交量
  volume,

  /// 换手率
  turnoverRate,

  /// 52周最高
  week52High,

  /// 52周最低
  week52Low,

  /// 历史最高
  allTimeHigh,

  /// 历史最低
  allTimeLow,

  /// 市盈率(TTM)
  peTtm,

  /// 市盈率(静)
  peStatic,

  /// 市净率
  pb,

  /// 委比
  bidAskRatio,

  /// 量比
  volumeRatio,

  /// 平均价
  avgPrice,

  /// 股息率(TTM)
  dividendYieldTtm,

  /// 总市值
  marketCap,

  /// 总股本
  totalShares,

  /// 流通值
  floatCap,

  /// 流通股
  floatShares,

  /// 振幅
  amplitude,

  /// 股息(TTM)
  dividendTtm,
}

/// 行情数据；数值均为格式化后的字符串，精度与单位由调用方决定
class MSXStockQuoteData {
  const MSXStockQuoteData({
    required this.price,
    this.fiatPrice,
    this.changePercent,
    this.trend = MSXQuoteTrend.flat,
    this.metrics = const {},
  });

  /// 最新价，如 228.72
  final String price;

  /// 法币折算价，如 ≈$228.72
  final String? fiatPrice;

  /// 涨跌幅，如 +0.59%
  final String? changePercent;

  final MSXQuoteTrend trend;

  /// 指标数值；未传的指标展示占位符
  final Map<MSXStockQuoteMetric, String> metrics;
}

/// 盘前、盘后等延长时段的行情摘要
class MSXStockExtendedQuote {
  const MSXStockExtendedQuote({
    required this.session,
    required this.price,
    required this.time,
    this.currency,
    this.change,
    this.changePercent,
    this.trend = MSXQuoteTrend.flat,
    this.timeZoneLabel,
    this.deviceEasternClock = false,
  });

  /// 时段，文案复用交易时段标签
  final MSXMarketSession session;

  /// 延长时段价格，如 226.04
  final String price;

  /// 计价单位，紧跟价格展示，如 USD
  final String? currency;

  /// 涨跌额，如 -0.03
  final String? change;

  /// 涨跌幅，如 -0.01%
  final String? changePercent;

  final MSXQuoteTrend trend;

  /// 行情时间，如 11:14。[deviceEasternClock] 为 true 时不使用。
  final String time;

  /// 时区文案；为空时使用本地化的美东时间
  final String? timeZoneLabel;

  /// 为 true 时右侧时刻用设备当前时间换算美东，并按分钟刷新。
  final bool deviceEasternClock;
}

/// 股票行情信息：最新价与当日行情，可展开三列指标，底部展示延长时段摘要
///
/// [expanded] 为初始展开状态；传入 [onExpandedChanged] 时由外部控制展开，
/// 否则点击箭头在组件内部切换。
class MSXStockQuoteInfo extends StatefulWidget {
  const MSXStockQuoteInfo({
    super.key,
    required this.data,
    this.extendedQuote,
    this.expanded = false,
    this.onExpandedChanged,
    this.priceBasisSelector,
    this.now,
  });

  final MSXStockQuoteData data;

  /// 合约竖屏放在最新价上方。现货不传，行情块保持原样。
  final Widget? priceBasisSelector;

  /// 为空时不展示延长时段摘要行
  final MSXStockExtendedQuote? extendedQuote;

  final bool expanded;

  final ValueChanged<bool>? onExpandedChanged;

  /// 延长时段右侧时钟。为空时用设备当前时间，只在
  /// [MSXStockExtendedQuote.deviceEasternClock] 为 true 时使用。
  final DateTime Function()? now;

  static const rootKey = Key('msx_stock_quote_info');
  static const priceKey = Key('msx_stock_quote_info_price');
  static const subPriceKey = Key('msx_stock_quote_info_sub_price');
  static const detailKey = Key('msx_stock_quote_info_detail');
  static const toggleKey = Key('msx_stock_quote_info_toggle');
  static const toggleIconKey = Key('msx_stock_quote_info_toggle_icon');
  static const extendedKey = Key('msx_stock_quote_info_extended');
  static const extendedTimeKey = Key('msx_stock_quote_info_extended_time');

  static Key metricKey(MSXStockQuoteMetric metric) =>
      ValueKey('msx_stock_quote_info_${metric.name}');

  static const placeholder = '--';
  static const lineHeight = 1.3;
  static const toggleIconSize = MSXUIConstants.px_16;

  /// 价格右侧两列当日行情
  static const briefColumns = [
    [MSXStockQuoteMetric.high, MSXStockQuoteMetric.open],
    [MSXStockQuoteMetric.low, MSXStockQuoteMetric.prevClose],
  ];

  /// 展开后的三列指标，顺序与设计稿一致
  static const detailColumns = [
    [
      MSXStockQuoteMetric.turnover,
      MSXStockQuoteMetric.volume,
      MSXStockQuoteMetric.turnoverRate,
      MSXStockQuoteMetric.week52High,
      MSXStockQuoteMetric.week52Low,
      MSXStockQuoteMetric.allTimeHigh,
      MSXStockQuoteMetric.allTimeLow,
    ],
    [
      MSXStockQuoteMetric.peTtm,
      MSXStockQuoteMetric.peStatic,
      MSXStockQuoteMetric.pb,
      MSXStockQuoteMetric.bidAskRatio,
      MSXStockQuoteMetric.volumeRatio,
      MSXStockQuoteMetric.avgPrice,
      MSXStockQuoteMetric.dividendYieldTtm,
    ],
    [
      MSXStockQuoteMetric.marketCap,
      MSXStockQuoteMetric.totalShares,
      MSXStockQuoteMetric.floatCap,
      MSXStockQuoteMetric.floatShares,
      MSXStockQuoteMetric.amplitude,
      MSXStockQuoteMetric.dividendTtm,
    ],
  ];

  static String labelOf(MSXStockQuoteMetric metric, Lt l10n) {
    switch (metric) {
      case MSXStockQuoteMetric.high:
        return l10n.stock_quote_high;
      case MSXStockQuoteMetric.open:
        return l10n.stock_quote_open;
      case MSXStockQuoteMetric.low:
        return l10n.stock_quote_low;
      case MSXStockQuoteMetric.prevClose:
        return l10n.stock_quote_prev_close;
      case MSXStockQuoteMetric.turnover:
        return l10n.stock_quote_turnover;
      case MSXStockQuoteMetric.volume:
        return l10n.stock_quote_volume;
      case MSXStockQuoteMetric.turnoverRate:
        return l10n.stock_quote_turnover_rate;
      case MSXStockQuoteMetric.week52High:
        return l10n.stock_quote_52w_high;
      case MSXStockQuoteMetric.week52Low:
        return l10n.stock_quote_52w_low;
      case MSXStockQuoteMetric.allTimeHigh:
        return l10n.stock_quote_all_time_high;
      case MSXStockQuoteMetric.allTimeLow:
        return l10n.stock_quote_all_time_low;
      case MSXStockQuoteMetric.peTtm:
        return l10n.stock_quote_pe_ttm;
      case MSXStockQuoteMetric.peStatic:
        return l10n.stock_quote_pe_static;
      case MSXStockQuoteMetric.pb:
        return l10n.stock_quote_pb;
      case MSXStockQuoteMetric.bidAskRatio:
        return l10n.stock_quote_bid_ask_ratio;
      case MSXStockQuoteMetric.volumeRatio:
        return l10n.stock_quote_volume_ratio;
      case MSXStockQuoteMetric.avgPrice:
        return l10n.stock_quote_avg_price;
      case MSXStockQuoteMetric.dividendYieldTtm:
        return l10n.stock_quote_dividend_yield_ttm;
      case MSXStockQuoteMetric.marketCap:
        return l10n.stock_quote_market_cap;
      case MSXStockQuoteMetric.totalShares:
        return l10n.stock_quote_total_shares;
      case MSXStockQuoteMetric.floatCap:
        return l10n.stock_quote_float_cap;
      case MSXStockQuoteMetric.floatShares:
        return l10n.stock_quote_float_shares;
      case MSXStockQuoteMetric.amplitude:
        return l10n.stock_quote_amplitude;
      case MSXStockQuoteMetric.dividendTtm:
        return l10n.stock_quote_dividend_ttm;
    }
  }

  /// 涨用 positive、跌用 negative，平盘用主文字色
  static Color trendColor(MSXQuoteTrend trend, MSXColors colors) {
    switch (trend) {
      case MSXQuoteTrend.up:
        return colors.positive;
      case MSXQuoteTrend.down:
        return colors.negative;
      case MSXQuoteTrend.flat:
        return colors.textFirst;
    }
  }

  /// 摘要格式对齐设计稿：「盘前 226.04USD  -0.03  -0.01%」
  static String extendedSummaryOf(MSXStockExtendedQuote quote, Lt l10n) {
    final buffer = StringBuffer()
      ..write(MSXMarketSessionTag.labelOf(quote.session, l10n))
      ..write(' ')
      ..write(quote.price)
      ..write(quote.currency ?? '');
    if (quote.change != null && quote.change!.isNotEmpty) {
      buffer.write('  ${quote.change}');
    }
    if (quote.changePercent != null && quote.changePercent!.isNotEmpty) {
      buffer.write('  ${quote.changePercent}');
    }
    return buffer.toString();
  }

  static String extendedTimeOf(MSXStockExtendedQuote quote, Lt l10n) {
    final zone = quote.timeZoneLabel ?? l10n.stock_quote_us_eastern_time;
    return zone.isEmpty ? quote.time : '${quote.time} $zone';
  }

  @override
  State<MSXStockQuoteInfo> createState() => _MSXStockQuoteInfoState();
}

class _MSXStockQuoteInfoState extends State<MSXStockQuoteInfo> {
  late bool _expanded = widget.expanded;

  @override
  void didUpdateWidget(MSXStockQuoteInfo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded != widget.expanded) {
      _expanded = widget.expanded;
    }
  }

  void _onToggle() {
    final next = !_expanded;
    if (widget.onExpandedChanged != null) {
      widget.onExpandedChanged!(next);
    } else if (mounted) {
      setState(() => _expanded = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final labelStyle = colors.textSecond.s10W400.copyWith(
      height: MSXStockQuoteInfo.lineHeight,
    );
    final valueStyle = colors.textFirst.s10W400.copyWith(
      height: MSXStockQuoteInfo.lineHeight,
    );
    final extended = widget.extendedQuote;

    // 整块背景 + 底部分割线。价格、指标和箭头整区可点，左右留白也算在点击范围内。
    // 展开时收起，收起时展开。底部时段行不参与切换。
    return Container(
      key: MSXStockQuoteInfo.rootKey,
      decoration: BoxDecoration(
        color: colors.bgFirst,
        border: Border(bottom: BorderSide(color: colors.borderBorder)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            key: MSXStockQuoteInfo.toggleKey,
            behavior: HitTestBehavior.opaque,
            onTap: _onToggle,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                MSXUIConstants.spacing16,
                MSXUIConstants.spacing12,
                MSXUIConstants.spacing16,
                extended == null ? MSXUIConstants.spacing12 : 0,
              ),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _columns(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _price(colors, labelStyle),
                    for (final column in MSXStockQuoteInfo.briefColumns)
                      _metricColumn(
                        column,
                        l10n,
                        labelStyle,
                        valueStyle,
                        MSXUIConstants.spacing4,
                      ),
                  ],
                ),
                // 展开时插入三列指标，高度变化带过渡
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: _expanded
                      ? Padding(
                          key: MSXStockQuoteInfo.detailKey,
                          padding: const EdgeInsets.only(
                            top: MSXUIConstants.spacing8,
                          ),
                          child: _columns(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final column
                                  in MSXStockQuoteInfo.detailColumns)
                                _metricColumn(
                                  column,
                                  l10n,
                                  labelStyle,
                                  valueStyle,
                                  MSXUIConstants.spacing8,
                                ),
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                const SizedBox(height: MSXUIConstants.spacing8),
                _toggle(colors),
              ],
            ),
            ),
          ),
          if (extended != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MSXUIConstants.spacing16,
                MSXUIConstants.spacing8,
                MSXUIConstants.spacing16,
                MSXUIConstants.spacing12,
              ),
              child: _extendedRow(extended, colors, l10n, labelStyle),
            ),
        ],
      ),
    );
  }

  /// 等宽三列，列间距 8
  Widget _columns({
    required CrossAxisAlignment crossAxisAlignment,
    required List<Widget> children,
  }) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(const SizedBox(width: MSXUIConstants.spacing8));
      }
      items.add(Expanded(child: children[i]));
    }
    return Row(crossAxisAlignment: crossAxisAlignment, children: items);
  }

  /// 最新价 20 semibold；下方法币折算价为次级色，涨跌幅跟随涨跌色
  Widget _price(MSXColors colors, TextStyle labelStyle) {
    final data = widget.data;
    final trendColor = MSXStockQuoteInfo.trendColor(data.trend, colors);
    final fiat = data.fiatPrice;
    final percent = data.changePercent;
    final hasFiat = fiat != null && fiat.isNotEmpty;
    final hasPercent = percent != null && percent.isNotEmpty;
    final selector = widget.priceBasisSelector;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selector != null) selector,
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            data.price.isEmpty ? MSXStockQuoteInfo.placeholder : data.price,
            key: MSXStockQuoteInfo.priceKey,
            maxLines: 1,
            style: trendColor.s20W600.copyWith(
              height: MSXStockQuoteInfo.lineHeight,
            ),
          ),
        ),
        if (hasFiat || hasPercent)
          Text.rich(
            TextSpan(
              children: [
                if (hasFiat) TextSpan(text: fiat, style: labelStyle),
                if (hasFiat && hasPercent) const TextSpan(text: ' '),
                if (hasPercent)
                  TextSpan(
                    text: percent,
                    style: trendColor.s10W400.copyWith(
                      height: MSXStockQuoteInfo.lineHeight,
                    ),
                  ),
              ],
            ),
            key: MSXStockQuoteInfo.subPriceKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
      ],
    );
  }

  Widget _metricColumn(
    List<MSXStockQuoteMetric> metrics,
    Lt l10n,
    TextStyle labelStyle,
    TextStyle valueStyle,
    double gap,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < metrics.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          _metricRow(metrics[i], l10n, labelStyle, valueStyle),
        ],
      ],
    );
  }

  /// 左标签右数值；空间不足时只压缩标签，数值保持完整
  Widget _metricRow(
    MSXStockQuoteMetric metric,
    Lt l10n,
    TextStyle labelStyle,
    TextStyle valueStyle,
  ) {
    final value = widget.data.metrics[metric];
    return Row(
      key: MSXStockQuoteInfo.metricKey(metric),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            MSXStockQuoteInfo.labelOf(metric, l10n),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        ),
        const SizedBox(width: MSXUIConstants.spacing4),
        Text(
          value == null || value.isEmpty
              ? MSXStockQuoteInfo.placeholder
              : value,
          maxLines: 1,
          softWrap: false,
          style: valueStyle,
        ),
      ],
    );
  }

  /// 居中箭头，只表示当前是展开还是收起。点击由上方整块行情区域处理。
  Widget _toggle(MSXColors colors) {
    return Center(
      child: SvgPicture.asset(
        _expanded
            ? ImagesIconAsset.assetSvgChevronUp
            : ImagesIconAsset.assetSvgChevronDown,
        key: MSXStockQuoteInfo.toggleIconKey,
        width: MSXStockQuoteInfo.toggleIconSize,
        height: MSXStockQuoteInfo.toggleIconSize,
        colorFilter: ColorFilter.mode(colors.textSecond, BlendMode.srcIn),
      ),
    );
  }

  /// 左侧摘要跟随涨跌色并在空间不足时省略，右侧时间靠右。
  /// 休市不展示时刻和美东时间，避免定时器空转；左侧休市摘要保留。
  Widget _extendedRow(
    MSXStockExtendedQuote quote,
    MSXColors colors,
    Lt l10n,
    TextStyle labelStyle,
  ) {
    final showClock = quote.session != MSXMarketSession.closed;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            MSXStockQuoteInfo.extendedSummaryOf(quote, l10n),
            key: MSXStockQuoteInfo.extendedKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MSXStockQuoteInfo.trendColor(quote.trend, colors)
                .s10W400
                .copyWith(height: MSXStockQuoteInfo.lineHeight),
          ),
        ),
        if (showClock) ...[
          const SizedBox(width: MSXUIConstants.spacing4),
          quote.deviceEasternClock
              ? _DeviceEasternClock(
                  style: labelStyle,
                  zone: quote.timeZoneLabel ?? l10n.stock_quote_us_eastern_time,
                  now: widget.now,
                )
              : Text(
                  MSXStockQuoteInfo.extendedTimeOf(quote, l10n),
                  key: MSXStockQuoteInfo.extendedTimeKey,
                  maxLines: 1,
                  softWrap: false,
                  style: labelStyle,
                ),
        ],
      ],
    );
  }
}

/// 延长时段右侧时钟：设备当前时间换算成美东 HH:mm，不读行情时间戳。
/// 到下一分钟刷新一次，组件销毁时取消定时器。
class _DeviceEasternClock extends StatefulWidget {
  const _DeviceEasternClock({
    required this.style,
    required this.zone,
    this.now,
  });

  final TextStyle style;
  final String zone;
  final DateTime Function()? now;

  @override
  State<_DeviceEasternClock> createState() => _DeviceEasternClockState();
}

class _DeviceEasternClockState extends State<_DeviceEasternClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  DateTime _now() => widget.now?.call() ?? DateTime.now();

  /// 按设备时钟的下一分钟对齐。美东偏移是整小时，分钟和这里一致。
  void _arm() {
    _timer?.cancel();
    final wait = MSXMarketSessionSchedule.easternClockRefreshDelay(_now());
    _timer = Timer(wait, () {
      if (!mounted) {
        return;
      }
      setState(() {});
      _arm();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clock = MSXMarketSessionSchedule.easternClock(_now());
    final text = widget.zone.isEmpty ? clock : '$clock ${widget.zone}';
    return Text(
      text,
      key: MSXStockQuoteInfo.extendedTimeKey,
      maxLines: 1,
      softWrap: false,
      style: widget.style,
    );
  }
}
