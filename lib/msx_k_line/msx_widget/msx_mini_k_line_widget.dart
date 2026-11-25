import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_widget/msx_trade_full_kline.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_pnl_price_preference.dart';
import 'package:msx/msx_futures/msx_math/msx_contract_quantity_display.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_position_math.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_k_line_market_controller.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_kline_spot_config.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_prefs.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_utils/msx_realtime_kline_merger.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_chart_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_time_interval_widget.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params_state.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXMiniKlineWidget extends ConsumerStatefulWidget {
  const MSXMiniKlineWidget({
    super.key,
    required this.controller,
    required this.marketType,
    this.onCrossLinePriceChange,
    required this.symbol,
    this.spotMarketConfig,
    this.isOpen = false,
    this.isTop = false,
    this.onMiniKlineClose,
    this.expandedTrading = false,
    this.expandedPricePrecision,
    this.mainChartHeight = defaultMainChartHeight,
  }) : assert(mainChartHeight > 0);

  static const double defaultMainChartHeight = 204;
  static const double intervalHeaderHeight = 24;

  /// 行情内屏按所在面板指定主图高度；原交易迷你图默认仍为 204。
  /// expandedTrading 使用独立的完整图表高度规则，不受此参数影响。
  final double mainChartHeight;

  /// k线市场控制器
  final MSXMiniKlineMarketController controller;

  final ValueChanged<double?>? onCrossLinePriceChange;

  /// 市场类型 1:现货、2:U本位、3:U本位交割、4:预测合约、5:币本位、6:币本位交割、7:U本位模拟、8:币本位模拟、9:杠杆, 10，链上
  final String marketType;

  /// 市场名
  final String symbol;
  /// 交易页提供当前产品的币对配置，RWA 与普通现货缓存保持隔离。
  final MSXSpotMarketConfig? spotMarketConfig;
  final bool isOpen;

  /// 内屏使用详情页完整图表控件；小屏仍保留迷你图表的高度和显示偏好。
  final bool expandedTrading;

  /// 内屏合约图表使用交易页当前市场的精度，RWA 不依赖普通合约缓存。
  final int? expandedPricePrecision;

  final Function? onMiniKlineClose;

  ///是否是交易页顶部
  final bool isTop;

  @override
  ConsumerState<MSXMiniKlineWidget> createState() => MSX_MiniKlineWidgetState();
}

class MSX_MiniKlineWidgetState extends ConsumerState<MSXMiniKlineWidget>
    with LifecycleAware, LifecycleMixin
    implements MSXKlineListener, MSXFuturesUnitTypeEventObserver {
  final _hostRepository = MSXHostAppRepository();

  /// 市场类型
  late MSXKlineMarketType _marketType;

  /// 市场名
  late String _symbol;

  /// 时间选项
  late List<MSXKlineInterval> _chartTimeOptions;

  /// k线数据仓库
  late MSXKlineRepository _klineRepository;

  // 历史买卖订单
  List<HistoryOrderEntity>? _historyOrders;

  // 当前委托订单
  List<CurrentOrderEntity>? _currentOrders;

  // 当前持仓以及浮盈
  List<PositionEntity>? _currentPositions;

  List<MSXFuturesPosition>? _sourcePositions;

  // 限价｜市价
  List<MSXFuturesOrderModel>? _futuresOrder;

  // 止盈止损
  List<MSXFuturesOrderModel>? _futuresStopPL;

  // 计划委托
  List<MSXFuturesOrderModel>? _futuresEntrust;

  // 跟踪委托
  List<MSXFuturesOrderModel>? _futuresTrack;

  /// 是否展开
  bool _isOpen = false;
  late final VoidCallback _marketListener;

  /// 现货市场配置
  MSXSpotMarketConfig? _spotMarketConfig;

  /// 合约市场配置
  MSXFuturesSymbolModel? _futuresMarketConfig;

  /// 合约显示单位类型
  MSXUnitType _futuresUnitType = MSXUnitType.cont;

  /// 市场名
  String? _marketName;

  /// K线数据
  List<KLineEntity>? _klineDatas;
  String? _displayedKlineContext;

  double? _buyer1stPrice;
  double? _seller1stPrice;

  double? _newPrice;
  double? _markPrice;

  /// 是否正在加载数据
  bool _isLoading = true;
  bool _fullChartLoadFailed = false;

  bool get _usesRealtimeKlineMerge =>
      MSXRealtimeKlineMerger.supportsServerBarMerge(_marketType);

  String _klineContextKey(String symbol, String interval, int timezone) {
    return '${symbol.toLowerCase()}@$interval@$timezone';
  }

  /// 画线控制器
  final _drawingLineController = DrawingLineController();

  // final _localDataStore = LocalDataStore();
  @override
  void initState() {
    super.initState();
    _isOpen = widget.expandedTrading || widget.isOpen;
    //更新缓存里的kline配置信息
    MSXKlineSettingsLocalRepository.initKLineConfiguration();
    _hostRepository.addObserver(this);
    _marketType =
        MSXKlineMarketType.fromString(widget.marketType) ?? MSXKlineMarketType.spot;
    _symbol = widget.symbol;
    _marketName = _marketType.getSliderViewShowName(_symbol);

    // 位置切换会销毁旧图表；保留监听引用，以便销毁时解除绑定。
    _marketListener = () {
      if (!mounted) return;
      /// 切换市场
      if (widget.controller.isUpdateSymbol) {
        _changeMiniKChartSymbol(
            widget.controller.marketType, widget.controller.symbol);
      }

      /// 最新价（展示最新价/计算持仓未实现盈亏）
      if (widget.controller.isUpdateNewPrice) {
        _updateNewPrice(widget.controller.newPrice);
      }

      /// 标记价格（计算持仓未实现盈亏）
      if (widget.controller.isUpdateMarkPrice) {
        _updateMarkPrice(widget.controller.markPrice);
      }

      /// 深度买一卖一
      if (widget.controller.isUpdateAskBid) {
        _updateFistAskBid(
            widget.controller.seller1stPrice, widget.controller.buyer1stPrice);
      }

      /// 现货当前委托
      if (widget.controller.isUpdateSpotOpenOrders) {
        _updateSpotOpenOrders(widget.controller.spotOpenOrders);
      }

      /// 持仓
      if (widget.controller.isUpdatePositions) {
        _updateFuturesPositions(widget.controller.positions);
      }

      /// 合约当前委托&计划委托
      if (widget.controller.isUpdateFuturesOpenOrders) {
        _futuresOrder = widget.controller.futuresOrder;
        _futuresStopPL = widget.controller.futuresStopPL;
        _futuresEntrust = widget.controller.futuresEntrust;
        _futuresTrack = widget.controller.futuresTrack;
        _calculateFuturesOrderAmount();
      }
    };
    widget.controller.addListener(_marketListener);

    _initConfig();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        //更新缓存里的kline配置信息
        MSXKlineSettingsLocalRepository.initKLineConfigurationReload();
        _updateMarketName();
        _updateDrawConfig();
        if (_isOpen) {
          _startWsFollow();
        }
        _updateMarketConfig();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        if (_isOpen) {
          _stopWsFollow();
        }
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_marketListener);
    _stopWsFollow();
    _hostRepository.removeObserver(this);
    _drawingLineController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MSXMiniKlineWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 父页面配置可能晚于切换币对事件到达；后续重建要同步价格和数量精度。
    if (oldWidget.spotMarketConfig != widget.spotMarketConfig &&
        (_marketType == MSXKlineMarketType.spot ||
            _marketType == MSXKlineMarketType.margin)) {
      _updateMarketConfig();
    }
    final shouldOpen = widget.expandedTrading || widget.isOpen;
    if (_isOpen != shouldOpen &&
        (oldWidget.isOpen != widget.isOpen ||
            oldWidget.expandedTrading != widget.expandedTrading)) {
      setState(() => _isOpen = shouldOpen);
      if (_isOpen) {
        _startWsFollow();
        _updateMarketConfig();
      } else {
        _stopWsFollow();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.expandedTrading) return _kChartWidget();
    // 顶部布局沿用“标题栏 + 图表”；底部布局将标题栏放到图表下方，
    // 与交易页底部固定横条的视觉结构一致。
    Widget buildHeader({
      required bool showIntervals,
      required bool showArrow,
      required double height,
    }) {
      return InkWell(
        onTap: _isOpen ? null : _onOpenClose,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            border: Border(
              top: BorderSide(
                width: 1,
                color: context.cvColors().inputBackground,
                style: BorderStyle.solid,
              ),
              bottom: _isOpen
                  ? BorderSide(
                      width: 1,
                      color: context.cvColors().inputBackground,
                      style: BorderStyle.solid,
                    )
                  : BorderSide.none,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: showIntervals
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _timeIntervalWidget(),
                        )
                      : Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          child: Text(
                            context.l10n().mini_k_chart_title.format([
                              _marketName ?? '-',
                            ]),
                            style: context.cvColors().textFirst.s12W400,
                          ),
                        ),
                ),
              ),
              Visibility(
                visible: showArrow,
                child: InkWell(
                  onTap: _isOpen ? _onOpenClose : null,
                  child: Container(
                    width: 50,
                    height: height,
                    alignment: Alignment.center,
                    child: SvgPicture.asset(
                      _isOpen
                          ? context.asset(
                              MsximageAsset.assetSvgMsxKMiniKLineClose,
                              noDark: true,
                            )
                          : context.asset(
                              MsximageAsset.assetSvgMsxKMiniKLineOpen,
                              noDark: true,
                            ),
                      width: 12,
                      height: 12,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textThird,
                        BlendMode.srcATop,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final header = buildHeader(
      showIntervals: widget.isTop && _isOpen,
      showArrow: !widget.isTop,
      height: widget.isTop
          ? MSXMiniKlineWidget.intervalHeaderHeight
          : 28,
    );
    final intervalHeader = buildHeader(
      showIntervals: true,
      showArrow: false,
      height: MSXMiniKlineWidget.intervalHeaderHeight,
    );
    final chart = Offstage(offstage: !_isOpen, child: _kChartWidget());
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: widget.isTop
          ? [header, chart]
          : [if (_isOpen) intervalHeader, chart, header],
    );
  }

  /// 时间间隔选择
  Widget _timeIntervalWidget() {
    return MSXKlineTimeIntervalWidget(
      marketType: _marketType,
      height: 24,
      allIntervals: _chartTimeOptions,
      showCount: null,
      onSelectedInterval: _updateTimeInterval,
    );
  }

  /// k线widget
  Widget _kChartWidget() {
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);

    MSXKlineInterval selectedInterval;
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        selectedInterval =
            mKlineDataParamsWatcher?.stockSelectedInterval ??
            MSXKlineInterval.minute15;
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        selectedInterval =
            mKlineDataParamsWatcher?.spotSelectedInterval ??
            MSXKlineInterval.minute15;
        break;
      default:
        selectedInterval =
            mKlineDataParamsWatcher?.futuresSelectedInterval ??
            MSXKlineInterval.minute15;
        break;
    }

    int? pricePrecision;
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        pricePrecision = 2;
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        pricePrecision = _spotMarketConfig?.pricePrecision;
        break;
      default:
        pricePrecision = _futuresMarketConfig?.pricePrecision;
        break;
    }
    void loadMore() {
      if (_klineDatas != null && _klineDatas!.isNotEmpty) {
        final endTime = _klineDatas?.first.time;
        if (endTime != null) {
          setState(() {
            _isLoading = true;
          });
          _klineRepository.getKlineHistory(
            symbol: _symbol,
            interval: selectedInterval.key(),
            endTime: endTime,
            timezone: timeZoneSettingController.timezone,
          );
        }
      }
    }

    // 完整内屏图表复用详情页周期、指标和设置控件，不额外创建行情仓储。
    // 主图高度随窗口变化；副图通过原设置 Provider 保持选择和固定槽高。
    if (widget.expandedTrading) {
      return MSXTradeFullKline(
        marketType: _marketType,
        controller: _drawingLineController,
        selectedInterval: selectedInterval,
        pricePrecision: widget.expandedPricePrecision ?? pricePrecision,
        isLoading: _isLoading,
        loadFailed: _fullChartLoadFailed,
        onRetry: _startWsFollow,
        klineDatas: _klineDatas,
        buyer1stPrice: _buyer1stPrice,
        seller1stPrice: _seller1stPrice,
        historyOrders: _historyOrders,
        currentOrders: _currentOrders,
        currentPositions: _currentPositions,
        onSelectedInterval: _updateTimeInterval,
        onLoadMore: loadMore,
        onCrossLinePriceChange: widget.onCrossLinePriceChange,
        onFullScreen: () => _openFullChart(),
        onDrawLine: () => _openFullChart(draw: true),
      );
    }
    return MSXKlineChartWidget(
      mainChartHeight: widget.mainChartHeight,
      selectedInterval: selectedInterval,
      isLoading: _isLoading,
      drawingLineController: _drawingLineController,
      pricePrecision: pricePrecision,
      klineDatas: _klineDatas,
      buyer1stPrice: _buyer1stPrice,
      seller1stPrice: _seller1stPrice,
      historyOrders: _historyOrders,
      currentOrders: _currentOrders,
      currentPositions: _currentPositions,
      secondaryCharts: const [],
      onLoadMore: loadMore,
      onCrossLinePriceChange: widget.onCrossLinePriceChange,
    );
  }

  // 全屏画线沿用既有路由及保存逻辑，不请求新的原生窗口 API。
  Future<void> _openFullChart({bool draw = false}) async {
    if (draw) ref.read(klineDrawParamsProvider.notifier).updateDrawState(true);
    await context.push(
      MSXRouterManifest.kLineFullscreenPage(type: _marketType, symbol: _symbol),
    );
    if (!mounted) return;
    _updateDrawConfig();
  }

  /// 开合事件
  void _onOpenClose() {
    setState(() {
      _isOpen = !_isOpen;
    });
    if (_isOpen) {
      _startWsFollow();
      _updateMarketConfig();
    } else {
      _stopWsFollow();
    }
    // 仅在用户收起图表时通知页面；底部标题栏自行展开不应被页面状态立即重置。
    if (!_isOpen) widget.onMiniKlineClose?.call();
  }

  /// 开始订阅
  void _startWsFollow() async {
    if (mounted && widget.expandedTrading) {
      setState(() {
        _fullChartLoadFailed = false;
        _isLoading = true;
      });
    }
    _stopWsFollow();

    MSXKlineInterval interval;
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        interval = await MSXKlineDataPrefs.getStockSelectedInterval();
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        interval = await MSXKlineDataPrefs.getSpotSelectedInterval();
        break;
      default:
        interval = await MSXKlineDataPrefs.getFuturesSelectedInterval();
        break;
    }
    // 等待本地周期配置期间可能已切换布局或收起图表，不能恢复旧订阅。
    if (!mounted || !_isOpen) return;
    _klineRepository.startKlineFollow(
      symbol: _symbol,
      interval: interval.key(),
    );
    _loadUserData();
  }

  /// 停止订阅
  void _stopWsFollow() {
    _klineRepository.stopKlineFollow();
  }

  /// 初始化配置
  void _initConfig() async {
    _updateMarketTypeConfig();
    await _updateMarketConfig();
    if (!mounted) return;
    _updateMarketName();
    _updateDrawConfig();

    if (_isOpen) {
      MSXKlineSettingsLocalRepository.initKLineConfigurationReload();
      _startWsFollow();
    }
  }

  /// 更新市场类型配置
  void _updateMarketTypeConfig() {
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        _chartTimeOptions = MSXKlineInterval.stockCases();
        _klineRepository = MSXStockKlineRepository(delegate: this);
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        _chartTimeOptions = MSXKlineInterval.spotCases();
        _klineRepository = MSXSpotKlineRepository(delegate: this);
        break;
      default:
        _chartTimeOptions = MSXKlineInterval.futuresCases();
        _klineRepository =
            MSXFuturesKlineRepository(type: _marketType, delegate: this);
        break;
    }
  }

  /// 更新市场配置
  Future<dynamic> _updateMarketConfig() async {
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        _spotMarketConfig = stocksDataController.getStockSymbol(_symbol);
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        _spotMarketConfig = resolveMiniKlineSpotConfig(
          symbol: _symbol,
          pageConfig: widget.spotMarketConfig,
          loadCachedConfig: () => MSXSpotMarketConfigRepository()
              .getSpotMarketConfig(symbol: _symbol),
        );
        return;
      default:
        _futuresMarketConfig = MSXFuturesMarketConfigRepository()
            .getFuturesMarketConfig(
                symbol: _symbol, isUFutures: _marketType.isFutureU);

        final typeValue = MSXMMKVUtil.getInt(_marketType.appLocalKey);
        _futuresUnitType = MSXUnitType.fromInt(typeValue,
            defaultUnit: _marketType.isUBased ? MSXUnitType.amount : MSXUnitType.cont);
        return;
    }
  }

  /// 更新市场名
  void _updateMarketName() {
    String marketName;
    if (_marketType == MSXKlineMarketType.spot ||
        _marketType == MSXKlineMarketType.margin) {
      marketName = _marketType.getSliderViewShowName(_symbol,
          spotConfig: _spotMarketConfig);
    } else if (_marketType == MSXKlineMarketType.stock) {
      // TODO
      marketName = 'EEE';
    } else {
      final symbolName = _marketType.getSliderViewShowName(_symbol,
          futuresConfig: _futuresMarketConfig);
      final typeName =
          _marketType.getPerpetualName(context, _symbol, _futuresMarketConfig);
      marketName = '$symbolName $typeName';
    }
    setState(() {
      _marketName = marketName;
    });
  }

  void _updateDrawConfig() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      final mKlineDrawParamsWatcher = ref.watch(klineDrawParamsProvider);
      final isHiddenDrawingLine = mKlineDrawParamsWatcher.isHiddenDrawingLine;
      final drawingLines = mKlineDrawParamsWatcher.drawingLines;
      final lines = drawingLines[_marketType.typeKey + _symbol];
      lines?.forEach((element) {
        element.isActive = false;
      });
      _drawingLineController.isHidden = isHiddenDrawingLine;
      _drawingLineController.updateDrawingLines(lines ?? []);
    });
  }

  /// 切换市场
  _changeMiniKChartSymbol(String? marketType, String? symbol) async {
    if (symbol != null && marketType != null) {
      final newMarketType =
          MSXKlineMarketType.fromString(marketType) ?? MSXKlineMarketType.spot;

      if (_marketType != newMarketType) {
        _marketType = newMarketType;
      }
      if (_symbol != symbol) {
        _displayedKlineContext = null;
        _symbol = symbol;
        await _updateMarketConfig();
        _updateMarketName();
        _updateDrawConfig();
        setState(() {
          _klineDatas = null;
          _isLoading = true;
          if (_isOpen) {
            _buyer1stPrice = null;
            _seller1stPrice = null;
            _startWsFollow();
          }
        });
      }
    }
  }

  void _updateTimeInterval(MSXKlineInterval interval) {
    final mKlineDataParamsWatcher = ref.read(klineDataParamsProvider);
    MSXKlineInterval selectedInterval;
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        selectedInterval = mKlineDataParamsWatcher?.stockSelectedInterval ??
            MSXKlineInterval.minute15;
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        selectedInterval = mKlineDataParamsWatcher?.spotSelectedInterval ??
            MSXKlineInterval.minute15;
        break;
      default:
        selectedInterval = mKlineDataParamsWatcher?.futuresSelectedInterval ??
            MSXKlineInterval.minute15;
        break;
    }
    if (interval != selectedInterval && _isOpen) {
      _displayedKlineContext = null;
      setState(() {
        _isLoading = true;
      });
      final paramsState = ref.read(klineDataParamsProvider.notifier);
      switch (_marketType) {
        case MSXKlineMarketType.stock:
          paramsState.updateStockSelectedInterval(interval);
          break;
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          paramsState.updateSpotSelectedInterval(interval);
          break;
        default:
          paramsState.updateFuturesSelectedInterval(interval);
          break;
      }
      _klineRepository.stopKlineFollow();
      _klineRepository.startKlineFollow(
          symbol: _symbol, interval: interval.key());
    }
  }

  /// 行情更新
  _updateNewPrice(double? newPrice) {
    _newPrice = newPrice;
    _calculatePositionPnl();
    _calculateFuturesOrderAmount();
  }

  /// 标价价格更新
  _updateMarkPrice(double? markPrice) {
    _markPrice = markPrice;
    _calculatePositionPnl();
    _calculateFuturesOrderAmount();
  }

  /// 更新买一卖一价
  _updateFistAskBid(double? seller1stPrice, double? buyer1stPrice) {
    if (mounted) {
      setState(() {
        _buyer1stPrice = buyer1stPrice;
        _seller1stPrice = seller1stPrice;
      });
    }
  }

  /// 更新现货当前委托
  _updateSpotOpenOrders(List<MSXSpotOrderInfo>? spotOpenOrders) {
    final datas = spotOpenOrders
        ?.sortedByDescending((element) => element.time ?? 0)
        .take(5);
    final list = datas?.mapNotNull((e) {
      final price = e.price?.toDoubleOrNull();
      final amount = e.origQty?.toDecimalString(
          minDigits: _spotMarketConfig?.quantityPrecision ?? 0,
          scale: _spotMarketConfig?.quantityPrecision ?? 18);
      if (price != null && amount != null) {
        return CurrentOrderEntity(
            price: price,
            amount: amount,
            orderType: e.side?.value == 'BUY'
                ? OrderDirection.buy
                : OrderDirection.sell,
            orderName: context.l10n().k_line_limit_entrust);
      } else {
        return null;
      }
    }).toList();
    setState(() {
      _currentOrders = list;
    });
    _loadUserData();
  }

  /// 更新合约持仓
  _updateFuturesPositions(List<MSXFuturesPosition>? positions) {
    _sourcePositions = positions?.filter((e) => e.symbol == _symbol).toList();
    _calculatePositionPnl();
  }

  // MARK: - MSXKlineListener

  @override
  void didReceiveKlineDatas(List<KLineEntity> datas,
      {required String symbol,
      required String interval,
      required int timezone}) async {
    if (symbol != widget.symbol.toLowerCase()) {
      return;
    }
    MSXKlineInterval currentInterval;
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        currentInterval = await MSXKlineDataPrefs.getStockSelectedInterval();
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        currentInterval = await MSXKlineDataPrefs.getSpotSelectedInterval();
        break;
      default:
        currentInterval = await MSXKlineDataPrefs.getFuturesSelectedInterval();
        break;
    }
    if (currentInterval.key() != interval) {
      return;
    }
    if (timezone != timeZoneSettingController.timezone) {
      return;
    }
    final contextKey = _klineContextKey(symbol, interval, timezone);
    final mergedDatas = _usesRealtimeKlineMerge
        ? MSXRealtimeKlineMerger.mergeServerBars(
            serverBars: datas,
            displayedBars:
                _displayedKlineContext == contextKey ? _klineDatas : null,
          )
        : datas;

    final params = await MSXKlineIndicatorPrefs.getAwaitIndicatorSP();
    var mainChartStyle = MainChartStyle();
    var secondaryChartStyle = SecondaryChartStyle();
    mainChartStyle = MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        mainChartStyle, params.ma, params.ema, params.boll, params.sar);
    secondaryChartStyle = MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
        secondaryChartStyle,
        params.macd,
        params.kdj,
        params.rsi,
        params.wr,
        params.obv,
        params.stochRSI);
    DataUtil.resolveData(mergedDatas, mainChartStyle, secondaryChartStyle).then(
      (value) {
        _isLoading = false;
        if (mounted) {
          setState(() {
            _fullChartLoadFailed = false;
            _klineDatas = value;
            _displayedKlineContext = contextKey;
          });
        }
      },
    );
  }

  @override
  void loadKlineDatasFailure() {
    // 新内屏入口明确展示失败并允许重试，单屏保留原有展示规则。
    if (!mounted || !widget.expandedTrading) return;
    setState(() {
      _isLoading = false;
      _fullChartLoadFailed = true;
    });
  }

  @override
  void didReceiveHistoryKlineDatas(List<KLineEntity> datas,
      {required String symbol,
      required String interval,
      required int timezone}) async {
    if (symbol != widget.symbol.toLowerCase()) {
      return;
    }
    MSXKlineInterval currentInterval;
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        currentInterval = await MSXKlineDataPrefs.getStockSelectedInterval();
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        currentInterval = await MSXKlineDataPrefs.getSpotSelectedInterval();
        break;
      default:
        currentInterval = await MSXKlineDataPrefs.getFuturesSelectedInterval();
        break;
    }
    if (currentInterval.key() != interval) {
      return;
    }
    if (timezone != timeZoneSettingController.timezone) {
      return;
    }
    final contextKey = _klineContextKey(symbol, interval, timezone);

    final params = await MSXKlineIndicatorPrefs.getAwaitIndicatorSP();
    var mainChartStyle = MainChartStyle();
    var secondaryChartStyle = SecondaryChartStyle();
    mainChartStyle = MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        mainChartStyle, params.ma, params.ema, params.boll, params.sar);
    secondaryChartStyle = MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
        secondaryChartStyle,
        params.macd,
        params.kdj,
        params.rsi,
        params.wr,
        params.obv,
        params.stochRSI);
    DataUtil.resolveData(datas, mainChartStyle, secondaryChartStyle).then(
      (value) {
        _isLoading = false;
        setState(() {
          _klineDatas = value;
          _displayedKlineContext = contextKey;
        });
      },
    );
  }

  // MARK: - MSXFuturesUnitTypeEventObserver

  @override
  void futuresUnitTypeChanged() async {
    switch (_marketType) {
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        break;
      default:
        final typeValue = MSXMMKVUtil.getInt(_marketType.appLocalKey);
        _futuresUnitType = MSXUnitType.fromInt(typeValue,
            defaultUnit: _marketType.isUBased ? MSXUnitType.amount : MSXUnitType.cont);
        _calculatePositionPnl();
        _calculateFuturesOrderAmount();
        break;
    }
  }

  /// 加载用户数据
  void _loadUserData() {
    if (MSXUserInfoManager().isLogin()) {
      switch (_marketType) {
        case MSXKlineMarketType.stock:
          break;
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          final bizType =
              _marketType == MSXKlineMarketType.spot ? 'SPOT' : 'LEVER';
          _loadSpotTrade(bizType: bizType);
          break;
        default:
          _loadFuturesTrade();
          break;
      }
    }
  }

  // 现货历史成交
  void _loadSpotTrade({required String bizType}) {
    _getSpotTrade(
            symbol: widget.symbol,
            bizType: bizType,
            limit: 100,
            startTime: DateTime.now().after(day: -30).millisecondsSinceEpoch,
            endTime: DateTime.now().daysLastSeconds().millisecondsSinceEpoch)
        .then((value) {
      final list = value?.items?.mapNotNull((e) {
        final time = e?.time;
        if (time != null) {
          return HistoryOrderEntity(
              time: time,
              orderType: e?.orderSide == 'BUY'
                  ? OrderDirection.buy
                  : OrderDirection.sell);
        } else {
          return null;
        }
      }).toList();
      setState(() {
        _historyOrders = list;
      });
    }).onError((error, stackTrace) {
    });
  }

  void _calculatePositionPnl() async {
    final priceType = readFuturesPnlPricePreference().value;
    final list = _sourcePositions?.mapNotNull((element) {
      final price = element.entryPrice?.toDoubleOrNull();
      var pnl = 0.0;

      bool isUBased = true;
      switch (_marketType) {
        case MSXKlineMarketType.stock:
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          return null;
        case MSXKlineMarketType.uType:
        case MSXKlineMarketType.deUType:
        case MSXKlineMarketType.forceType:
        case MSXKlineMarketType.simUType:
        case MSXKlineMarketType.rwaFutures:
          // RWA 合约与 U 本位一样按计价币计算浮盈。
          isUBased = true;
          break;
        case MSXKlineMarketType.cType:
        case MSXKlineMarketType.deCType:
        case MSXKlineMarketType.simCType:
          isUBased = false;
          break;
        case MSXKlineMarketType.onChainType:
          break;
      }
      final zhang = element.positionSize?.toIntOrNull();
      final par = _futuresMarketConfig?.contractSize;
      final currentPrice = _newPrice;
      final markPrice = _markPrice;
      final usedPrice = priceType == 0 ? currentPrice : markPrice;
      if (zhang != null && par != null && usedPrice != null && price != null) {
        final positionM = MSXFuturesPositionModel.fromPosition(element);
        pnl = MSXFuturesPositionMath(coinType: _marketType, position: positionM)
            .mathFloatProfit(isMathOwn: true)
            .toDouble();
      }

      // 缺配置时仅张单位可原样展示，其他单位不能把后台张数伪装成币数量。
      String? amount = _futuresUnitType == MSXUnitType.cont ? element.positionSize : '--';
      final futuresConfig = _futuresMarketConfig;
      final futuresType = _marketType.futuresType;
      if (futuresConfig != null && futuresType != null) {
        final precision = MSXUnitHelper.contUnitPrecision(_futuresUnitType,
            futuresType: futuresType, config: futuresConfig);
        // 持仓接口数量为张；张/币单位无须行情即可展示，价值单位显式传入杠杆。
        final unitSize = MSXContractQuantityDisplay.convert(
          contracts: element.positionSize, contractSize: futuresConfig.contractSize.toString(),
          unit: _futuresUnitType, isUBased: _marketType.isUBased,
          price: currentPrice?.toString(), leverage: element.leverage,
        );
        amount = unitSize?.toString().toDecimalString(
            minDigits: precision, scale: precision) ?? '--';
      }
      if (price != null && amount != null) {
        return PositionEntity(
            price: price,
            pnl:
                '${pnl < 0 ? '' : '+'}${pnl.toDecimalString(minDigits: isUBased ? _futuresMarketConfig?.quoteCoinDisplayPrecision ?? 0 : _futuresMarketConfig?.baseCoinDisplayPrecision ?? 0, scale: isUBased ? _futuresMarketConfig?.quoteCoinDisplayPrecision ?? 0 : _futuresMarketConfig?.baseCoinDisplayPrecision ?? 0, mode: MSXRoundingMode.floor)}',
            pnlTitle: context.l10n().k_line_futures_pnl,
            amount: amount,
            isPositive: pnl == 0
                ? 0
                : pnl > 0
                    ? 1
                    : -1,
            orderDirection: element.positionSide == 'LONG'
                ? OrderDirection.buy
                : OrderDirection.sell);
      } else {
        return null;
      }
    }).toList();
    if (mounted) {
      setState(() {
        _currentPositions = list;
      });
    }
  }

  void _calculateFuturesOrderAmount() {
    var items = <MSXFuturesChartCurrentOrderEntity>[];
    // 限价|市价列表
    _futuresOrder
        ?.map((e) => MSXFuturesChartCurrentOrderEntity.fromModel(
              context,
              e,
              type: MSXFuturesEntrustTabType.limit,
              marketType: _marketType,
            ))
        .toList()
        .let((self) => items += self);
    // 止盈止损
    _futuresStopPL
        ?.map((e) => MSXFuturesChartCurrentOrderEntity.fromModel(
              context,
              e,
              type: MSXFuturesEntrustTabType.stopPL,
              marketType: _marketType,
            ))
        .toList()
        .let((self) => items += self);
    // 计划委托列表
    _futuresEntrust
        ?.map((e) => MSXFuturesChartCurrentOrderEntity.fromModel(
              context,
              e,
              type: MSXFuturesEntrustTabType.plan,
              marketType: _marketType,
            ))
        .toList()
        .let((self) => items += self);
    // 跟踪委托
    _futuresTrack
        ?.map((e) => MSXFuturesChartCurrentOrderEntity.fromModel(
              context,
              e,
              type: MSXFuturesEntrustTabType.tracking,
              marketType: _marketType,
            ))
        .toList()
        .let((self) => items += self);

    items = items
        .sortedByDescending((element) => element.createdTime)
        .take(5)
        .toList();

    final list = <CurrentOrderEntity>[];
    for (var element in items) {
      list.addAll(element.entity);
    }
    if (mounted) {
      setState(() {
        _currentOrders = list;
      });
    }
  }

  // 合约历史成交
  void _loadFuturesTrade() {
    _getFuturesOrderEntrustList(
            symbol: widget.symbol,
            state: 'HISTORY',
            type: 'ORDER',
            page: 1,
            size: 100,
            startTime: DateTime.now().after(day: -30).millisecondsSinceEpoch,
            endTime: DateTime.now().daysLastSeconds().millisecondsSinceEpoch)
        .then((value) {
      final list = value?.items?.mapNotNull((element) {
        if (element?.state == 'PARTIALLY_FILLED' ||
            element?.state == 'FILLED') {
          final time = element?.updatedTime;
          if (time != null) {
            return HistoryOrderEntity(
                time: time,
                orderType: element?.orderSide == 'BUY'
                    ? OrderDirection.buy
                    : OrderDirection.sell);
          } else {
            return null;
          }
        } else {
          return null;
        }
      }).toList();
      if (mounted) {
        setState(() {
          _historyOrders = list;
        });
      }
    }).onError((error, stackTrace) {
    });
  }

  // 委托
  Future<MSXFuturesOrderPaging?> _getFuturesOrderEntrustList({
    String? symbol,
    String? state,
    String? type,
    int? page,
    int? size,
    int? startTime,
    int? endTime,
  }) async {
    return await MSXFuturesRepository(type: _marketType).orderEntrustList(
        symbol: symbol,
        state: state,
        type: type,
        page: page,
        size: size,
        startTime: startTime,
        endTime: endTime);
  }

  // 成交
  Future<MSXSpotTradeInfoPaging?> _getSpotTrade({
    String? symbol,
    String? bizType,
    int? limit,
    int? startTime,
    int? endTime,
  }) async {
    return await MSXSpotRepository().getTrade(
        symbol: symbol,
        bizType: bizType,
        limit: limit,
        startTime: startTime,
        endTime: endTime);
  }
}
