import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_fear_greed_chart_view.dart';
import 'package:get/get.dart';

import 'package:msx/msx_home/msx_new/msx_controller/msx_home_fear_greed_controller.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_market_data_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_config_service.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

class MSXHomeFearGreedView extends StatefulWidget {
  //use getx id home refresh
  static MSXHomeFearGreedController? myController;

  const MSXHomeFearGreedView(
      {super.key, this.currIndex, this.yesterdayIndex});

  final int? currIndex;
  final int? yesterdayIndex;

  @override
  State<MSXHomeFearGreedView> createState() => MSXHomeFearGreedViewState();
}

class MSXHomeFearGreedViewState extends State<MSXHomeFearGreedView> {
  double _targetValue = 0.5;
  late MSXHomeFearGreedController controller;

  /// Fear Greed 曝光埋点
  void _trackFearGreedExposure() {
    MSXHomeEventsTracker.trackExploreCoinListShow(
      objId: MSXHomeElementIds.exploreFearGreed,
      objText: 'Fear_Greed',
      buttonName: '',
    );
  }

  initState() {
    super.initState();
    // Fear Greed 曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackFearGreedExposure();
    });
    try {
      if (!Get.isRegistered<MSXHomeFearGreedController>()) {
        controller = Get.put(MSXHomeFearGreedController(), permanent: true);
      } else {
        controller = Get.find<MSXHomeFearGreedController>();
      }
    } catch (e) {
      controller = Get.put(MSXHomeFearGreedController(), permanent: true);
    }
    MSXHomeFearGreedView.myController = controller;

    if (widget.currIndex != null) {
      controller.currIndex.value = widget.currIndex ?? -1;
      final tmp = widget.currIndex!.clamp(0, 100);
      _targetValue = tmp / 100.0;
    }

    if (widget.yesterdayIndex != null) {
      controller.yesterdayIndex.value = widget.yesterdayIndex ?? -1;
    }

    if (widget.yesterdayIndex == null && widget.currIndex == null) {
      _setupForNetworkData();
    }
  }

  void dispose() {
    Get.delete<MSXHomeFearGreedController>(force: true);
    MSXHomeFearGreedView.myController = null;
    super.dispose();
  }

  _setupForNetworkData() {
    try {
      final homeMarketConfigService = Get.find<MSXHomeMarketConfigService>();
      if (homeMarketConfigService.marketData.value != null) {
        _handleFearGreed(homeMarketConfigService.marketData.value!);
      }
    } catch (e) {}
  }

  void _handleFearGreed(MSXMarketDataModel configData) {
    controller.yesterdayIndex.value =
        configData.fearAndGreedIndex?.yesterdayIndex ?? -1;
    controller.currIndex.value = configData.fearAndGreedIndex?.currIndex ?? -1;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 0, bottom: 12),
        child: Container(
            height: 88,
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n().home_fear_greed,
                          maxLines: 1,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: context.cvColors().textFirst,
                              fontSize: 14,
                              height: 20 / 14),
                        ),
                        Obx(() => Text(
                              '${context.l10n().home_yesterday_s_index_was} ${controller.yesterdayIndex.value >= 0 ? controller.yesterdayIndex.value : '--'}',
                              maxLines: 1,
                              style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  color: context.cvColors().textSecond,
                                  fontSize: 12,
                                  height: 16 / 12),
                            )),
                      ],
                    ),
                  ),
                  Stack(
                      alignment: Alignment.center, // ✅ 让所有子项居中对齐
                      children: [
                        SizedBox(
                          width: 118,
                          height: 88,
                          child: Obx(() {
                            if (controller.currIndex.value >= 0) {
                              final tmp =
                                  controller.currIndex.value.clamp(0, 100);
                              _targetValue = 1 - tmp / 100.0;
                            }
                            return MSXFearGreedChartView(
                              targetValue: _targetValue,
                              pointBgColor: context.cvColors().bgFirst,
                              pointColor: context.cvColors().textFirst,
                            );
                          }),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const SizedBox(
                              height: 8,
                            ),
                            Obx(() => Text(
                                  '${controller.currIndex.value >= 0 ? controller.currIndex.value : '--'}',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: context.cvColors().textFirst,
                                    fontSize: 24,
                                  ),
                                )),
                            Obx(() => Text(
                                  _getCurrentIndex2Text(
                                      context, controller.currIndex.value),
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w400,
                                      color: context.cvColors().textThird,
                                      fontSize: 10,
                                      height: 14 / 10),
                                )),
                          ],
                        )
                      ]),
                ],
              ),
            )));
  }
}

String _getCurrentIndex2Text(BuildContext context, int? index) {
  if (index == null) return '--';
  if (index >= 0 && index <= 20) return context.l10n().home_extreme_fear;
  if (index > 20 && index <= 40) return context.l10n().home_fear;
  if (index > 40 && index <= 60) return context.l10n().home_neutral;
  if (index > 60 && index <= 80) return context.l10n().home_greed;
  if (index > 80 && index <= 100) return context.l10n().home_extreme_fear;
  return '--';
}
