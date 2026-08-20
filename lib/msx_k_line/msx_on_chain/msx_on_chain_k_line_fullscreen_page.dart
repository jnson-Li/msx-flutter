import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_widget/msx_on_chain_header_fullscreen_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_draw_tool_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_drawing_progress_overlay.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_chart_main_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_fullscreen_chart_setting_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_chart_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_time_interval_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_multi_selector_tab_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:k_chart/flutter_k_chart.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/msx_k_line/msx_widget/msx_drawing_toolkit_overlay.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXOnChainKLineFullscreenPage extends ConsumerStatefulWidget {
  const MSXOnChainKLineFullscreenPage({
    super.key,
  });

  @override
  ConsumerState<MSXOnChainKLineFullscreenPage> createState() =>
      MSX_OnChainKLineFullscreenPageState();
}

class MSX_OnChainKLineFullscreenPageState
    extends ConsumerState<MSXOnChainKLineFullscreenPage>
    with WidgetsBindingObserver {
  final _hostAppInfoApi = HostAppInfoApi();

  MSXOnChainKLineController controller = Get.find();

  /// 市场类型
  MSXKlineMarketType _marketType = MSXKlineMarketType.onChainType;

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

  /// 画线控制器
  final _drawingLineController = DrawingLineController();

  /// 当前画线控制器
  final _currentLineController = DrawingCurrentLineController();

  /// 当前画线进度
  final _currentLineProgressOverlay = MSXDrawingProgressOverlay();

  // 悬浮组件
  final _overlayUtil = MSXDrawingToolkitOverlay();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    hostAppRepository.disableNativePopGestureIOS();

    _updateDrawingConfig();
    _setupDrawController();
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

    return WillPopScope(
      onWillPop: () async {
        if (Platform.isAndroid) {
          _onClosed();
        }
        return false;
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
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: MSXOnChainHeaderFullscreenWidget(quote: 'USDT',),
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
                context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon),
              ),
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
    return GetBuilder<MSXOnChainKLineController>(
        id: MSXOnChainKLineController.onChainKLineUpdate,
        builder: (logic) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final mKlineDataParamsWatcher =
                  ref.watch(klineDataParamsProvider);
              int? pricePrecision = controller.tokenDetail.value?.displayDecimal;
              MSXKlineInterval selectedInterval = controller.currentInterval;

              final mKlineDrawParamsWatcher =
                  ref.watch(klineDrawParamsProvider);
              final drawingLineConfig =
                  mKlineDrawParamsWatcher.drawingLineConfig;

              return MSXKlineChartWidget(
                totalHeight: constraints.maxHeight,
                singleSecondaryChartHeight: 40,
                selectedInterval: selectedInterval,
                isLoading: controller.inLoading,
                useRawGesture: false,
                drawingLineController: _drawingLineController,
                currentLineController: _currentLineController,
                drawingLineConfig: drawingLineConfig,
                pricePrecision: pricePrecision,
                klineDatas: controller.klineDatas,
                priceFormat: (number) {
                  return number.toString().onChainPriceFormat();
                },
                onLoadMore: () {
                  controller.getKlineHistory();
                },
              );
            },
          );
        });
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
              showFullScreenSettingDialog(context, isSpot: true);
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
    drawingLines[_marketType.typeKey + controller.address] = drawLines;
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
      final lines = drawingLines[_marketType.typeKey + controller.address];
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

  /// 选择新时间间隔
  void _selectedNewInterval(MSXKlineInterval interval) {
    _currentLineController.entity?.isActive = false;
    controller.updateTimeInterval(interval);

    final paramsState = ref.read(klineDataParamsProvider.notifier);

    paramsState.updateOnChainSelectedInterval(interval);
  }
}
