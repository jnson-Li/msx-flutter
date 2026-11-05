import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/rendering.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_krw/msx_model/msx_pay_krw_model.dart';
import 'package:msx/msx_pay/msx_vnd/msx_controller/msx_pay_vnd_controller.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:skeletonizer/skeletonizer.dart';

///订单详情页面
class MSXPayVndOrderDetailPage extends StatefulWidget {
  const MSXPayVndOrderDetailPage({this.orderInfo, this.channelCode});

  final String? orderInfo;
  final String? channelCode;

  @override
  State<MSXPayVndOrderDetailPage> createState() =>
      MSX_JuPayVndOrderDetailPageState();
}

class MSX_JuPayVndOrderDetailPageState extends State<MSXPayVndOrderDetailPage> {
  MSXCreateOrder? get orderInfo => widget.orderInfo?.isNotEmpty == true
      ? MSXCreateOrder.fromJson(json.decode(widget.orderInfo!))
      : null;
  late MSXPayVndController _msxPayKrwController;
  bool isFinishControler = false;

  @override
  void initState() {
    if (Get.isRegistered<MSXPayVndController>()) {
      _msxPayKrwController = Get.find<MSXPayVndController>();
    } else {
      _msxPayKrwController = Get.put(MSXPayVndController());
      isFinishControler = true;
    }

    super.initState();
  }

  @override
  void dispose() {
    _msxPayKrwController.isLoadOrderDetail.value = true;
    if (isFinishControler) {
      Get.delete<MSXPayVndController>();
    }
    super.dispose();
  }

  Widget _buildExportImage(BuildContext context) {
    final width = MediaQuery.of(context).size.width; // 也可固定为设计宽
    return Container(
      width: width,
      color: context.cvColors().bgFirst,
      padding: const EdgeInsetsDirectional.symmetric(
          horizontal: MSXUIConstants.commonPageMarginPro),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildQrInfoWidget(),
          _buildOrderInfoWidget(),
        ],
      ),
    );
  }

  /// 核心：按需插入隐藏导出树 → 等一帧 → 截图 → 移除
  Future<Uint8List> _capturePayInfoImage() async {
    final key = GlobalKey(); // 绑定隐藏树的 RepaintBoundary
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (ctx) => IgnorePointer(
        ignoring: true,
        child: Align(
          alignment: Alignment.topLeft,
          child: Transform.scale(
            scale: 0.01, // 极小，但仍会“绘制”
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: _buildExportImage(ctx), // 你的导出版（仅含 A + C）
            ),
          ),
        ),
      ),
    );
    // 插入到顶层 Overlay
    Overlay.of(context, rootOverlay: true).insert(entry);
    try {
      // 等这一帧渲染结束，确保布局/绘制已经发生
      await WidgetsBinding.instance.endOfFrame;
      await Future.delayed(Duration.zero);

      // 选择合适的像素比（清晰度 vs 性能）
      final dpr = MediaQuery.of(context).devicePixelRatio;
      final pr = dpr.clamp(1.8, 2.5).toDouble();

      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary == null) {
        throw StateError('capture boundary is null');
      }

      // // 在 debug 下，如果还标记需要重绘，稍等一帧再试，避免 '!debugNeedsPaint' 断言
      // // （release 下没有这个断言，但等一帧更稳）
      // int spin = 0;
      // // ignore: invalid_use_of_protected_member
      // while (spin < 3 && boundary.debugNeedsPaint) {
      //   await Future.delayed(const Duration(milliseconds: 16));
      //   spin++;
      // }
      // 等这一帧渲染结束，确保布局/绘制已经发生
      await WidgetsBinding.instance.endOfFrame;
      await Future.delayed(Duration.zero);

      final ui.Image image = await boundary.toImage(pixelRatio: pr);

      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      final bytes = byteData!.buffer.asUint8List();

      return bytes;
    } finally {
      // 立刻移除隐藏树，避免常驻造成 rebuild 开销
      entry.remove();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_savo_order_details,
        backgroundColor: context.cvColors().bgFirst,
      ),
      body: _buildOrderDetail(),
    );
  }

  Widget _buildQrInfoWidget({bool? includeCountdown}) {
    return Column(
      children: [
        Text(
          context.l10n().msx_pay_need_pay_currency,
          style: context.cvColors().textThird.s14W400,
        ),
        const SizedBox(height: MSXUIConstants.px_8,),
        Skeletonizer(
          enabled: _msxPayKrwController.isLoadOrderDetail.value,
          child: AutoSizeText(
            '${_msxPayKrwController.krwOrderDetail.value?.fiatAmount} ${_msxPayKrwController.krwOrderDetail.value?.fiat}',
            style: context
                .cvColors()
                .textFirst
                .s28W600
                .copyWith(fontSize: 44, fontWeight: FontWeight.w500),
            maxFontSize: 44,
            maxLines: 1,
          ),
        ),

        const SizedBox(height: MSXUIConstants.px_8,),
        ///倒计时
        if (includeCountdown == true)
          Skeletonizer(
            enabled: _msxPayKrwController.isLoadOrderDetail.value,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "${context.l10n().msx_pay_payment_countdown}：",
                  style: context.cvColors().textFirst.s12W400,
                ),
                if (_msxPayKrwController.isLoadOrderDetail.value != true)
                  Container(
                    width: MSXUIConstants.px_20,
                    height: MSXUIConstants.px_20,
                    alignment: AlignmentDirectional.center,
                    decoration: BoxDecoration(
                        color: context.cvColors().textFirst,
                        borderRadius: BorderRadius.circular(MSXUIConstants.px_2)),
                    child: Text(
                      "${_msxPayKrwController.getMinute(_msxPayKrwController.countDown.value)}",
                      style: context.cvColors().textInverseMain.s12W400,
                    ),
                  ),
                if (_msxPayKrwController.isLoadOrderDetail.value != true)
                  const SizedBox(
                    width: MSXUIConstants.px_4,
                  ),
                if (_msxPayKrwController.isLoadOrderDetail.value != true)
                  Text(
                    ":",
                    style: context.cvColors().textDisable.s12W500,
                  ),
                if (_msxPayKrwController.isLoadOrderDetail.value != true)
                  const SizedBox(
                    width: MSXUIConstants.px_4,
                  ),
                if (_msxPayKrwController.isLoadOrderDetail.value != true)
                  Container(
                    width: MSXUIConstants.px_20,
                    height: MSXUIConstants.px_20,
                    alignment: AlignmentDirectional.center,
                    decoration: BoxDecoration(
                        color: context.cvColors().textFirst,
                        borderRadius: BorderRadius.circular(MSXUIConstants.px_2)),
                    child: Text(
                      "${_msxPayKrwController.getSecond(_msxPayKrwController.countDown.value)}",
                      style: context.cvColors().textInverseMain.s12W400,
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(
          height: MSXUIConstants.px_20,
        ),

        ///二维码页面
        Container(
          padding: const EdgeInsetsDirectional.all(MSXUIConstants.px_4),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MSXUIConstants.px_16),
              border: Border.all(
                  color: context.cvColors().borderSubtle,
                  width: MSXUIConstants.px_1)),
          width: 268,
          height: 268,
          child: Center(
            child: Stack(
              children: [
                Obx(() {
                  return AspectRatio(
                    aspectRatio: 1,
                    child: MSXJCNetWorkImage(
                      _msxPayKrwController.krwOrderDetail.value?.paymentUrl
                          ?.isNotEmpty ==
                          true
                          ? _msxPayKrwController
                          .krwOrderDetail.value!.paymentUrl!
                          : orderInfo?.paymentUrl ?? "",
                      placeholderWidget: Container(
                        color: context.cvColors().inputBackground,
                      ),
                    ),
                  );
                }),
                Positioned.fill(child: Obx(() {
                  bool isExpire = _msxPayKrwController.expire.value;
                  if (isExpire != true) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .6),
                        borderRadius: BorderRadius.circular(MSXUIConstants.px_16)),
                    width: double.infinity,
                    height: double.infinity,
                    child: Center(
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.cvColors().bgFirst,
                          borderRadius: BorderRadius.circular(999)
                        ),
                        child: Text(
                          context.l10n().msx_pay_qr_code_expire,
                          style: context.cvColors().textFirst.s14W500,
                        ),
                        padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: MSXUIConstants.px_16,
                            vertical: MSXUIConstants.px_8),
                      ),
                    ),
                  );
                }))
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderInfoWidget() {
    return Column(
      children: [
        const SizedBox(
          height: MSXUIConstants.px_28,
        ),
        _buildPaymentCollectInfo(),
      ],
    );
  }

  Widget _buildOrderDetail() {
    return LifecycleWrapper(
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(
        () => Column(
          children: [
            Expanded(
                child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height:  MSXUIConstants.px_40,),
                  _buildQrInfoWidget(includeCountdown: true),
                  const SizedBox(
                    height: MSXUIConstants.px_20,
                  ),
                  GestureDetector(
                    child: Container(
                      height: MSXUIConstants.px_32,
                      padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: MSXUIConstants.px_24),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgSecond, // 容器背景色
                        borderRadius:
                            BorderRadius.circular(MSXUIConstants.px_16), // 圆角半径
                      ),
                      child: Column(
                        children: [
                          const Expanded(child: SizedBox()),
                          Obx(() {
                            return Text(
                              context.l10n().msx_pay_save_qr_code,
                              style: _msxPayKrwController.expire.value == true
                                  ? context.cvColors().textDisable.s14W500
                                  : context.cvColors().textFirst.s14W500,
                            );
                          }),
                          const Expanded(child: SizedBox()),
                        ],
                      ),
                    ),
                    onTap: () {
                      if (_msxPayKrwController.expire.value == true) {
                        return;
                      }
                      MSXLoading.show();
                      _capturePayInfoImage().then((res) {
                        MSXLoading.dismiss();
                        MSXHostAppRepository()
                            .hostAppInfoApi
                            .downloadImg(uint8ListTob64(res))
                            .then((value) {
                          if (value == true) {
                            XCMToast.message(context.l10n().msx_pay_save_success);
                            return;
                          }
                          XCMToast.message(context.l10n().msx_pay_save_failed);
                        });
                      }).catchError((e) {
                        XCMToast.message(context.l10n().msx_pay_save_failed);
                        MSXLoading.dismiss();
                      });
                    },
                  ),

                  _buildOrderInfoWidget(),
                  const SizedBox(
                    height: MSXUIConstants.px_12,
                  ),
                  _buildDes(),
                ],
              ),
            )),
            Obx(() {
              bool isExpire = _msxPayKrwController.expire.value;
              if (isExpire == true) {
                return _buildBottomButton();
              }
              return const SizedBox.shrink();
            }),
            const SizedBox(height: MSXUIConstants.px_12,),
            SizedBox(
              height: MediaQuery.of(context).padding.bottom,
            ),
          ],
        ).intoPadding(
            padding: const EdgeInsets.only(
                left: MSXUIConstants.commonPageMarginPro,
                right: MSXUIConstants.commonPageMarginPro,)),
      ),
    );
  }

  /**
   * 收款信息
   */
  Widget _buildPaymentCollectInfo() {
    return Skeletonizer(
      enabled: _msxPayKrwController.isLoadOrderDetail.value,
      child: Container(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().msx_pay_deposit_quantity,
                  style: context.cvColors().textThird.s14W400,
                ),
                Expanded(
                    child: Text(
                  '${_msxPayKrwController.krwOrderDetail.value?.cryptoAmount ?? '--'} ${_msxPayKrwController.krwOrderDetail.value?.crypto ?? '--'}',
                  textAlign: TextAlign.right,
                  style: context.cvColors().textFirst.s14W500,
                )),
              ],
            ),
            const SizedBox(
              height: MSXUIConstants.px_16,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().msx_pay_order_num,
                  style: context.cvColors().textThird.s14W400,
                ),
                Expanded(
                    child: Text(
                  '${_msxPayKrwController.krwOrderDetail.value?.orderId ?? '--'}',
                  textAlign: TextAlign.right,
                  style: context.cvColors().textFirst.s14W500,
                )),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDes() {
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.px_16),
      width: double.infinity,
      decoration: BoxDecoration(
          color: context.cvColors().layerCard,
          borderRadius: BorderRadius.circular(MSXUIConstants.px_8)),
      child: Text(
        context.l10n().msx_pay_payment_tip.format([_msxPayKrwController.userAuth.value?.realName ?? '--']),
        style: context.cvColors().textThird.s12W400,
      ),
    );
  }

  Widget _buildBottomButton() {
    return InkWell(
      onTap: () {
        context.popHybrid(true);
      },
      child: Container(
        height: MSXUIConstants.px_48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: context.cvColors().main,
            borderRadius: BorderRadius.circular(999)),
        child: Text(
          context.l10n().msx_pay_reorder,
          style: context.cvColors().textInverseMain.s16W500,
        ),
      ),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _msxPayKrwController.orderDetail(
            context, orderInfo?.txId, widget.channelCode ?? "", null);
        _msxPayKrwController.startTimer(context);
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _msxPayKrwController.canceTimer();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
