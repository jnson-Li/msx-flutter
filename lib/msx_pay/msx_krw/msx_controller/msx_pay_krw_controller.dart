import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_deposit/msx_controller/msx_pay_deposit_controller.dart';
import 'package:msx/msx_pay/msx_savo/msx_comoon/msx_commons_params.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_cert/msx_cexpay_kyc_person_tool.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_pay_alert.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_model/msx_pay_krw_bank_card_model.dart';
import 'package:msx/msx_pay/msx_krw/msx_model/msx_pay_krw_model.dart';

class MSXPayKrwController extends MSXPayDepositController {
  late MSXPayKrwRepository _msxPayKrwRepository;
  Rx<MSXPayKrwModel?> msxPayKrwModel = Rx<MSXPayKrwModel?>(null);
  Rx<MSXPayKrwBankCardModel?> defaultBankCardForPay =
      Rx<MSXPayKrwBankCardModel?>(null);
  Rx<MSXPayOrderModel?> krwOrderDetail = Rx<MSXPayOrderModel?>(null);

  Rx<MSXUserAuthInfoVo?> userAuth = Rx<MSXUserAuthInfoVo?>(null);
  MSXPayOrderRecordInfoArgs? args;

  ///页面预加载状态
  RxBool isLoadConfirmOrder = true.obs;
  RxBool isLoadOrderDetail = true.obs;

  ///页面下一步订单
  RxBool isCanNextConirmOrder = false.obs;

  ///防止接口详情慢触发倒计时
  RxInt countDown = 999.obs;

  /// 轮播的定时器
  Timer? _carouselTimer;

  ///是否关闭页面
  bool isFinishPage = false;

  MSXPayOrderStatus? msxPayOrderStatus;

  MSXPayKrwRepository get msxPayKrwRepository => _msxPayKrwRepository;

  @override
  void onInit() {
    super.onInit();
    initKrcInfo();
    _msxPayKrwRepository = MSXPayKrwRepository();
  }

  void setArgs(MSXPayOrderRecordInfoArgs? args) {
    this.args = args;
  }

  void initKrcInfo() async {
    userAuth.value = await MSXPayKycPersonTool().getUserAuthInfo();
    update();
  }

  ///判断韩国确认订单是否可以下一步
  void canNextByConfirmOrder() {
    if (msxPayKrwModel.value != null && defaultBankCardForPay.value != null) {
      isCanNextConirmOrder.value = true;
      update();
    }
  }

  void copy(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    XCMToast.success(context.l10n().copy_success);
  }

  /**
   * 汇率
   */
  Future<void> queto(String? channelCode, String? fiat, String? fiatAmount,
      String? crypto) async {
    await _msxPayKrwRepository
        .quote(channelCode, fiat, fiatAmount, crypto)
        .then((value) {
      isLoadConfirmOrder.value = false;
      if (value != null) {
        msxPayKrwModel.value = value;
      }
      canNextByConfirmOrder();
      update();
    });
  }

  /**
   * 创建订单
   */
  Future<void> createOrder(BuildContext context, String? channelCode, String? fiat,
      String? fiatAmount, String? crypto, int? cardId) async {
    MSXLoading.show();
    await _msxPayKrwRepository
        .createOrder(channelCode, fiat, fiatAmount, crypto, cardId)
        .then((value) {
      MSXLoading.dismiss();
      if (value != null) {
        context.popHybrid();
        if (channelCode?.toUpperCase() == ALCHEMY_INDIA) {
          pushToWebView(url: value.paymentUrl);
        } else {
          context.push(
              '${MSXPayRouterManifest.MSXPayOrderlPage}?txId=${value.txId}&channelCode=${channelCode}');
        }
      }
    });
  }

  bool isMilliseconds(int timestamp) {
    // 秒级时间戳大概 1e9 ~ 2e9
    // 毫秒级时间戳大概 1e12 ~ 2e12
    return timestamp > 100000000000; // 大于 1e11 基本可以确定是毫秒
  }

  /**
   * 订单详情
   */
  Future<void> orderDetail(BuildContext context, String? txId,
      String channelCode, MSXPayOrderRecordInfoArgs? args) async {
    await _msxPayKrwRepository.orderDetail(txId, channelCode).then((value) {
      krwOrderDetail.value = value;
      isLoadOrderDetail.value = false;
      if (value != null) {
        // countDown.value = value.expireTime ?? 0;
        int expireTime = krwOrderDetail.value?.expireTime ?? 0;
        if (isMilliseconds(expireTime) != true) {
          expireTime *= 1000;
        }
        int systemTime = krwOrderDetail.value?.systemTime ?? 0;
        if (isMilliseconds(systemTime) != true) {
          systemTime *= 1000;
        }
        int countDownForExchangeRate = (expireTime - systemTime) ~/ 1000;
        countDown.value = max(0, countDownForExchangeRate);
        if (countDown.value > 0) {
          //+1秒弥补倒计时偏差
          countDown.value++;
        }
        countDown.refresh();
        if (args?.orderModel != null) {
          //更改状态
          args?.orderModel?.status = value.status;
        }
        msxPayOrderStatus = MSXPayOrderStatus.fromString(value.status);
      }
      update();
    });
  }

  /**
   * 确认订单
   */
  void confirmPay(BuildContext context, String? txId, String? channelCode,
      MSXPayOrderRecordInfoArgs? args) async {
    showBasicDialogMSXPay(
        context: context,
        title: context.l10n().msx_pay_deposit_confirm_payment_complete,

        content:
        context.l10n().msx_pay_deposit_krw_payment_dialog_content.format([
          '${krwOrderDetail.value?.fiatAmount ?? '--'} ${krwOrderDetail.value?.fiat ?? '--'}'
        ]),
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().confirm,
        checkBoxText: context.l10n().msx_pay_deposit_krw_payment_dialog_checkbox,
        positiveOnPressed: () {
          MSXLoading.show();
          _msxPayKrwRepository.confirmOrder(txId, channelCode).then((value) {
            MSXLoading.dismiss();
            if (value ?? false) {
              if (args?.orderModel != null)
                args?.orderModel?.status = 'TRANSFER';
              context.popHybrid();
              context.popHybrid();
              context.push(MSXPayRouterManifest.MSXPayKrwOrderInfoPage,
                  extra: MSXPayOrderRecordInfoArgs(
                      orderModel: krwOrderDetail.value));
            }
          });
        });
  }

  /**
   * 取消订单
   */
  void canelOrder(BuildContext context, String? txId, String? channelCode,
      MSXPayOrderRecordInfoArgs? args) async {
    showBasicDialogMSXPay(
        context: context,
        title: context.l10n().msx_pay_deposit_confirm_cancle_order,
        content: context.l10n().msx_pay_deposit_krw_cancle_order_content,
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().confirm,
        checkBoxText: context.l10n().msx_pay_deposit_krw_cancle_order_checkbox,
        positiveOnPressed: () {
          MSXLoading.show();
          _msxPayKrwRepository.canelOrder(txId, channelCode).then((value) {
            MSXLoading.dismiss();
            if (value ?? false) {
              handlerCancle(context, args);
            }
          });
        });
  }

  void handlerCancle(BuildContext context, MSXPayOrderRecordInfoArgs? args) {
    if (args?.orderModel != null) args?.orderModel?.status = 'EXPIRE';
    context.popHybrid();
    context.popHybrid();
    context.push(MSXPayRouterManifest.MSXPayKrwOrderInfoPage,
        extra: MSXPayOrderRecordInfoArgs(orderModel: krwOrderDetail.value));
  }

  /**
   * 获取分钟
   */
  String getMinute(int countDown) {
    if (countDown <= 0) {
      return '00';
    }
    var minute = (countDown % 3600) ~/ 60;
    if (minute < 10) {
      return '0${minute}';
    } else {
      return '${minute}';
    }
  }

  /**
   * 获取秒
   */
  String getSecond(int countDown) {
    if (countDown <= 0) {
      return '00';
    }
    var second = countDown % 60;
    if (second < 10) {
      return '0${second}';
    } else {
      return '${second}';
    }
  }

  /**
   * 开启倒计时
   */
  void startTimer(BuildContext context) {
    const period = Duration(seconds: 1);
    canceTimer();
    _carouselTimer = Timer.periodic(period, (timer) {
      countDown.value--;
      countDown.refresh();
      if (countDown <= 0) {
        if (!isFinishPage) {
          isFinishPage = true;
          countDown.value = 0;
          handlerCancle(context, args);
        }
      }
    });
  }

  /**
   * 取消倒计时
   */
  void canceTimer() {
    if (_carouselTimer != null) {
      _carouselTimer?.cancel();
      _carouselTimer = null;
    }
  }
}
