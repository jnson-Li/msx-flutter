import 'package:k_chart/flutter_k_chart.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_chart_main_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_loading_widget.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_chart_setting_dialog.dart';

/// 交易内屏复用详情页的完整图表。仅负责展示和转发交互，行情/订单及订阅
/// 继续由原交易图表 State 持有；折叠时不创建第二套数据源或下单状态。
class MSXTradeFullKline extends ConsumerWidget {
  const MSXTradeFullKline({
    super.key,
    required this.marketType,
    required this.selectedInterval,
    required this.onSelectedInterval,
    required this.onLoadMore,
    required this.onFullScreen,
    required this.onDrawLine,
    required this.onRetry,
    this.loadFailed = false,
    this.controller,
    this.pricePrecision,
    this.isLoading = true,
    this.klineDatas,
    this.buyer1stPrice,
    this.seller1stPrice,
    this.historyOrders,
    this.currentOrders,
    this.currentPositions,
    this.onCrossLinePriceChange,
  });

  final MSXKlineMarketType marketType;
  final MSXKlineInterval selectedInterval;
  final ValueChanged<MSXKlineInterval> onSelectedInterval;
  final VoidCallback onLoadMore;
  final VoidCallback onFullScreen;
  final VoidCallback onDrawLine;
  final VoidCallback onRetry;
  final bool loadFailed;
  final DrawingLineController? controller;
  final int? pricePrecision;
  final bool isLoading;
  final List<KLineEntity>? klineDatas;
  final double? buyer1stPrice;
  final double? seller1stPrice;
  final List<HistoryOrderEntity>? historyOrders;
  final List<CurrentOrderEntity>? currentOrders;
  final List<PositionEntity>? currentPositions;
  final ValueChanged<double?>? onCrossLinePriceChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 主图高度依窗口而非设备型号计算，副图数量沿用现有指标设置。
    // 外层自然滚动，不裁切副图，也不让图表增高挤压右侧下单表单。
    final params = ref.watch(klineDataParamsProvider);
    if (loadFailed || (!isLoading && klineDatas?.isNotEmpty != true)) {
      return SizedBox(
        height: 400,
        width: double.infinity,
        child: InkWell(
          key: const ValueKey('duo-full-kline-retry'),
          onTap: onRetry,
          child:
              const MSXKLineLoadingWidget(state: MSXKLineLoadingState.failure),
        ),
      );
    }
    return MSXKChartMainWidget(
      key: const ValueKey('duo-full-kline'),
      marketType: marketType,
      controller: controller,
      chartHeight:
          (MediaQuery.sizeOf(context).height * .48).clamp(300.0, 480.0),
      secondaryChartCount: params?.secondaryStates?.length ?? 0,
      isShowKChart: true,
      showDepthChart: false,
      klineDatas: klineDatas,
      bidEntitys: null,
      askEntitys: null,
      buyer1stPrice: buyer1stPrice,
      seller1stPrice: seller1stPrice,
      selectedInterval: selectedInterval,
      pricePrecision: pricePrecision,
      isLoading: isLoading,
      historyOrders: historyOrders,
      currentOrders: currentOrders,
      currentPositions: currentPositions,
      onSelectedInterval: onSelectedInterval,
      onLoadMore: onLoadMore,
      onCrossLinePriceChange: onCrossLinePriceChange,
      onSetting: () => showChartSettingDialog(context,
          marketType: marketType, onDrawLine: onDrawLine),
      onFullScreen: onFullScreen,
      onSortIntervals: () => context.push(
          MSXRouterManifest.kLineIntervalSortPage(marketType: marketType)),
    );
  }
}
