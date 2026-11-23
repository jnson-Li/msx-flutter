import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_kline_tip_dialog.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_dash_line.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/generated/jc_assets.dart';

Future<dynamic> showFullScreenSettingDialog(BuildContext context,
    {bool isSpot = false}) {
  return showDialog(
    context: context,
    barrierDismissible: true,
    useSafeArea: false,
    builder: (context) {
      return Stack(
        children: [
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            width: 375.0 + MediaQuery.of(context).padding.right,
            child: MSXKlineFullscreenChartSettingWidget(isSpot: isSpot),
          )
        ],
      );
    },
  );
}

class MSXKlineFullscreenChartSettingWidget extends ConsumerStatefulWidget {
  const MSXKlineFullscreenChartSettingWidget({super.key, required this.isSpot});

  final bool isSpot;

  @override
  ConsumerState<MSXKlineFullscreenChartSettingWidget> createState() =>
      MSX_KlineFullscreenChartSettingWidgetState();
}

class MSX_KlineFullscreenChartSettingWidgetState
    extends ConsumerState<MSXKlineFullscreenChartSettingWidget> {
  final GlobalKey _lastPriceOptionKey = GlobalKey();
  final GlobalKey _depthPriceOptionKey = GlobalKey();
  final GlobalKey _countdownOptionKey = GlobalKey();
  final GlobalKey _openOrdersOptionKey = GlobalKey();
  final GlobalKey _orderHistoryOptionKey = GlobalKey();
  final GlobalKey _positionsOptionKey = GlobalKey();
  double? _lastPriceOptionWidth = 0.0;
  double? _depthPriceOptionWidth = 0.0;
  double? _countdownOptionWidth = 0.0;
  double? _openOrdersOptionWidth = 0.0;
  double? _orderHistoryOptionWidth = 0.0;
  double? _positionsOptionWidth = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureOptionWidths();
    });
  }

  void _measureOptionWidths() {
    setState(() {
      _lastPriceOptionWidth = _lastPriceOptionKey.currentContext?.size?.width;
      _depthPriceOptionWidth = _depthPriceOptionKey.currentContext?.size?.width;
      _countdownOptionWidth = _countdownOptionKey.currentContext?.size?.width;
      _openOrdersOptionWidth = _openOrdersOptionKey.currentContext?.size?.width;
      _orderHistoryOptionWidth = _orderHistoryOptionKey.currentContext?.size?.width;
      _positionsOptionWidth = _positionsOptionKey.currentContext?.size?.width;
    });
  }

  @override
  Widget build(BuildContext context) {
    final safeAreaPadding = MediaQuery.of(context).padding;
    return Container(
      padding: EdgeInsets.only(
          top: safeAreaPadding.top,
          right: safeAreaPadding.right,
          bottom: safeAreaPadding.bottom),
      color: context.cvColors().bgFirst,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n().chart_display, style: context.h3()),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 0,
                    child: _checkBoxItem(context.l10n().last_price, //最新价
                        key: _lastPriceOptionKey,
                        width: _lastPriceOptionWidth,
                        isChecked:
                            ref.watch(klineParamsProvider)?.lastPriceDisplay ??
                                false, onChangedItem: (value) {
                      ref
                          .read(klineParamsProvider.notifier)
                          .updateLastPrice(value ?? false);
                    }, tipCallback: () {
                      showKlineTipDialog(
                          context: context,
                          title: context.l10n().last_price,
                          content: context.l10n().last_price_tips, //在价格坐标展示最新价
                          showImg:
                              MsximageAsset.assetSvgMsxKLastPriceTipDialogImg);
                    }),
                  ),
                  Positioned(
                    child: _checkBoxItem(context.l10n().count_down, //倒计时
                        key: _countdownOptionKey,
                        width: _countdownOptionWidth,
                        isChecked:
                            ref.watch(klineParamsProvider)?.countdownDisplay ??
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
                  Positioned(
                    right: 0,
                    child: _checkBoxItem(context.l10n().depth_price, //盘口价格
                        key: _depthPriceOptionKey,
                        width: _depthPriceOptionWidth,
                        isChecked:
                            ref.watch(klineParamsProvider)?.depthPriceDisplay ??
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
                ],
              ),
            ),
            const SizedBox(height: 25),
            Text(context.l10n().order_show, style: context.h3()),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 0,
                    child: _checkBoxItem(context.l10n().current_ordering, //当前委托
                        key: _openOrdersOptionKey,
                        width: _openOrdersOptionWidth,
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
                          content: widget.isSpot
                              ? context.l10n().current_ordering_tips
                              : context.l10n().futures_current_ordering_tips,
                          showImg:
                              MsximageAsset.assetSvgMsxKCurrentEntrustTipDialogImg);
                    }),
                  ),
                  Positioned(
                    child: _checkBoxItem(context.l10n().history_order, //历史委托
                        key: _orderHistoryOptionKey,
                        width: _orderHistoryOptionWidth,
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
                  Positioned(
                    right: 0,
                    child: Offstage(
                      offstage: widget.isSpot,
                      child: _checkBoxItem(context.l10n().hold_pos, //持有仓位
                          key: _positionsOptionKey,
                          width: _positionsOptionWidth,
                          isChecked:
                              ref.watch(klineParamsProvider)?.holdPosDisplay ??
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
          ],
        ),
      ),
    );
  }

  //选项组件
  Widget _checkBoxItem(String value,
      {GlobalKey? key,
      double? width,
      required bool isChecked,
      required ValueChanged<bool?>? onChangedItem,
      VoidCallback? tipCallback}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        MSXCheckbox(
            value: isChecked,
            noWithText: true,
            onChanged: (value) {
              onChangedItem?.call(value);
            }),
        const SizedBox(width: 6),
        InkWell(
            onTap: () {
              tipCallback?.call();
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                    key: key,
                    value,
                    style: context.h4().copyWith(
                        color: context.cvColors().textFirst)),
                SizedBox(
                    width: width,
                    child: MSXDashLine(
                      dashLength: 3,
                      dashSpacing: 2,
                      color: context.cvColors().blackWhiteA40,
                    ))
              ],
            )),
      ],
    );
  }
}
