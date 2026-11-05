import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_pay_password_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_time_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_widgets/slider_button/slider_button.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_recharge_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_widgets/msx_commonSafeAreaPadding/msx_cexpay_common_safe_area_padding.dart';
import 'package:msx/msx_pay/msx_aeon/msx_pay_aeon_controller.dart';

class MSXJpAeonPayConfirmPage extends StatefulWidget {
  /** 'scan' , 'tranfer' */
  @override
  State<MSXJpAeonPayConfirmPage> createState() => MSX_JpAeonPayConfirmPageState();
}

class MSX_JpAeonPayConfirmPageState extends State<MSXJpAeonPayConfirmPage> {
  final payHomeController = Get.find<MSXPayHomeController>();
  final controller = Get.find<MSXJpAeonController>();
  final networkRepository = MSXPayRepository();
  Timer? _timer;
  bool _isStartTime = false;

  void initState() {
    super.initState();
  }

  void startPeriodicTimer(BuildContext context) {
    _isStartTime = true;
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      showBasicDialog(
        title: context.l10n().tips,
        content: context.l10n().msx_pay_aeon_order_expired,
        positiveText: context.l10n().jc_i_know,
        positiveOnPressed: () {
          context.popUntil(MSXPayRouterManifest.msxPayHome);
        },
        context: context,
      );
      stopPeriodicTimer();
    });
  }

  void stopPeriodicTimer() {
    _timer?.cancel();
    _isStartTime = false;
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel(); // 页面销毁时取消定时器
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().msx_pay_form_scan_pay,
        ),
        body: LifecycleWrapper(
            onLifecycleEvent: _onLifecycleEvent,
            child: Obx(
                () => controller.orderModel.value == null ? const MSX_AmountPageShimmer() : _getBody())));
  }

  Widget _getBody() {
    double screenWidth = MediaQuery.of(context).size.width;
    return MSXPayCommonSafeAreaPadding(
      top: 0,
      isSupportIOSBottomPadding: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 金额输入框
          const SizedBox(
            height: 40,
          ),
          Align(
            alignment: Alignment.center,
            child: Text(context.l10n().msx_pay_payment_amount,
                // 可以动态换算
                style: context.cvColors().textFirst.s14W400),
          ),
          Center(
              child: Column(
            children: [
              const SizedBox(
                height: 8,
              ),
              Container(
                width: screenWidth - 32,
                alignment: Alignment.center,
                child: AutoSizeText(
                  '${controller.orderModel.value?.totalCost ?? '--'}USDT',
                  style: context.cvColors().textFirst.s64W500,
                  maxFontSize: 64,
                  minFontSize: 16,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.center,
                child: Text(
                    '≈ ${controller.orderModel.value?.fiatAmount ?? ''} ${controller.orderModel.value?.fiat ?? ''}',
                    // 可以动态换算
                    style: context.cvColors().textThird.s14W400),
              ),
              Obx(() => controller.isBalanceSufficientForTransfer.value == true
                  ? const SizedBox(
                      height: 16,
                    )
                  : SizedBox(
                      height: 16,
                      child: InkWell(
                        onTap: () {
                          showTransferConfirmationDialog(context, null);
                        },
                        child: Align(
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(context.l10n().msx_pay_balance_insufficient,
                                    // 可以动态换算
                                    style: context.cvColors().red.s12W500),
                                const SizedBox(width: 8),
                                Text(
                                    '${context.l10n().msx_pay_get} ${controller.orderModel.value?.crypto ?? ''}',
                                    // 可以动态换算
                                    style: context.cvColors().textFirst.s12W400),
                                SvgPicture.asset(
                                  MsximageAsset.assetSvgMsxJupayRightArrow,
                                  width: 12,
                                  height: 12,
                                  colorFilter: ColorFilter.mode(
                                    context.cvColors().textSecond,
                                    BlendMode.srcIn,
                                  ),
                                )
                              ],
                            )),
                      ),
                    )),
            ],
          )),
          const SizedBox(
            height: 16,
          ),
          // Obx(() => MSX_AdaptiveRowText(
          //       leftText: context.l10n().ju_pay_merchant_name,
          //       rightText: controller.orderModel.value?.payeeName ?? '',
          //     )),
          // SizedBox(
          //   height: 12,
          // ), // 1 USDT ≈ 101 VND (30s)
          Obx(() => MSX_AdaptiveRowText(
              leftText: context.l10n().msx_pay_form_trade_cost,
              rightText:
                  '${controller.orderModel.value?.exchangeRate.isNotNullOrEmpty == true ? '1USDT ≈ ${controller.orderModel.value?.exchangeRate}${controller.orderModel.value?.fiat ?? ''}' : '--'}')),
          const SizedBox(
            height: 12,
          ),
          Obx(
            () => MSX_AdaptiveRowText(
              leftText: context.l10n().msx_pay_form_available,
              rightText: '${controller.usdtAsset.value?.availableAmount ?? '0.0'} USDT',
            ),
          ),
          const SizedBox(
            height: 12,
          ),
          Obx(
            () => MSX_AdaptiveRowText(
              leftText: context.l10n().msx_pay_create_time,
              rightText: '${controller.orderModel.value?.createTime?.formatAsDateTimeOrNull ?? ''}',
            ),
          ),
          const Spacer(),
          SliderButton(
            enabled: controller.isBalanceSufficientForTransfer.value,
            onSlideCompleteAdvanced: (SliderButtonController) async {
              SliderButtonController.reset();
              if (controller.isBalanceSufficientForTransfer.value) {
                showPayPassword(context, controller.payPasswordKey, (code) {
                  final userCode = code as String?;
                  if (userCode != null) {
                    // controller.payPasswordKey.currentState?.closePayDialog();
                    controller.pay(context, userCode, controller.orderModel.value?.orderNo ?? '');
                  }
                });
              }
            },
          ),
        ],
      ),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) async {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        MSXLoading.show();
        await MSXPayService.refreshUserAsset();
        MSXLoading.dismiss();
        controller.refreshUSDTAsset;
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}

class MSX_AdaptiveRowText extends StatelessWidget {
  final String leftText;
  final String rightText;
  final double removedSpace;

  MSX_AdaptiveRowText({
    Key? key,
    required this.leftText,
    required this.rightText,
    this.removedSpace = 80,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 计算宽度
    final double totalWidth = MediaQuery.of(context).size.width - removedSpace;
    final double leftWidth = totalWidth * 0.3;
    final double rightWidth = totalWidth - leftWidth;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0), // 左右 40，共减 80
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
        children: [
          SizedBox(
            width: leftWidth,
            child: Text(
              leftText,
              style: context.cvColors().textThird.s14W400,
              softWrap: true,
            ),
          ),
          const SizedBox(width: 10), // 中间留点间距
          SizedBox(
            width: rightWidth,
            child: Text(
              textAlign: TextAlign.end,
              rightText,
              style: context.cvColors().textFirst.s14W500,
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }
}

class MSX_AmountPageShimmer extends StatelessWidget {
  const MSX_AmountPageShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 金额输入占位区
            SizedBox(
              height: 192,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 输入框占位
                  Container(
                    height: 52,
                    width: screenWidth - 32,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ).intoShimmer(context),

                  const SizedBox(height: 6),

                  // 汇率换算占位
                  Container(
                    height: 14,
                    width: 100,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ).intoShimmer(context),

                  const SizedBox(height: 10),

                  // 余额不足占位
                  Container(
                    height: 14,
                    width: 160,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ).intoShimmer(context),
                ],
              ),
            ),

            const Spacer(),

            // 下一步按钮占位
            Container(
              height: 48,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(24),
              ),
            ).intoShimmer(context),

            const SizedBox(height: 24),
          ],
        ));
  }
}
