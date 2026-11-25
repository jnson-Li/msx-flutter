import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_chart_slot.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_chart_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_time_interval_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_multi_selector_tab_widget.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:msx/generated/jc_assets.dart';

typedef IntervalSelectedCallback = void Function(MSXKlineInterval);
typedef IntCallback = void Function(int);

class MSXKChartMainWidget extends ConsumerStatefulWidget {
  const MSXKChartMainWidget({
    super.key,
    required this.marketType,
    this.controller,
    required this.chartHeight,
    required this.secondaryChartCount,
    required this.isShowKChart,
    required this.klineDatas,
    required this.bidEntitys,
    required this.askEntitys,
    this.selectedInterval,
    this.pricePrecision,
    this.isLoading = true,
    this.showDepthChart = true,
    this.historyOrders,
    this.currentOrders,
    this.currentPositions,
    this.onSelectedInterval,
    this.onLoadMore,
    this.onDepthChart,
    this.onSetting,
    this.onFullScreen,
    this.onSortIntervals,
    this.priceFormat,
    this.onCrossLinePriceChange,
    this.buyer1stPrice,
    this.seller1stPrice,
  });

  /// 市场类型
  final MSXKlineMarketType marketType;

  /// 画线控制器
  final DrawingLineController? controller;

  /// 高度
  final double chartHeight;

  /// 次级图表数量
  final int secondaryChartCount;

  /// 是否显示K线图，否为深度图
  final bool isShowKChart;

  /// K线数据
  final List<KLineEntity>? klineDatas;

  final List<DepthEntity>? bidEntitys;
  final List<DepthEntity>? askEntitys;

  /// 选择的时间间隔
  final MSXKlineInterval? selectedInterval;

  /// 价格精度
  final int? pricePrecision;

  /// 是否正在加载数据
  final bool isLoading;

  final bool showDepthChart;

  // 历史买卖订单
  final List<HistoryOrderEntity>? historyOrders;

  // 当前委托订单
  final List<CurrentOrderEntity>? currentOrders;

  // 当前持仓以及浮盈
  final List<PositionEntity>? currentPositions;

  /// 时间间隔选择
  final IntervalSelectedCallback? onSelectedInterval;

  /// K线加载历史
  final VoidCallback? onLoadMore;

  /// 切换深度图
  final VoidCallback? onDepthChart;

  /// 设置
  final VoidCallback? onSetting;

  /// 全屏
  final VoidCallback? onFullScreen;

  /// 时间间隔排序
  final VoidCallback? onSortIntervals;

  /// 价格格式化方法
  final I18nNumFormat? priceFormat;

  /// 交易图表沿用既有买卖一价与十字线回填入口；详情页不传时保持原行为。
  final double? buyer1stPrice;
  final double? seller1stPrice;
  final ValueChanged<double?>? onCrossLinePriceChange;

  @override
  ConsumerState<MSXKChartMainWidget> createState() => MSX_KChartMainWidgetState();
}

class MSXKChartUtils {
  static String mainStateName(MainState state) {
    switch (state) {
      case MainState.MA:
        return 'MA';
      case MainState.EMA:
        return 'EMA';
      case MainState.BOLL:
        return 'BOLL';
      case MainState.SAR:
        return 'SAR';
    }
  }

  static String secondaryStateName(SecondaryState state) {
    switch (state) {
      case SecondaryState.VOL:
        return 'VOLUME';
      case SecondaryState.MACD:
        return 'MACD';
      case SecondaryState.KDJ:
        return 'KDJ';
      case SecondaryState.RSI:
        return 'RSI';
      case SecondaryState.WR:
        return 'WR';
      case SecondaryState.OBV:
        return 'OBV';
      case SecondaryState.StochRSI:
        return 'StochRSI';
    }
  }
}

class MSX_KChartMainWidgetState extends ConsumerState<MSXKChartMainWidget> {
  /// 主表选项
  static const List<MainState> _mainStates = [
    MainState.MA,
    MainState.EMA,
    MainState.BOLL,
    MainState.SAR,
  ];

  /// 次表选项
  static const List<SecondaryState> _secondaryStates = [
    SecondaryState.VOL,
    SecondaryState.MACD,
    SecondaryState.KDJ,
    SecondaryState.RSI,
    SecondaryState.WR,
    SecondaryState.OBV,
    SecondaryState.StochRSI,
  ];

  @override
  Widget build(BuildContext context) {
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final selectedMainStates = mKlineDataParamsWatcher?.mainStates ?? [];
    final selectedSecondaryStates =
        mKlineDataParamsWatcher?.secondaryStates ?? [];

    return Column(
      children: [
        Container(
          height: msxKlineIntervalBarHeight,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                  width: 0.5,
                  color: context.cvColors().borderSubtle,
                  style: BorderStyle.solid),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _timeIntervalWidget(),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Visibility(
                    visible: widget.showDepthChart,
                    child: InkWell(
                      onTap: widget.onDepthChart,
                      child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxKDepthChart,
                              noDark: true),
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                              widget.isShowKChart
                                  ? context.cvColors().textThird
                                  : context.cvColors().textFirst,
                              BlendMode.srcATop)),
                    ),
                  ),
                  InkWell(
                    onTap: widget.onSetting,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16),
                      child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxKSetting,
                              noDark: true),
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textThird,
                              BlendMode.srcATop)),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
        widget.isShowKChart ? _klineChartWidget() : _depthWidget(),
        Offstage(
          offstage:
              !(widget.isShowKChart && widget.klineDatas?.isNotEmpty == true),
          child: Container(
            height: msxKlineIndicatorBarHeight,
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                    width: 0.5,
                    color: context.cvColors().borderSubtle,
                    style: BorderStyle.solid),
                bottom: BorderSide(
                    width: 0.5,
                    color: context.cvColors().borderSubtle,
                    style: BorderStyle.solid),
              ),
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: MSXMultiSelectorTabWidget(
                    normalTextStyle: context.cvColors().textThird.s10W400,
                    selectedTextStyle: context.cvColors().textFirst.s10W600,
                    options: _mainStates
                        .map((e) => MSXKChartUtils.mainStateName(e))
                        .toList(),
                    selectedOptions: selectedMainStates
                        .map((e) => MSXKChartUtils.mainStateName(e))
                        .toList(),
                    onSelectOptionIndexs: (items) {
                      final states = items.map((e) => _mainStates[e]).toList();
                      final paramsState =
                          ref.read(klineDataParamsProvider.notifier);
                      paramsState.updateMainStates(states);
                    },
                  ),
                ),
                Container(
                    width: 1,
                    height: 12,
                    color: context.cvColors().borderGutter),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: MSXMultiSelectorTabWidget(
                        normalTextStyle:
                            context.cvColors().textThird.s10W400,
                        selectedTextStyle:
                            context.cvColors().textFirst.s10W600,
                        options: _secondaryStates
                            .map((e) => MSXKChartUtils.secondaryStateName(e))
                            .toList(),
                        selectedOptions: selectedSecondaryStates
                            .map((e) => MSXKChartUtils.secondaryStateName(e))
                            .toList(),
                        onSelectOptionIndexs: (items) {
                          final states =
                              items.map((e) => _secondaryStates[e]).toList();
                          final paramsState =
                              ref.read(klineDataParamsProvider.notifier);
                          paramsState.updateSecondaryStates(states);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 时间间隔选择
  Widget _timeIntervalWidget() {
    return MSXKlineTimeIntervalWidget(
      marketType: widget.marketType,
      showSelectedInterval: widget.isShowKChart,
      onSelectedInterval: widget.onSelectedInterval,
      onSortIntervals: widget.onSortIntervals,
      selectedInterval: widget.selectedInterval,
    );
  }

  /// k线图
  Widget _klineChartWidget() {
    final secondaryHeight =
        msxKlineSecondaryPaneHeight * widget.secondaryChartCount;

    return SizedBox(
      width: double.infinity,
      height: widget.chartHeight + secondaryHeight,
      child: Stack(
        children: [
          MSXKlineChartWidget(
            mainChartHeight: widget.chartHeight,
            selectedInterval: widget.selectedInterval,
            isLoading: widget.isLoading,
            drawingLineController: widget.controller,
            pricePrecision: widget.pricePrecision,
            klineDatas: widget.klineDatas,
            buyer1stPrice:
                widget.bidEntitys?.lastOrNull?.price ?? widget.buyer1stPrice,
            seller1stPrice:
                widget.askEntitys?.firstOrNull?.price ?? widget.seller1stPrice,
            historyOrders: widget.historyOrders,
            currentOrders: widget.currentOrders,
            currentPositions: widget.currentPositions,
            onLoadMore: widget.onLoadMore,
            onCrossLinePriceChange: widget.onCrossLinePriceChange,
            priceFormat: widget.priceFormat,
          ),
          Positioned(
            bottom: 36 + secondaryHeight,
            left: 16,
            child: InkWell(
              onTap: widget.onFullScreen,
              child: SvgPicture.asset(
                context.asset(
                  MsximageAsset.assetSvgMsxKFullScreen,
                  noDark: true,
                ),
                width: 24,
                height: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 深度图
  Widget _depthWidget() {
    final isDark = ref.watch(appInfoProvider)?.themeMode == "dark";
    var depthColors =
        isDark ? DepthChartColors.dark() : DepthChartColors.light();
    depthColors.depthBuyColor = context.cvColors().positive;
    depthColors.depthSellColor = context.cvColors().negative;
    depthColors.defaultTextStyle = context.h6();

    return SizedBox(
      height: msxKlineDepthChartHeight,
      child: Stack(
        children: [
          Positioned(
            top: 132,
            left: 0,
            right: 0,
            child: Center(
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxKKlineLogo, noDark: true),
                width: 80,
                height: 18,
                colorFilter: ColorFilter.mode(
                    context.cvColors().borderSubtle, BlendMode.srcATop),
              ),
            ),
          ),
          DepthChart(
            widget.bidEntitys ?? [],
            widget.askEntitys ?? [],
            depthColors,
            priceFormat: (number) {
              return number.toDecimalString(
                      scale: widget.pricePrecision ?? 18) ??
                  '-';
            },
            numberFormat: (number, fixedPrecision) {
              return number.toDecimalString(scale: fixedPrecision) ?? '-';
            },
          ),
        ],
      ),
    );
  }
}
