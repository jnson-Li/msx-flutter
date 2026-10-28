import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params_state.dart';
import 'package:msx/main.dart';
import 'package:k_chart/chart_translations.dart';
import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/entity/index.dart';
import 'package:k_chart/k_chart_widget.dart';
import 'package:k_chart/renderer/index.dart';

class MSXKlineChartWidget extends ConsumerWidget {
  const MSXKlineChartWidget({
    super.key,
    this.totalHeight,
    this.mainChartHeight,
    this.singleSecondaryChartHeight = 64,
    this.useRawGesture = true,
    this.selectedInterval,
    this.isLoading = true,
    this.secondaryCharts,
    this.drawingLineController,
    this.currentLineController,
    this.drawingLineConfig,
    this.pricePrecision,
    this.klineDatas,
    this.buyer1stPrice,
    this.seller1stPrice,
    this.historyOrders,
    this.currentOrders,
    this.currentPositions,
    this.onLoadMore,
    this.onCrossLinePriceChange,
    this.priceFormat,
  });

  /// 总高度
  final double? totalHeight;

  /// 主表高度
  final double? mainChartHeight;

  /// 单个副图高度
  final double singleSecondaryChartHeight;

  /// 使用 `RawGestureDetector` 做手势判定
  final bool useRawGesture;

  /// 选择的时间间隔
  final MSXKlineInterval? selectedInterval;

  /// 是否是loading状态
  final bool isLoading;

  // 需要展示副图的的指标
  final List<SecondaryState>? secondaryCharts;

  /// 画线控制器
  final DrawingLineController? drawingLineController;

  /// 当前画线控制器
  final DrawingCurrentLineController? currentLineController;

  /// 画线配置
  final DrawingLineConfig? drawingLineConfig;

  /// 价格精度
  final int? pricePrecision;

  /// K线数据
  final List<KLineEntity>? klineDatas;

  /// 买1价
  final double? buyer1stPrice;

  /// 卖1价
  final double? seller1stPrice;

  /// 历史买卖订单
  final List<HistoryOrderEntity>? historyOrders;

  /// 当前委托订单
  final List<CurrentOrderEntity>? currentOrders;

  /// 当前持仓以及浮盈
  final List<PositionEntity>? currentPositions;

  /// K线加载历史
  final VoidCallback? onLoadMore;

  /// 十字星价格变化回调
  final ValueChanged<double?>? onCrossLinePriceChange;

  final I18nNumFormat? priceFormat;

  final bool showSecondary = true;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mKlineParamsProviderWatcher = ref.watch(klineParamsProvider);
    final mKlineIndicatorParamsProviderWatcher =
        ref.watch(klineIndicatorParamsProvider);
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final isDark = ref.watch(appInfoProvider)?.themeMode == "dark";
    var candleType = CandleType.Default;
    switch (mKlineParamsProviderWatcher?.klineLand) {
      case 1:
        candleType = CandleType.upStroke;
        break;
      case 2:
        candleType = CandleType.downStroke;
        break;
    }
    final depthPriceDisplay =
        mKlineParamsProviderWatcher?.depthPriceDisplay ?? false;
    final supportZoomToLine = mKlineParamsProviderWatcher?.scaleStyle == 1;
    final charStyle = ChartStyle();
    charStyle.mainChartStyle.showTimePeriodCountDown =
        mKlineParamsProviderWatcher?.countdownDisplay ?? true;
    charStyle.mainChartStyle.showNowPrice =
        mKlineParamsProviderWatcher?.lastPriceDisplay ?? true;
    charStyle.mainChartStyle.showCurrentOrder =
        mKlineParamsProviderWatcher?.currentEntrustDisplay ?? false;
    charStyle.mainChartStyle.showHistoryOrder =
        mKlineParamsProviderWatcher?.historyEntrustDisplay ?? false;
    charStyle.mainChartStyle.showPosition =
        mKlineParamsProviderWatcher?.holdPosDisplay ?? false;
    if (mKlineIndicatorParamsProviderWatcher != null) {
      charStyle.mainChartStyle = MSXKlineIndicatorSettingsUtils.initMainChartStyle(
          charStyle.mainChartStyle,
          mKlineIndicatorParamsProviderWatcher.ma,
          mKlineIndicatorParamsProviderWatcher.ema,
          mKlineIndicatorParamsProviderWatcher.boll,
          mKlineIndicatorParamsProviderWatcher.sar);
      charStyle.secondaryChartStyle =
          MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
              charStyle.secondaryChartStyle,
              mKlineIndicatorParamsProviderWatcher.macd,
              mKlineIndicatorParamsProviderWatcher.kdj,
              mKlineIndicatorParamsProviderWatcher.rsi,
              mKlineIndicatorParamsProviderWatcher.wr,
              mKlineIndicatorParamsProviderWatcher.obv,
              mKlineIndicatorParamsProviderWatcher.stochRSI);
    }
    final selectedMainStates = mKlineDataParamsWatcher?.mainStates ?? [];
    final selectedSecondaryStates =
        mKlineDataParamsWatcher?.secondaryStates ?? [];
    charStyle.mainChartStyle.defaultTextStyle =
        context.h6().copyWith(height: 1.0);
    charStyle.secondaryChartStyle.defaultTextStyle =
        context.h6().copyWith(height: 1.0);
    var depthColors =
        isDark ? DepthChartColors.dark() : DepthChartColors.light();
    depthColors.depthBuyColor = context.cvColors().positive;
    depthColors.depthSellColor = context.cvColors().negative;
    depthColors.defaultTextStyle = context.h6();
    final chartColors = isDark ? ChartColors.dark() : ChartColors.light();
    chartColors.upColor = context.cvColors().positive;
    chartColors.dnColor = context.cvColors().negative;
    chartColors.infoWindowUpColor = context.cvColors().positive;
    chartColors.infoWindowDnColor = context.cvColors().negative;
    chartColors.bgColor = context.cvColors().bgFirst;
    chartColors.nowPriceUpColor = context.cvColors().borderInput;
    chartColors.nowPriceDnColor = context.cvColors().borderInput;
    chartColors.nowPriceRectFillColor = context.cvColors().bgFirst;
    chartColors.nowPriceTextColor = context.cvColors().textFirst;
    chartColors.hCrossColor = context.cvColors().textInverseTertiary;
    chartColors.vCrossColor = context.cvColors().textInverseTertiary;
    // 十字星中心点颜色
    chartColors.crossCenterPointColor = context.cvColors().orange;

    return KChartWidget(
      klineDatas,
      buyer1stPrice: depthPriceDisplay ? buyer1stPrice : null,
      seller1stPrice: depthPriceDisplay ? seller1stPrice : null,
      onLoadMore: (end) {
        if (end) {
          return;
        }
        if (isLoading) {
          return;
        }
        onLoadMore?.call();
      },
      onCrossLinePriceChange: onCrossLinePriceChange,
      historyOrders: historyOrders,
      currentOrders: currentOrders,
      currentPositions: currentPositions,
      supportZoomToLine: supportZoomToLine,
      totalHeight: totalHeight,
      mainChartHeight: mainChartHeight,
      isLine: selectedInterval == MSXKlineInterval.minute1k,
      mainCharts: selectedMainStates,
      secondaryCharts: secondaryCharts ?? selectedSecondaryStates,
      priceNumFormat: priceFormat ?? (number) {
        return number
                .toDecimalString(
                    minDigits: pricePrecision ?? 0, scale: pricePrecision ?? 18)
                ?.toIndentString() ??
            '-';
      },
      fixedNumFormat: (number, fixedPrecision) {
        return number
                .toAbbreviationString(minDigits: fixedPrecision, scale: fixedPrecision) ??
            '-';
      },
      // 浮窗涨跌幅按两位四舍五入，价格、成交量及指标继续使用各自格式。
      percentNumFormat: (number) => number.toDecimalString(
          minDigits: 2, scale: 2, mode: MSXRoundingMode.round) ?? '-',
      timePeriodMilliseconds: selectedInterval?.millisecondsRefreshTime(),
      showYear: (selectedInterval?.millisecondsRefreshTime() ?? 0) > MSXKlineInterval.hour12.millisecondsRefreshTime(),
      translation: ChartTranslations(
        date: context.l10n().k_line_chart_date,
        open: context.l10n().k_line_chart_open,
        high: context.l10n().k_line_chart_high,
        low: context.l10n().k_line_chart_low,
        close: context.l10n().k_line_chart_close,
        changeAmount: context.l10n().k_line_chart_change,
        change: context.l10n().k_line_chart_change_rate,
        amount: context.l10n().k_line_chart_amount,
        buy: context.l10n().flutter_buy_short,
        sell: context.l10n().flutter_sell_short,
      ),
      candleType: candleType,
      chartStyle: charStyle,
      chartColors: chartColors,
      loadingWidget: isLoading
          ? Center(
              child: SizedBox(
                width: 15,
                height: 15,
                child: CircularProgressIndicator(
                  strokeWidth: 2.0,
                  color: context.cvColors().main,
                ),
              ),
            )
          : null,
      singleSecondaryChartHeight: singleSecondaryChartHeight,
      drawingLineController: drawingLineController,
      currentLineController: currentLineController,
      drawingLineConfig: drawingLineConfig,
      useRawGesture: useRawGesture,
    );
  }
}
