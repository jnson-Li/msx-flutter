import 'package:msx/msx_home/msx_new/msx_widget/msx_home_balance_skeleton.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_balance_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_balance_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_balance_analysis.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:get/get.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_home/msx_deposit/msx_widget/msx_deposit_assets_limit.dart';

class MSXHomeBalanceView extends StatefulWidget {
  final VoidCallback? addFoundOnTap;
  static MSXHomeBalanceCardController? myController;

  static void refreshTodayProfitAndLossWidget() {
    myController?.update(['TodayID']);
  }

  static void update() {
    myController?.update();
  }

  const MSXHomeBalanceView({super.key, this.addFoundOnTap});

  @override
  State<MSXHomeBalanceView> createState() => MSXHomeBalanceViewState();
}

class MSXHomeBalanceViewState extends State<MSXHomeBalanceView> {
  late MSXHomeBalanceCardController controller;

  @override
  void initState() {
    super.initState();
    try {
      if (!Get.isRegistered<MSXHomeBalanceCardController>()) {
        controller = Get.put(MSXHomeBalanceCardController(), permanent: true);
      } else {
        controller = Get.find<MSXHomeBalanceCardController>();
        // 检查登录状态，如果未登录则清理数据
        if (!MSXUserInfoManager().isLogin()) {
          controller.clearBalanceData();
        } else {
          controller.refreshBalance();
        }
      }
    } catch (e) {
      controller = Get.put(MSXHomeBalanceCardController(), permanent: true);
    }
    MSXHomeBalanceView.myController = controller;
    _setupBalanceHideOrDisplay();

    // 资产详情曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackAssetDetailsExposure();
    });

  }

  @override
  void dispose() {
    Get.delete<MSXHomeBalanceCardController>(force: true);
    MSXHomeBalanceView.myController = null;
    super.dispose();
  }

  void _setupBalanceHideOrDisplay() {
    MSXWalletPrefs.getAssetIsEyes().then((result) {
      controller.isShowAsset.value = result ?? true;
    });
  }

  void _setBalanceHideOrDisplay(bool value) {
    MSXWalletPrefs.setAssetIsEyes(value);
  }

  /// 资产详情曝光埋点
  void _trackAssetDetailsExposure() {
      MSXHomeEventsTracker.trackAssetDetailsShow();
  }

  /// 资产详情点击埋点
  void _trackAssetDetailsClick() {
    MSXHomeEventsTracker.trackAssetDetailsClick(buttonName: 'AddFunds');
  }

  /// 资产详情显示/隐藏切换点击埋点
  void _trackAssetVisibilityToggle() {
    // 根据当前状态决定埋点类型
    if (controller.isShowAsset.value) {
      // 当前显示状态，点击后隐藏
      MSXHomeEventsTracker.trackAssetVisibilityToggle(objId: 'hide_asset_details');
    } else {
      // 当前隐藏状态，点击后显示
      MSXHomeEventsTracker.trackAssetVisibilityToggle(objId: 'show_asset_details');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXHomeBalanceCardController>(builder: (controller) {
      // 资产确认前沿用总资产形态的骨架，不先显示 -- 再替换充值引导。
      // 同账号已有结果时继续展示，失败仅在首次无数据时提供重试。
      return Obx(() {
        if (!controller.hasBalanceData.value) {
          if (controller.balanceFailed.value) {
            return Column(children: [
              Text(context.l10n().webview_load_fail),
              TextButton(
                onPressed: controller.refreshBalance,
                child: Text(context.l10n().auth_retry),
              ),
            ]);
          }
          return const MSXHomeBalanceSkeleton();
        }
        return controller.isShowDepositCard.value
          ? Container(
              margin: const EdgeInsets.only(bottom: 24),
              child: const MSXAssetsLimit())
          : Container(
              margin: const EdgeInsets.only(top: 12, bottom: 12),
              child: Column(
                children: [
                  Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16),
                      child: Stack(children: [
                        _buildBalanceWidget(),
                      ])),
                  Obx(() => AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                        child: controller.isDisplayBalanceChart.value
                            ? Column(
                                children: [
                                  const SizedBox(height: 10),
                                  MSXBalanceChartView(
                                    controllerTag: 'homeChartTag',
                                    initDataType:
                                        controller.balanceChartInitType,
                                    initTrendItems:
                                        controller.initTrendItems ?? [],
                                    isShowAsset: controller.isShowAsset.value,
                                    changedDataTypeCallBack:
                                        (dataType, trendItems) {
                                      controller.balanceChartInitType =
                                          dataType;
                                      controller.initTrendItems = trendItems
                                          ?.map((e) => MSXAssetTrendItem(
                                                period: e.period,
                                                valuationUsdt: e.valuationUsdt,
                                              ))
                                          .toList();
                                    },
                                  ),
                                  const SizedBox(height: 24),
                                  // Container(
                                  //   width: double.infinity,
                                  //   height: 1,
                                  //   color: context.cvColors().borderGutter,
                                  // ),
                                ],
                              )
                            : const SizedBox.shrink(), // 隐藏时折叠高度
                      ))
                ],
              ));
      });
    });
  }

  Widget _buildBalanceWidget() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Obx(() => Text(
                        "${context.l10n().home_total_asset} (${controller.balanceUnit.value})",
                        style: context.cvColors().textThird.s12W400.copyWith(height: 1),
                      )),
                  InkWell(
                      onTap: () {
                        _trackAssetVisibilityToggle(); // 资产详情显示/隐藏切换点击埋点
                        controller.isShowAsset.toggle();
                        _setBalanceHideOrDisplay(controller.isShowAsset.value);
                      },
                      child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Obx(() => SvgPicture.asset(
                                controller.isShowAsset.value
                                    ? MsximageAsset.assetSvgMsxHomeBalanceDisplay
                                    : MsximageAsset.assetSvgMsxHomeBalanceHiden,
                                width: 14,
                                height: 14,
                                colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcIn,
                                ),
                              ))))
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                  height: 40,
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: Obx(() {
                        return AutoSizeText(
                          controller.isShowAsset.value
                              ? controller.balance.value
                              : getHideAssetText(),
                          style: context.cvColors().textFirst.s32W600,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          minFontSize: 8,
                          maxLines: 1,
                          strutStyle: const StrutStyle(
                            forceStrutHeight: true,
                            fontSize: 32.0,
                            fontWeight: MSXFontWeightXT.w600,
                            height: 1,
                          ),
                        );
                      }))),
              Obx(() => Text(
                  controller.isShowAsset.value
                      ? controller.balancePricing.value
                      : '≈ ${controller.fiatUnit}${getHideAssetText()}',
                  style: context.cvColors().textThird.s12W400.copyWith(height: 16 / 12))),
              const SizedBox(height: 4),
            ],
          ),
        ),
        const SizedBox(
          width: 2,
        ),
        InkWell(
            onTap: () {
              _trackAssetDetailsClick(); // 资产详情点击埋点
              if (widget.addFoundOnTap == null) {
                controller.handleAddFound(context);
              } else {
                widget.addFoundOnTap?.call();
              }
              // pushToDeposit();
            },
            child: Container(
              height: 32,
              alignment: AlignmentDirectional.center,
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                context.l10n().home_add_founds,
                style: context.cvColors().colorBlack.s12W500,
              ),
            )).marginOnly(bottom: 20)
      ],
    );
  }
}
