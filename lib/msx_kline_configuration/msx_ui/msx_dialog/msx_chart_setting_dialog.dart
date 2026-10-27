import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_kline_tip_dialog.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_dash_line.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_widgets/msx_custom_rounded_rect_slider_track_shape.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:msx/msx_widgets/msx_stroke_circle.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_prefs.dart';
import 'package:msx/generated/jc_assets.dart';

///图表设置的弹窗
void showChartSettingDialog(BuildContext context,
    {required MSXKlineMarketType marketType, VoidCallback? onDrawLine}) {
  showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    useSafeArea: false,
    context: context,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(15))),
    builder: (context) {
      return MSX_ChartSettingDialog(marketType: marketType, onDrawLine: onDrawLine);
    },
  );
}

class MSX_ChartSettingDialog extends ConsumerStatefulWidget {
  const MSX_ChartSettingDialog({required this.marketType, this.onDrawLine});

  final MSXKlineMarketType marketType;

  /// 画线工具
  final VoidCallback? onDrawLine;

  @override
  ConsumerState<MSX_ChartSettingDialog> createState() =>
      MSX_ChartSettingDialogState();
}

class MSX_ChartSettingDialogState extends ConsumerState<MSX_ChartSettingDialog> {
  bool isSliding = false; //是否正在滑动中

  @override
  Widget build(BuildContext context) {
    return _bodyWidget();
  }

  Widget _bodyWidget() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(15),
                    topRight: Radius.circular(15)),
                color: isSliding
                    ? Colors.transparent
                    : context.cvColors().bgFirst),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Align(
                      alignment: Alignment.center,
                      child: MSXCommonDialogHeaderWidget()),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    alignment: Alignment.center,
                    child: Text(
                      context.l10n().chart_setting, //图表设置
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst),
                    ),
                  ),
                  Offstage(
                    offstage: isSliding,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: _iconSetting(
                              MsximageAsset.assetSvgMsxKIndicatorSettingsIcon,
                              context.l10n().indicator_settings, //指标设置
                              0),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _iconSetting(
                              MsximageAsset.assetSvgMsxKDrawLineIcon,
                              context.l10n().k_line_draw_line_tool,
                              1),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _iconSetting(
                              MsximageAsset.assetSvgMsxKMoreSettingIcon,
                              context.l10n().more_setting,
                              2),
                        ), //更多设置
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                  Offstage(
                    offstage: isSliding,
                    child: Text(context.l10n().chart_display,
                        style: context.h3()), //图表展示
                  ),
                  const SizedBox(height: 11),
                  Offstage(
                    offstage: isSliding,
                    child: SizedBox(
                      width: double.infinity,
                      child: Row(
                        children: [
                          Expanded(
                            child: _checkBoxItem(
                                context.l10n().last_price, //最新价
                                key: _key1,
                                width: _width1,
                                isChecked: ref
                                        .watch(klineParamsProvider)
                                        ?.lastPriceDisplay ??
                                    false, onChangedItem: (value) {
                              ref
                                  .read(klineParamsProvider.notifier)
                                  .updateLastPrice(value ?? false);
                            }, tipCallback: () {
                              showKlineTipDialog(
                                  context: context,
                                  title: context.l10n().last_price,
                                  content: context
                                      .l10n()
                                      .last_price_tips, //在价格坐标展示最新价
                                  showImg:
                                      MsximageAsset.assetSvgMsxKLastPriceTipDialogImg);
                            }),
                          ),
                          if (widget.marketType != MSXKlineMarketType.stock)
                            Expanded(
                              child: _checkBoxItem(
                                  context.l10n().count_down, //倒计时
                                  key: _key3,
                                  width: _width3,
                                  isChecked: ref
                                          .watch(klineParamsProvider)
                                          ?.countdownDisplay ??
                                      false, onChangedItem: (value) {
                                ref
                                    .read(klineParamsProvider.notifier)
                                    .updateCountdown(value ?? false);
                              }, tipCallback: () {
                                showKlineTipDialog(
                                    context: context,
                                    title: context.l10n().count_down,
                                    content: context.l10n().count_down_tips,
                                    showImg:
                                        MsximageAsset.assetSvgMsxKCountDownTipDialogImg);
                              }),
                            ),
                          Expanded(
                            child: Offstage(
                              offstage: widget.marketType == MSXKlineMarketType.onChainType,
                              child: _checkBoxItem(
                                  context.l10n().depth_price, //盘口价格
                                  key: _key2,
                                  width: _width2,
                                  isChecked: ref
                                          .watch(klineParamsProvider)
                                          ?.depthPriceDisplay ??
                                      false, onChangedItem: (value) {
                                ref
                                    .read(klineParamsProvider.notifier)
                                    .updateDepthPrice(value ?? false);
                              }, tipCallback: () {
                                showKlineTipDialog(
                                    context: context,
                                    title: context.l10n().depth_price,
                                    content: context.l10n().depth_price_tips,
                                    showImg:
                                        MsximageAsset.assetSvgMsxKDepthPriceTipDialogImg);
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 21),
                  Offstage(
                    offstage: isSliding || widget.marketType == MSXKlineMarketType.onChainType
                        || widget.marketType == MSXKlineMarketType.stock,
                    child: Text(context.l10n().order_show, style: context.h3()),
                  ),
                  Offstage(
                      offstage: widget.marketType == MSXKlineMarketType.onChainType,
                      child: const SizedBox(height: 11)),
                  Offstage(
                    offstage: isSliding || widget.marketType == MSXKlineMarketType.onChainType
                        || widget.marketType == MSXKlineMarketType.stock,
                    child: SizedBox(
                      width: double.infinity,
                      child: Row(
                        children: [
                          Expanded(
                            child: _checkBoxItem(
                                context.l10n().current_ordering, //当前委托
                                key: _key4,
                                width: _width4,
                                isChecked: ref
                                        .watch(klineParamsProvider)
                                        ?.currentEntrustDisplay ??
                                    false, onChangedItem: (value) {
                              ref
                                  .read(klineParamsProvider.notifier)
                                  .updateCurrentEntrust(value ?? false);
                            }, tipCallback: () {
                              showKlineTipDialog(
                                  context: context,
                                  title: context.l10n().current_ordering,
                                  content: (widget.marketType == MSXKlineMarketType.spot || widget.marketType == MSXKlineMarketType.margin)
                                      ? context.l10n().current_ordering_tips
                                      : context
                                          .l10n()
                                          .futures_current_ordering_tips,
                                  showImg:
                                      MsximageAsset.assetSvgMsxKCurrentEntrustTipDialogImg);
                            }),
                          ),
                          Expanded(
                            child: _checkBoxItem(
                                context.l10n().history_order, //历史委托
                                key: _key5,
                                width: _width5,
                                isChecked: ref
                                        .watch(klineParamsProvider)
                                        ?.historyEntrustDisplay ??
                                    false, onChangedItem: (value) {
                              ref
                                  .read(klineParamsProvider.notifier)
                                  .updateHistoryEntrust(value ?? false);
                            }, tipCallback: () {
                              showKlineTipDialog(
                                  context: context,
                                  title: context.l10n().history_order,
                                  content: context.l10n().history_order_tips,
                                  showImg:
                                      MsximageAsset.assetSvgMsxKHistoryEntrustTipDialogImg);
                            }),
                          ),
                          Expanded(
                            child: Offstage(
                              offstage: (widget.marketType == MSXKlineMarketType.spot
                                  || widget.marketType == MSXKlineMarketType.margin
                                  || widget.marketType == MSXKlineMarketType.onChainType
                                  || widget.marketType == MSXKlineMarketType.stock
                              ),
                              child: _checkBoxItem(
                                  context.l10n().hold_pos, //持有仓位
                                  key: _key6,
                                  width: _width6,
                                  isChecked: ref
                                          .watch(klineParamsProvider)
                                          ?.holdPosDisplay ??
                                      false, onChangedItem: (value) {
                                ref
                                    .read(klineParamsProvider.notifier)
                                    .updateHoldPos(value ?? false);
                              }, tipCallback: () {
                                showKlineTipDialog(
                                    context: context,
                                    title: context.l10n().hold_pos,
                                    content: context.l10n().hold_pos_tips,
                                    showImg:
                                        MsximageAsset.assetSvgMsxKHoldPosTipDialogImg);
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Offstage(
                    offstage: isSliding,
                    child: Text(context.l10n().chart_height,
                        style: context.h3()), //图表高度
                  ),
                  const SizedBox(height: 23),
                  SliderTheme(
                      data: SliderThemeData(
                        trackHeight: 1,
                        overlayShape: SliderComponentShape.noOverlay,
                        trackShape: MSXCustomRoundedRectSliderTrackShape(),
                        thumbShape: MSXStrokeCircle(
                            enabledThumbRadius: 7,
                            innerColor: context.cvColors().bgFirst,
                            elevation: 0,
                            pressedElevation: 0),
                      ),
                      child: Slider(
                          value: ref.watch(klineParamsProvider)?.chartHeight ??
                              330,
                          min: 240,
                          max: 610,
                          divisions: 500,
                          //多少份
                          activeColor: context.cvColors().textFirst,
                          inactiveColor: context.cvColors().blackWhiteA8,
                          onChangeStart: (value) {
                            if (!isSliding) {
                              MSXKlinePrefs.setChartHeight(value);
                              setState(() {
                                isSliding = true;
                              });
                            }
                          },
                          onChangeEnd: (value) {
                            if (isSliding) {
                              MSXKlinePrefs.setChartHeight(value);
                              setState(() {
                                isSliding = false;
                              });
                            }
                          },
                          onChanged: (value) {
                            ref
                                .read(klineParamsProvider.notifier)
                                .updateChartHeight(value);
                          })),
                  const SizedBox(
                    height: 30,
                  )
                ],
              ),
            ),
          ),
          Container(
            color: isSliding
                ? Colors.transparent
                : context.cvColors().bgFirst,
            height: MediaQuery.of(context).padding.bottom,
          ),
        ],
      ),
    );
  }

  final GlobalKey _key1 = GlobalKey();
  final GlobalKey _key2 = GlobalKey();
  final GlobalKey _key3 = GlobalKey();
  final GlobalKey _key4 = GlobalKey();
  final GlobalKey _key5 = GlobalKey();
  final GlobalKey _key6 = GlobalKey();
  double? _width1 = 0.0;
  double? _width2 = 0.0;
  double? _width3 = 0.0;
  double? _width4 = 0.0;
  double? _width5 = 0.0;
  double? _width6 = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getWidth();
    });
  }

  void _getWidth() {
    setState(() {
      _width1 = _key1.currentContext?.size?.width;
      _width2 = _key2.currentContext?.size?.width;
      _width3 = _key3.currentContext?.size?.width;
      _width4 = _key4.currentContext?.size?.width;
      _width5 = _key5.currentContext?.size?.width;
      _width6 = _key6.currentContext?.size?.width;
    });
  }

  //选项组件
  Widget _checkBoxItem(String value,
      {GlobalKey? key,
      double? width,
      required bool isChecked,
      required ValueChanged<bool?>? onChangedItem,
      VoidCallback? tipCallback}) {
    return Row(
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        MSXCheckbox(
            value: isChecked,
            onChanged: (value) {
              onChangedItem?.call(value);
            }),
        const SizedBox(width: 3),
        Expanded(
          child: InkWell(
              onTap: () {
                tipCallback?.call();
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      key: key,
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.h8().copyWith(
                          color: context.cvColors().textFirst)),
                  SizedBox(
                      width: width,
                      child: MSXDashLine(
                        dashLength: 3,
                        dashSpacing: 2,
                        color: context.cvColors().textSecond,
                      ))
                ],
              )),
        ),
      ],
    );
  }

  //指标设置，更多设置的组件 : index:0 -> 指标设置，index:1 -> 画线工具，index:2 -> 更多设置
  Widget _iconSetting(String icon, String title, int index) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        switch (index) {
          case 0:
            //跳转到指标设置页面
            context.push(MSXRouterManifest.kLineIndicatorSettingsPath);
            break;
          case 1:
            // 跳转横评并开启画图
            widget.onDrawLine?.call();
            break;
          case 2:
            //跳转到更多设置页面
            context.push(MSXRouterManifest.chartsSettingPath);
            break;
          default:
            break;
        }
      },
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
            border: Border.all(
                color: context.cvColors().divideFirstLine, width: 0.5),
            borderRadius: BorderRadius.circular(8)),
        child: AutoSizeText(
          title,
          maxLines: 1,
          minFontSize: 2,
          textAlign: TextAlign.center,
          style: context
              .font14()
              .copyWith(color: context.cvColors().textFirst),
        )
      ),
    );
  }
}
