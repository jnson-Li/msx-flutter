import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_pay/msx_krw/msx_controller/msx_pay_krw_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:stop_watch_timer/stop_watch_timer.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';

class MSXPayVndController extends MSXPayKrwController {
  /**
   * 创建订单
   */
  @override
  Future<void> createOrder(BuildContext context, String? channelCode, String? fiat,
      String? fiatAmount, String? crypto, int? cardId) async {
    MSXLoading.show();
    await msxPayKrwRepository
        .createOrder(channelCode, fiat, fiatAmount, crypto, null)
        .then((value) {
      MSXLoading.dismiss();
      if (value != null) {
        context.popHybrid();
        context.push(
            '${MSXPayRouterManifest.MSXPayVndOrderPage}?channelCode=${channelCode}',
            extra: json.encode(value.toJson()));
      }
    });
  }

  @override
  void canNextByConfirmOrder() {
    if (msxPayKrwModel.value != null) {
      isCanNextConirmOrder.value = true;
      update();
    }
  }

  RxBool expire = false.obs;

  @override
  void handlerCancle(BuildContext context, MSXPayOrderRecordInfoArgs? args) {
    if (args?.orderModel != null) args?.orderModel?.status = 'EXPIRE';
    expire.value = true;
  }

  /// 轮播的定时器
  Timer? _carouselTimer;

  int count = 0;

  String? txId;
  String? channelCode;
  MSXPayOrderRecordInfoArgs? args;

  @override
  Future<void> orderDetail(BuildContext context, String? txId,
      String channelCode, MSXPayOrderRecordInfoArgs? args) async {
    this.txId = txId;
    this.channelCode = channelCode;
    this.args = args;
    await msxPayKrwRepository.orderDetail(txId, channelCode).then((value) {
      krwOrderDetail.value = value;
      isLoadOrderDetail.value = false;
      if (value != null) {
        int expireTime = krwOrderDetail.value?.expireTime ?? 0;
        if (isMilliseconds(expireTime) != true) {
          expireTime *= 1000;
        }
        int systemTime = krwOrderDetail.value?.systemTime ?? 0;
        if (isMilliseconds(systemTime) != true) {
          systemTime *= 1000;
        }
        int countDownForExchangeRate =
            (expireTime - (systemTime)) ~/ 1000;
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
        if (msxPayOrderStatus == MSXPayOrderStatus.completed) {
          context.popHybrid();

          ///订单完成
          context.push(MSXPayRouterManifest.MSXPayOrderRecordInfoPage,
              extra:
              MSXPayOrderRecordInfoArgs(orderModel: krwOrderDetail.value));
        }
      }
      update();
    });
  }

  /**
   * 开启倒计时
   */
  @override
  void startTimer(BuildContext context) {
    const period = Duration(seconds: 1);
    canceTimer();
    _carouselTimer = Timer.periodic(period, (timer) {
      countDown.value--;
      count++;
      if (count == 10) {
        count = 0;

        ///每10s刷新下订单状态
        orderDetail(context, txId, channelCode ?? "", args);
      }
      countDown.refresh();
      if (countDown <= 0) {
        if (!isFinishPage) {
          canceTimer();
          msxPayOrderStatus = MSXPayOrderStatus.expire;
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
  @override
  void canceTimer() {
    if (_carouselTimer != null) {
      _carouselTimer?.cancel();
      _carouselTimer = null;
    }
  }

  @override
  void dispose() {
    canceTimer();
    _stopWatchTimer?.dispose();
    super.dispose();
  }

  StopWatchTimer? _stopWatchTimer;

  RxString displayMinForExchangeRate = "00".obs;
  RxString displaySecForExchangeRate = "00".obs;


  @override
  Future<void> queto(String? channelCode, String? fiat, String? fiatAmount,
      String? crypto) async {
    await super.queto(channelCode, fiat, fiatAmount, crypto);
    int expireTime = msxPayKrwModel.value?.expireTime ?? 0;
    if (isMilliseconds(expireTime) != true) {
      expireTime *= 1000;
    }
    int countDownForExchangeRate =
        expireTime - (DateTime.now().millisecondsSinceEpoch);
    countDownForExchangeRate = max(0, countDownForExchangeRate);
    _stopWatchTimer = StopWatchTimer(
        mode: StopWatchMode.countDown,
        presetMillisecond: countDownForExchangeRate,
        onEnded: () {
          finishPage.value = true;
        },
        onChangeRawSecond: (sec) {
          displayMinForExchangeRate.value =
              StopWatchTimer.getDisplayTimeMinute(sec * 1000);
          displaySecForExchangeRate.value =
              StopWatchTimer.getDisplayTimeSecond(sec * 1000);
        });
    _stopWatchTimer?.onStartTimer();
  }

  RxBool finishPage = false.obs;
}
