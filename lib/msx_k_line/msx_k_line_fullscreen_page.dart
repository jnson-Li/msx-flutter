import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_trade_record_page.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_data_repository.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_series.dart';
import 'package:msx/msx_k_line/msx_widget/msx_draw_tool_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_drawing_progress_overlay.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_chart_main_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_fullscreen_chart_setting_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_chart_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_time_interval_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_current_fullscreen_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_current_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_multi_selector_tab_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/msx_k_line/msx_k_line_oritation_page.dart';
import 'package:msx/msx_k_line/msx_widget/msx_drawing_toolkit_overlay.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXKLineFullscreenPage extends ConsumerStatefulWidget {
  const MSXKLineFullscreenPage({
    super.key,
    required this.marketType,
    required this.symbol,
    this.klineSymbolController,
  });

  /// 市场类型 1:现货、2:U本位、3:U本位交割、4:预测合约、5:币本位、6:币本位交割、7:U本位模拟、8:币本位模拟、9:杠杆
  final String marketType;

  /// 市场名
  final String symbol;

  final MSXKlineSymbolController? klineSymbolController;

  @override
  ConsumerState<MSXKLineFullscreenPage> createState() =>
      MSX_KLineFullscreenPageState();
}

class MSX_KLineFullscreenPageState extends ConsumerState<MSXKLineFullscreenPage>
    with WidgetsBindingObserver, LifecycleAware, LifecycleMixin
    implements MSXKlineDataListener {
  final _hostAppInfoApi = HostAppInfoApi();

  /// 市场类型
  late MSXKlineMarketType _marketType;

  /// 市场名
  late String _symbol;

  /// 现货市场配置
  MSXSpotMarketConfig? _spotMarketConfig;

  /// 合约市场配置
  MSXFuturesSymbolModel? _futuresMarketConfig;

  /// 行情
  MSXMarketCurrentHeaderWidgetModel? _ticker;

  /// K线数据
  List<KLineEntity>? _klineDatas;

  double? _buyer1stPrice;
  double? _seller1stPrice;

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

  /// 是否正在加载数据
  bool _isLoading = true;

  late MSXKlineDataRepository _klineDataRepository;

  // 历史买卖订单
  List<HistoryOrderEntity>? _historyOrders;

  // 当前委托订单
  List<CurrentOrderEntity>? _currentOrders;

  // 当前持仓以及浮盈
  List<PositionEntity>? _currentPositions;

  /// 画线控制器
  final _drawingLineController = DrawingLineController();

  /// 当前画线控制器
  final _currentLineController = DrawingCurrentLineController();

  /// 当前画线进度
  final _currentLineProgressOverlay = MSXDrawingProgressOverlay();

  // 悬浮组件
  final _overlayUtil = MSXDrawingToolkitOverlay();

  // 市场名
  String get marketName {
    String marketName;
    if (_marketType == MSXKlineMarketType.spot ||
        _marketType == MSXKlineMarketType.margin) {
      marketName = _marketType.getSliderViewShowName(_symbol,
          spotConfig: _spotMarketConfig);
    } else {
      final symbolName = _marketType.getSliderViewShowName(_symbol,
          futuresConfig: _futuresMarketConfig);
      final typeName =
          _marketType.getPerpetualName(context, _symbol, _futuresMarketConfig);
      marketName = '$symbolName $typeName';
    }
    return marketName;
  }

  bool get isSpot {
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        return true;
      default:
        return false;
    }
  }

  bool get isFuture => !isSpot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    hostAppRepository.disableNativePopGestureIOS();
    _marketType =
        MSXKlineMarketType.fromString(widget.marketType) ?? MSXKlineMarketType.spot;
    _symbol = widget.klineSymbolController?.symbol ?? widget.symbol;
    widget.klineSymbolController?.addListener(() {
      final symbol = widget.klineSymbolController?.symbol;
      if (symbol != null) {
        _changeSymbol(symbol: symbol);
      }
    });
    _updateMarketConfig();
    _updateDrawingConfig();
    _setupDrawController();

    _klineDataRepository = MSXKlineDataRepository(
        delegate: this, marketType: _marketType, symbol: _symbol);
    // 横屏没有价格切换。币币 U 本位和 RWA 合约沿用竖屏保存的标记价，首屏就订标记价 K 线。
    _klineDataRepository.updatePriceBasis(msxKlineFullscreenSeries(
      marketType: _marketType,
      stored: MSXKlinePriceBasisPrefs.read(),
    ));
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _startWsFollow();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _stopWsFollow();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  Future<bool> forcePortrait() async {
    await _hostAppInfoApi.setApplicationRotation(false);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    return false;
  }

  @override
  void dispose() {
    forcePortrait();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safePadding = MediaQuery.of(context).padding;

    final mKlineDrawParamsWatcher = ref.watch(klineDrawParamsProvider);
    final isDrawing = mKlineDrawParamsWatcher.isDrawing;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        if (Platform.isAndroid) {
          _onClosed();
        }
      },
      child: Scaffold(
        body: Container(
          padding: EdgeInsets.fromLTRB(
              safePadding.left + 10,
              safePadding.top,
              Platform.isAndroid
                  ? 10
                  : safePadding.right == 0
                      ? 10
                      : 24,
              safePadding.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _headerWidget(context),
              _timeIntervalWidget(context),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      width: 0.5,
                      color: context.cvColors().inputBackground,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _klineChartWidget(),
                      ),
                      isDrawing
                          ? _drawToolWidget(context)
                          : _indicatorWidget(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 头部 widget
  Widget _headerWidget(BuildContext context) {
    double marketCurrentHeight;
    if (isSpot) {
      marketCurrentHeight = 48;
    } else {
      marketCurrentHeight = 68;
    }
    return SizedBox(
      height: marketCurrentHeight,
      width: double.infinity,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: MSXMarketCurrentFullscreenHeaderWidget(
              symbolName: marketName,
              model: _ticker,
            ),
          ),
          InkWell(
            onTap: _onClosed,
            child: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              child: Image.asset(
                width: 15,
                height: 15,
                context.assetNoDark(MsximageAsset.assetWebpMsxIconsSearchCleanIcon),
                color: context.cvColors().iconFillColor,
                colorBlendMode: BlendMode.srcATop,
              )
            ),
          ),
        ],
      ),
    );
  }

  // 时间间隔 widget
  Widget _timeIntervalWidget(BuildContext context) {
    return MSXKlineTimeIntervalWidget(
      marketType: _marketType,
      isCompact: false,
      showCount: 8,
      onEnableSelectInterval: () {
        if (_drawingLineController.isDrawing) {
          final current = _currentLineController.entity;
          if (current != null && !current.isComplete) {
            XCMToast.message(context.l10n().draw_line_tip);
            return false;
          }
        }
        return true;
      },
      onSelectedInterval: _selectedNewInterval,
      onSortIntervals: () => context
          .push(MSXRouterManifest.kLineIntervalSortPage(marketType: _marketType)),
    );
  }

  // k线图表
  Widget _klineChartWidget() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
        int? pricePrecision;
        MSXKlineInterval selectedInterval;
        switch (_marketType) {
          case MSXKlineMarketType.spot:
          case MSXKlineMarketType.margin:
            selectedInterval = mKlineDataParamsWatcher?.spotSelectedInterval ??
                MSXKlineInterval.minute15;
            pricePrecision = _spotMarketConfig?.pricePrecision;
            break;
          default:
            selectedInterval =
                mKlineDataParamsWatcher?.futuresSelectedInterval ??
                    MSXKlineInterval.minute15;
            pricePrecision = _futuresMarketConfig?.pricePrecision;
            break;
        }

        final mKlineDrawParamsWatcher = ref.watch(klineDrawParamsProvider);
        final drawingLineConfig = mKlineDrawParamsWatcher.drawingLineConfig;

        return MSXKlineChartWidget(
          totalHeight: constraints.maxHeight,
          singleSecondaryChartHeight: 40,
          selectedInterval: selectedInterval,
          isLoading: _isLoading,
          useRawGesture: false,
          drawingLineController: _drawingLineController,
          currentLineController: _currentLineController,
          drawingLineConfig: drawingLineConfig,
          pricePrecision: pricePrecision,
          klineDatas: _klineDatas,
          buyer1stPrice: _buyer1stPrice,
          seller1stPrice: _seller1stPrice,
          historyOrders: _historyOrders,
          currentOrders: _currentOrders,
          currentPositions: _currentPositions,
          onLoadMore: () {
            if (_klineDatas != null && _klineDatas!.isNotEmpty) {
              final endTime = _klineDatas?.first.time;
              if (endTime != null) {
                setState(() {
                  _isLoading = true;
                });
                _klineDataRepository.getKlineHistory(
                    interval: selectedInterval.key(), endTime: endTime);
              }
            }
          },
        );
      },
    );
  }

  // k线指标 widget
  Widget _indicatorWidget(BuildContext context) {
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final selectedMainStates = mKlineDataParamsWatcher?.mainStates ?? [];
    final selectedSecondaryStates =
        mKlineDataParamsWatcher?.secondaryStates ?? [];
    return SizedBox(
      width: 60,
      child: Column(
        children: [
          InkWell(
            onTap: () {
              // 画图
              final paramsState = ref.read(klineDrawParamsProvider.notifier);
              paramsState.updateDrawState(true);
              _drawingLineController.updateDrawingStatus(true);
            },
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxKDrawLine),
                width: 14,
                height: 14,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Column(
                children: [
                  MSXMultiSelectorTabWidget(
                    direction: Axis.vertical,
                    normalTextStyle: context.h6(),
                    selectedTextStyle: context.h6().copyWith(
                        color: context.cvColors().textFirst),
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
                  Container(
                    width: 26,
                    height: 1,
                    color: context.cvColors().inputBackground,
                  ),
                  MSXMultiSelectorTabWidget(
                    direction: Axis.vertical,
                    normalTextStyle: context.h6(),
                    selectedTextStyle: context.h6().copyWith(
                        color: context.cvColors().textFirst),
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
                ],
              ),
            ),
          ),
          Container(
              width: 26, height: 1, color: context.cvColors().inputBackground),
          InkWell(
            onTap: () {
              showFullScreenSettingDialog(context, isSpot: isSpot);
            },
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxKSetting,noDark: true),
                width: 12,
                height: 12,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textThird,
                    BlendMode.srcATop),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 画图工具 widget
  Widget _drawToolWidget(BuildContext context) {
    return MSXDrawToolWidget(
      controller: _currentLineController,
      onDrawingLineStyleChanged: (value) {
        _drawingLineController.updateDrawingLineStyle(value);
      },
      onMagnetChanged: (value) {
        _drawingLineController.updateEnableMagnet(value);
        if (value) {
          XCMToast.message(context.l10n().k_line_draw_magnet_tip);
        }
      },
      onContinuousChanged: (value) {
        _drawingLineController.updateEnableContinuous(value);
        if (value) {
          XCMToast.message(context.l10n().k_line_draw_open_continuous);
        } else {
          XCMToast.message(context.l10n().k_line_draw_close_continuous);
        }
      },
      onHideChanged: (value) {
        _drawingLineController.updateHiddenStatus(value);
        if (value) {
          _currentLineProgressOverlay.remove();
          _overlayUtil.remove();
        }
      },
      onClear: () {
        showBasicDialog(
          context: context,
          title: context.l10n().jc_reminder,
          content: context.l10n().k_line_draw_clear_lines_content,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().jc_sure,
          positiveOnPressed: () {
            context.popHybrid();
            _drawingLineController.updateDrawingLines([]);
            _saveDrawLines();
          },
        );
      },
      onExit: () {
        final paramsState = ref.read(klineDrawParamsProvider.notifier);
        paramsState.updateDrawState(false);
        _drawingLineController.updateDrawingStatus(false);
      },
    );
  }

  void _changeSymbol({required String symbol}) {
    if (_symbol != symbol) {
      _symbol = symbol;
      _clearData();
      _refresh();
    }
  }

  /// 清理数据
  void _clearData() {
    setState(() {
      _ticker = null;
      _klineDatas = null;
      _historyOrders = null;
      _currentOrders = null;
      _currentPositions = null;
    });
  }

  /// 刷新
  void _refresh() {
    setState(() {
      _isLoading = true;
    });
    _updateMarketConfig();
    _updateDrawingConfig();
    _klineDataRepository.changeSymbol(symbol: _symbol);
    if (!mounted) {
      _klineDataRepository.stopWsFollow();
    }
  }

  /// 关闭界面
  void _onClosed() {
    _currentLineProgressOverlay.remove();
    _overlayUtil.remove();
    final paramsState = ref.read(klineDrawParamsProvider.notifier);
    paramsState.updateDrawState(false);
    _drawingLineController.updateDrawingStatus(false);

    _saveDrawLines();

    _hostAppInfoApi.setApplicationRotation(false).then((value) =>
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
            .then((value) {
          logger.d("Succeed");
        }).onError((error, stackTrace) {
          logger.e(error);
        })
    );
  }

  /// 保存绘制的线
  void _saveDrawLines() {
    final drawLines = _drawingLineController.drawingLines
        .filter((element) => element.isComplete)
        .toList();
    final mKlineDrawParamsWatcher = ref.read(klineDrawParamsProvider);
    final drawingLines = mKlineDrawParamsWatcher.drawingLines;
    drawingLines[_marketType.typeKey + _symbol] = drawLines;
    final paramsState = ref.read(klineDrawParamsProvider.notifier);
    paramsState.updateDrawLines(drawingLines);
  }

  /// 更新drawing配置
  void _updateDrawingConfig() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      final mKlineDrawParamsWatcher = ref.read(klineDrawParamsProvider);
      final isDrawing = mKlineDrawParamsWatcher.isDrawing;
      final enableMagnet = mKlineDrawParamsWatcher.enableMagnet;
      final enableContinuous = mKlineDrawParamsWatcher.enableContinuous;
      final isHiddenDrawingLine = mKlineDrawParamsWatcher.isHiddenDrawingLine;
      final drawingLines = mKlineDrawParamsWatcher.drawingLines;
      final lines = drawingLines[_marketType.typeKey + _symbol];
      lines?.forEach((element) {
        element.isActive = false;
      });

      _drawingLineController.isDrawing = isDrawing;
      _drawingLineController.enableContinuous = enableContinuous;
      _drawingLineController.enableMagnet = enableMagnet;
      _drawingLineController.isHidden = isHiddenDrawingLine;
      _drawingLineController.updateDrawingLines(lines ?? []);
    });
  }

  // 配置画图控制器
  void _setupDrawController() {
    _drawingLineController.addListener(() {
      if (_drawingLineController.isChangeCurrentDrawingLineAction) {
        final currentLine = _drawingLineController.currentDrawingLine;
        _currentLineController.updateCurrentLine(currentLine);
        if (currentLine != null) {
          final paramsState = ref.read(klineDrawParamsProvider.notifier);
          paramsState.updateDrawingLineConfig(currentLine.lineConfig);

          _currentLineProgressOverlay.show(context,
              controller: _currentLineController);

          final mKlineDrawParamsWatcher = ref.read(klineDrawParamsProvider);
          final toolkitLastOffset = mKlineDrawParamsWatcher.toolkitLastOffset;
          _overlayUtil.show(context,
              controller: _currentLineController, offset: toolkitLastOffset);
        } else {
          _currentLineProgressOverlay.remove();
          _overlayUtil.remove();
        }
        _saveDrawLines();
      }
    });
    _currentLineController.addListener(() {
      if (_currentLineController.isUpdate) {
        // 当前画线更新
        final current = _currentLineController.entity;
        if (current != null && current.isComplete) {
          _currentLineProgressOverlay.remove();

          final mKlineDrawParamsWatcher = ref.read(klineDrawParamsProvider);
          final enableContinuous = mKlineDrawParamsWatcher.enableContinuous;
          if (!enableContinuous) {
            XCMToast.message(context.l10n().copytrade_confirm);
          }
          _saveDrawLines();
        }
      }
    });
  }

  /// 开始订阅
  void _startWsFollow() {
    _klineDataRepository.startWsFollow();
  }

  /// 停止订阅
  void _stopWsFollow() {
    _klineDataRepository.startWsFollow();
  }

  /// 更新市场配置
  Future<dynamic> _updateMarketConfig() async {
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        _spotMarketConfig =
            MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: _symbol);
        break;
      default:
        _futuresMarketConfig = MSXFuturesMarketConfigRepository()
            .getFuturesMarketConfig(
                symbol: _symbol, isUFutures: _marketType.isFutureU);
        break;
    }
    return;
  }

  /// 选择新时间间隔
  void _selectedNewInterval(MSXKlineInterval interval) {
    _currentLineController.entity?.isActive = false;
    _klineDataRepository.updateTimeInterval(interval);
    setState(() {
      _isLoading = true;
    });
    final paramsState = ref.read(klineDataParamsProvider.notifier);
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        paramsState.updateSpotSelectedInterval(interval);
        break;
      default:
        paramsState.updateFuturesSelectedInterval(interval);
        break;
    }
  }

  // 行情更新
  @override
  void tickerDataUpdate(MSXMarketCurrentHeaderWidgetModel? ticker) {
    setState(() {
      _ticker = ticker;
    });
  }

  // 净值更新
  @override
  void netAssetUpdate(MSXEtfNetAsset netAsset) {}

  // k线更新
  @override
  void klineDataUpdate(List<KLineEntity>? klineData) {
    _isLoading = false;
    setState(() {
      _klineDatas = klineData;
    });
  }

  // k线数据加载失败
  @override
  void loadKlineDataFailure() {}

  // 深度更新
  @override
  void depthDataUpdate(
      List<DepthEntity>? bidEntity, List<DepthEntity>? askEntity) {
    setState(() {
      _buyer1stPrice = bidEntity?.lastOrNull?.price;
      _seller1stPrice = askEntity?.firstOrNull?.price;
    });
  }

  // 格式化深度数据更新
  @override
  void formattedDepthDataUpdate(List<MSXDepthItemWidgetModel>? depthData) {}

  // 最新成交更新
  @override
  void tradeRecordsUpdate(List<MSXTradeRecordWidgetModel>? tradeRecords) {}

  // 当前委托订单更新
  @override
  void currentOrderUpdate(List<CurrentOrderEntity>? currentOrders) {
    setState(() {
      _currentOrders = currentOrders;
    });
  }

  // 历史买卖订单
  @override
  void historyOrderUpdate(List<HistoryOrderEntity>? historyOrders) {
    setState(() {
      _historyOrders = historyOrders;
    });
  }

  // 当前持仓更新
  @override
  void currentPositionsUpdate(List<PositionEntity>? currentPositions) {
    setState(() {
      _currentPositions = currentPositions;
    });
  }
}
