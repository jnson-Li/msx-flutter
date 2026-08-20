import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_receive/msx_widget/msx_pay_radial_wave_view.dart';
import 'package:msx/msx_pay/msx_widgets/msx_commonSafeAreaPadding/msx_cexpay_common_safe_area_padding.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_receive/msx_pay_qr_controller.dart';

class MSXPayQrPage extends StatefulWidget {
  const MSXPayQrPage({Key? key}) : super(key: key);

  @override
  State<MSXPayQrPage> createState() => MSX_JuPayQrPageState();
}

class MSX_JuPayQrPageState extends State<MSXPayQrPage> {
  final controller = Get.put(MSXPayQrController());
  double? _oldBrightness;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _setMaxBrightness() async {
    // try {
    //   await ScreenBrightness().setApplicationScreenBrightness(1.0);
    // } catch (e) {}
  }

  @override
  void dispose() {
    Get.delete<MSXPayQrController>(); // 释放 controller
    // ScreenBrightness().resetApplicationScreenBrightness();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Stack(
      children: [
        Container(
            width: double.infinity, height: double.infinity, color: context.cvColors().bgFirst),
        Container(
            width: double.infinity,
            height: screenHeight * 0.32,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0x44FF6F23),
                  const Color(0x00FF6F23),
                ],
              ),
            )),
        Scaffold(
            backgroundColor: Colors.transparent,
            extendBody: true,
            appBar: MSXJCAppBar(
                title: context.l10n().jupay_receipt_qrcode,
                backgroundColor: Colors.transparent,
                spaceBarBackgroupColor: Colors.transparent),
            body: LifecycleWrapper(
              onLifecycleEvent: _onLifecycleEvent,
              child: MSXPayCommonSafeAreaPadding(
                  isSupportIOSBottomPadding: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: MSXJCNetWorkImage(
                            controller.defaultQrReceviedAsset?.currencyConfig?.logo ?? '',
                            isCircle: true,
                            maxHeight: 56,
                            fit: BoxFit.fill,
                            placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault)),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${controller.defaultQrReceviedAsset?.currencyConfig?.currency?.toUpperCase() ?? ''} ${context.l10n().jupay_receipt}',
                        style: context.cvColors().textFirst.s16W400,
                      ),
                      Obx(() => controller.receiveAmount.value.isNotEmpty
                          ? Column(
                              children: [
                                const SizedBox(
                                  height: 4,
                                ),
                                AutoSizeText(
                                  '${controller.receiveAmount.value} ${controller.defaultQrReceviedAsset?.currencyConfig?.displayName}',
                                  style: context.cvColors().textFirst.s36W500,
                                  maxLines: 1,
                                  maxFontSize: 36,
                                  minFontSize: 12,
                                  // 自动缩小到最小字体
                                  overflow: TextOverflow.ellipsis, // 超出显示省略号
                                )
                              ],
                            )
                          : Container()),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                        decoration: BoxDecoration(
                          border: Border.all(color: context.cvColors().borderSubtle, width: 1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            Obx(() => controller.receivePaymentQRCode.value.isEmpty
                                ? MSX_QrPlaceholder()
                                : Container(
                                    width: 260,
                                    height: 260,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        ClipRRect(
                                            borderRadius: BorderRadius.circular(16),
                                            child: QrImageView(
                                              // padding: EdgeInsets.zero,
                                              // padding: EdgeInsets.fromLTRB(8, 16, 8, 0),
                                              data: controller.receivePaymentQRCode.value,
                                              version: QrVersions.auto,
                                              size: 260.0,
                                              backgroundColor: Colors.white,
                                              gapless: false,
                                              dataModuleStyle:
                                                  controller.isReceivePaymentQRCodeError.value
                                                      ? QrDataModuleStyle(
                                                          dataModuleShape: QrDataModuleShape.circle,
                                                          color: context.cvColors().divideFirstLine,
                                                        )
                                                      : const QrDataModuleStyle(
                                                          dataModuleShape: QrDataModuleShape.circle,
                                                          color: Colors.black,
                                                        ),
                                              eyeStyle: controller.isReceivePaymentQRCodeError.value
                                                  ? QrEyeStyle(
                                                      color: context.cvColors().divideFirstLine,
                                                      eyeShape: QrEyeShape.circle)
                                                  : const QrEyeStyle(
                                                      eyeShape: QrEyeShape.circle,
                                                      color: Colors.black,
                                                    ),
                                            )),
                                        // Visibility(
                                        //     visible: !controller.isReceivePaymentQRCodeError.value,
                                        //     child: ClipRRect(
                                        //       borderRadius: BorderRadius.circular(8),
                                        //       child: Container(
                                        //         width: 36,
                                        //         height: 36,
                                        //         padding: const EdgeInsets.all(3),
                                        //         color: Colors.white,
                                        //         child: ClipRRect(
                                        //             borderRadius: BorderRadius.circular(8),
                                        //             child: SvgPicture.asset(
                                        //               context.assetNoDark(
                                        //                   MsximageAsset.assetSvgMsxJupayJuSquare),
                                        //               fit: BoxFit.fill,
                                        //             )),
                                        //       ),
                                        //     )),
                                        Visibility(
                                            child: Positioned(
                                              child: InkWell(
                                                onTap: () {
                                                  controller.refreshReceivePaymentQR(
                                                      receiveCurrency: controller
                                                              .defaultQrReceviedAsset?.currency ??
                                                          'USDT');
                                                  // 重新获取逻辑
                                                },
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    color: context.cvColors().main,
                                                    borderRadius: BorderRadius.circular(999),
                                                  ),
                                                  child: Padding(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 16, vertical: 8),
                                                    child: Text(context.l10n().jupay_retry,
                                                        style:
                                                            context.cvColors().textWhite.s14W500),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            visible: controller.isReceivePaymentQRCodeError.value),
                                      ],
                                    ),
                                  )),
                            const SizedBox(
                              height: 16,
                            ),
                            Container(
                              width: 260,
                              alignment: Alignment.center,
                              child: Text(
                                context.l10n().jupay_qr_use_tip,
                                style: context.cvColors().textFirst.s16W500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 260,
                              alignment: Alignment.center,
                              child: Text(
                                context.l10n().jupay_receipt_qrcode_tip,
                                style: context.cvColors().textThird.s14W400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Spacer(),
                      MSXCommonButton(context.l10n().jupay_set_payment_info,
                          enableTextColor: context.cvColors().white,
                          height: 52,
                          enableBackgroundColor: context.cvColors().main, onTap: () async {
                        context.push(MSXPayRouterManifest.MSXPayQrSettingReceivePage);
                      }),
                    ],
                  )),
            ))
      ],
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) async {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _setMaxBrightness();
        if (controller.isNeedRefreshQR) {
          controller.refreshReceivePaymentQR(
              receiveAmount: controller.receiveAmount.value,
              receiveCurrency: controller.defaultQrReceviedAsset?.currency ?? 'usdt');
          controller.isNeedRefreshQR = false;
        }
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        ScreenBrightness().resetApplicationScreenBrightness();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}

class MSX_QrPlaceholder extends StatelessWidget {
  const MSX_QrPlaceholder({super.key, this.size = 260});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: QrImageView(
                  padding: EdgeInsets.fromLTRB(8, 16, 8, 0),
                  data: 'requesting',
                  version: QrVersions.auto,
                  size: 260.0,
                  backgroundColor: Colors.white,
                  gapless: false,
                  dataModuleStyle: QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.circle,
                    color: context.cvColors().divideFirstLine,
                  ),
                  eyeStyle: QrEyeStyle(
                      color: context.cvColors().divideFirstLine, eyeShape: QrEyeShape.circle))),
          MSXPayRadialWaveView(
            color: context.cvColors().main,
          ),
          // ClipRRect(
          //   borderRadius: BorderRadius.circular(8),
          //   child: Container(
          //     width: 36,
          //     height: 36,
          //     padding: const EdgeInsets.all(3),
          //     color: Colors.white,
          //     child: ClipRRect(
          //         borderRadius: BorderRadius.circular(8),
          //         child: SvgPicture.asset(
          //           context.assetNoDark(MsximageAsset.assetSvgMsxJupayJuSquare),
          //           fit: BoxFit.fill,
          //         )),
          //   ),
          // ),
        ],
      ),
    );
  }
}
