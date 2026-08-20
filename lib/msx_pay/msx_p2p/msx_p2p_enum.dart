import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';

enum MSXP2pPricingMethod {
  fixed, //固定价格
  float; //浮动

  String getMethodName(BuildContext context) {
    switch (this) {
      case fixed:
        return context.l10n().fixed_price;
      case float:
        return context.l10n().floating_price;
    }
  }
}

enum MSXP2pFloatingMode {
  ratio, //浮动比例
  amount; //浮动金额

  String getMethodName(BuildContext context) {
    switch (this) {
      case ratio:
        return context.l10n().floating_rate;
      case amount:
        return context.l10n().floating_money;
    }
  }
}

enum MSXP2pSide {
  buy,
  sell;
}

enum MSXP2pType {
  p2pTrading('p2p-trading'),
  thridParty('thrid-party');

  final String value;

  const MSXP2pType(this.value);
}

///otc订单状态
enum MSXP2pOrderStatus {
  waitReceive(0), //等待接单
  waitPay(1), //等待支付
  done(2), //已完成
  waitConfirm(3), //等待确认,等待放行
  appealing(4), //申诉中
  receiveTimeOut(5), //接单超时
  payTimeOut(6), //支付超时
  confirmTimeOut(7), //确认超时，放行超时
  cancel(8), //订单取消
  orderInProgress(9), //下单中
  beingProcessed(10); //处理中

  final int value;

  const MSXP2pOrderStatus(this.value);

  static MSXP2pOrderStatus? fromInt(dynamic value) =>
      values.firstOrNullWhere((element) => element.value == value);

  //以下状态显示倒计时
  bool isShowCounter() {
    return this == waitReceive ||
        this == orderInProgress ||
        this == waitPay ||
        this == waitConfirm ||
        this == payTimeOut ||
        this == confirmTimeOut;
  }

  //当前服务器时间是否已经超过了结束时间
  bool exceed(
      {required int serviceTime, MSXP2pOrderDetailModel? otcOrderDetailModel}) {
    switch (this) {
      case waitReceive:
      case orderInProgress:
        int interval = otcOrderDetailModel?.receiptLimitTime ?? 0;
        int time = otcOrderDetailModel?.createTime ?? 0;
        int endTime = time + (interval * 60 * 1000);
        return serviceTime > endTime;
      case waitPay:
        int interval = otcOrderDetailModel?.repayLimitTime ?? 0;
        int time = otcOrderDetailModel?.receiptTime ?? 0;
        int endTime = time + (interval * 60 * 1000);
        return serviceTime > endTime;
      case waitConfirm:
        int interval = otcOrderDetailModel?.confirmLimitTime ?? 0;
        int time = otcOrderDetailModel?.repayTime ?? 0;
        int endTime = time + (interval * 60 * 1000);
        return serviceTime > endTime;
      case payTimeOut:
      case confirmTimeOut:
        int interval = otcOrderDetailModel?.appealLimitTime ?? 0;
        int time = otcOrderDetailModel?.endTime ?? 0;
        int endTime = time + (interval * 60 * 1000);
        return serviceTime > endTime;
      default:
        return true;
    }
  }

  //获取倒计时的结束时间
  int getEndTime(
      {required int serviceTime, MSXP2pOrderDetailModel? otcOrderDetailModel}) {
    switch (this) {
      case waitReceive:
      case orderInProgress:
        int interval = otcOrderDetailModel?.receiptLimitTime ?? 0;
        int time = otcOrderDetailModel?.createTime ?? 0;
        int endTime = time + (interval * 60 * 1000);
        return endTime > serviceTime ? endTime : serviceTime;
      case waitPay:
        int interval = otcOrderDetailModel?.repayLimitTime ?? 0;
        int time = otcOrderDetailModel?.receiptTime ?? 0;
        int endTime = time + (interval * 60 * 1000);
        return endTime > serviceTime ? endTime : serviceTime;
      case waitConfirm:
        int interval = otcOrderDetailModel?.confirmLimitTime ?? 0;
        int time = otcOrderDetailModel?.repayTime ?? 0;
        int endTime = time + (interval * 60 * 1000);
        return endTime > serviceTime ? endTime : serviceTime;
      case payTimeOut:
      case confirmTimeOut:
        int interval = otcOrderDetailModel?.appealLimitTime ?? 0;
        int time = otcOrderDetailModel?.endTime ?? 0;
        int endTime = time + (interval * 60 * 1000);
        return endTime > serviceTime ? endTime : serviceTime;
      default:
        return 0;
    }
  }

  String typeName(BuildContext context, {String? sellUserId}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case waitReceive:
        return context.l10n().otc_order_pay_status_one;
      case waitPay:
        return context.l10n().otc_waitting_pay;
      case done:
        return context.l10n().otc_order_pay_status_three;
      case waitConfirm:
        return isSell
            ? context.l10n().otc_buy_order_detail_order_wait_check
            : context.l10n().otc_order_detail_title_status_3;
      case appealing:
        return context.l10n().otc_order_pay_status_five;
      case receiveTimeOut:
        return context.l10n().otc_order_pay_status_six;
      case payTimeOut:
        return context.l10n().otc_order_pay_status_seven;
      case confirmTimeOut:
        return isSell
            ? context.l10n().otc_order_pay_status_eight
            : context.l10n().otc_order_detail_title_status_2;
      case cancel:
        return context.l10n().otc_order_cancel;
      case orderInProgress:
        return context.l10n().otc_order_pay_status_one;
      case beingProcessed:
        return context.l10n().wallet_fiat_order_pending;
      default:
        return '';
    }
  }

  String tips(BuildContext context, {String? sellUserId, int? repayLimitTime}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case waitReceive:
      case orderInProgress:
        return context.l10n().otc_buy_order_detail_tips;
      case waitPay:
        return isSell
            ? context
                .l10n()
                .otc_detail_tip
                .format([(repayLimitTime ?? 0).toString()])
            : context.l10n().p2p_trade_tip1;
      case done:
        return context.l10n().p2p_order_completed;
      case waitConfirm:
        return isSell
            ? context.l10n().otc_buy_order_detail_order_status_3
            : context.l10n().p2p_trade_tip1;
      case appealing:
        return context.l10n().p2p_arbitration_content;
      case receiveTimeOut:
        return context.l10n().otc_buy_order_detail_tips;
      case payTimeOut:
        return isSell
            ? context.l10n().otc_buy_order_detail_order_status_6
            : context.l10n().p2p_trade_tip1;
      case confirmTimeOut:
        return isSell
            ? context.l10n().otc_buy_order_detail_order_status_7
            : context.l10n().p2p_cancel_appeal_order_tips;
      case cancel:
        return isSell
            ? context.l10n().p2p_order_cancelled
            : context.l10n().p2p_order_cancelled_content;
      default:
        return '';
    }
  }

  //是否显示温馨提示
  bool isShowTips({String? sellUserId, int? types}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case waitReceive:
      case orderInProgress:
      case waitPay:
      case waitConfirm:
      case appealing:
      case payTimeOut:
      case confirmTimeOut:
        return !isSell;
      case receiveTimeOut:
        return types == 0;
      default:
        return false;
    }
  }

  //是否显示支付信息区域
  bool isShowPayInfo({String? sellUserId}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case waitPay:
      case waitConfirm:
      case appealing:
      case payTimeOut:
      case confirmTimeOut:
        return !isSell;
      default:
        return false;
    }
  }

  //是否显示买家实名
  bool isShowBuyer({String? sellUserId}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case waitPay:
      case done:
      case waitConfirm:
      case appealing:
      case payTimeOut:
      case confirmTimeOut:
      case cancel:
      default:
        return false;
    }
  }

  //以下状态显示收款方式
  bool isShowPayment({int? types, String? sellUserId}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case cancel:
      case confirmTimeOut:
      case appealing:
      case waitConfirm:
      case done:
      case waitReceive:
      case orderInProgress:
        return isSell;
      case receiveTimeOut:
        return types == 1;
      default:
        return false;
    }
  }

  //是否显示下单时间
  bool isShowOrderTime({int? types, String? sellUserId}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case cancel:
      case done:
        return true;
      case confirmTimeOut:
      case payTimeOut:
      case appealing:
      case waitConfirm:
      case waitPay:
      case waitReceive:
      case orderInProgress:
        return isSell;
      case receiveTimeOut:
        return types == 1;
      default:
        return false;
    }
  }

  //是否显示下方按钮区域
  bool isShowBottomBtn({String? sellUserId}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case waitPay:
        return !isSell;
      case waitConfirm:
      case payTimeOut:
      case confirmTimeOut:
      case appealing:
      case waitReceive:
      case orderInProgress:
        return true;
      default:
        return false;
    }
  }

  //first:左边按钮类型，second：右边按钮类型
  Pair<MSXOrderBtn, MSXOrderBtn> buttonType({String? sellUserId}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case waitPay:
        return isSell
            ? const Pair(MSXOrderBtn.none, MSXOrderBtn.none)
            : const Pair(MSXOrderBtn.cancel, MSXOrderBtn.payed);
      case payTimeOut:
        return isSell
            ? const Pair(MSXOrderBtn.appealing, MSXOrderBtn.received)
            : const Pair(MSXOrderBtn.cancel, MSXOrderBtn.payed);
      case waitConfirm:
        return isSell
            ? const Pair(MSXOrderBtn.confirm, MSXOrderBtn.none)
            : const Pair(MSXOrderBtn.appealingGray, MSXOrderBtn.none);
      case confirmTimeOut:
        return isSell
            ? const Pair(MSXOrderBtn.appealing, MSXOrderBtn.confirm)
            : const Pair(MSXOrderBtn.appealing, MSXOrderBtn.none);
      case appealing:
        return isSell
            ? const Pair(
                MSXOrderBtn.confirmCloseAppealing, MSXOrderBtn.appealingDetail)
            : const Pair(
                MSXOrderBtn.cancelCloseAppealing, MSXOrderBtn.appealingDetail);
      case waitReceive:
      case orderInProgress:
        return isSell
            ? const Pair(MSXOrderBtn.cancel, MSXOrderBtn.none)
            : const Pair(MSXOrderBtn.none, MSXOrderBtn.none);
      default:
        return const Pair(MSXOrderBtn.none, MSXOrderBtn.none);
    }
  }

  MSXOrderBtn chatButtonType({String? sellUserId}) {
    bool isSell = sellUserId == MSXUserInfoManager().userId;
    switch (this) {
      case waitPay:
        return isSell ? MSXOrderBtn.none : MSXOrderBtn.goPay;
      case payTimeOut:
        return isSell ? MSXOrderBtn.appealing : MSXOrderBtn.goPay;
      case confirmTimeOut:
        return MSXOrderBtn.appealing;
      default:
        return MSXOrderBtn.none;
    }
  }
}

//卖的情况：
///商家：    等待付款：无按钮
///         支付超时：申诉，我已收款
///         等待确认：确认放行
///         确认超时：申诉，确认放行
///         申诉：确认放行并关闭申述，申诉详情
///
/// 用户：  等待付款 ： 取消订单，我已付款
///        支付超时 ： 取消订单，我已付款
///        等待放行： 置灰 申诉
///        放行超时：申诉
///          申诉：取消订单并关闭申述，申诉详情
///
// 买的情况：反过来的情况
///     商家：    等待接单：不显示订单
///             等待付款：取消订单，我已付款
///             等待放行： 置灰 申诉
///
///       用户：等待接单：取消订单
///            等待付款：无按钮
///            等待确认：确认放行
enum MSXOrderBtn {
  appealingGray, //置灰申诉
  appealing, //申诉
  received, //我已收款
  payed, //我已付款
  confirm, //确认放行
  cancel, //取消订单
  confirmCloseAppealing, //确认放行并关闭申述
  cancelCloseAppealing, //取消订单并关闭申述
  appealingDetail, //申诉详情
  none, //啥都没

  goPay; //去付款

  String getButtonTypeContent(BuildContext context) {
    switch (this) {
      case appealingGray:
      case appealing:
        return context.l10n().otc_buy_order_detail_order_wait_appeal;
      case received:
        return context.l10n().otc_buy_order_detail_order_receive_money;
      case payed:
        return context.l10n().otc_buy_order_detail_is_pay;
      case confirm:
        return context.l10n().otc_buy_order_detail_order_sure_give;
      case cancel:
        return context.l10n().otc_buy_order_detail_cancel;
      case confirmCloseAppealing:
        return context.l10n().otc_buy_order_detail_order_sell_fangxing;
      case cancelCloseAppealing:
        return context.l10n().otc_buy_order_detail_cancel_appeal;
      case appealingDetail:
        return context.l10n().otc_appeal_detail_detail;
      case goPay:
        return context.l10n().otc_go_pay;
      default:
        return '';
    }
  }
}

/// 商家申请审核状态
enum MSXBusinessApplicationStatus {
  ///0：未认证 1:审核中  2:审核失败  3:审核成功
  notCertified(0),
  underReview(1),
  auditFailed(2),
  auditSuccess(3);

  final int value;

  const MSXBusinessApplicationStatus(this.value);

  static MSXBusinessApplicationStatus? fromInt(dynamic value) =>
      MSXBusinessApplicationStatus.values.firstOrNullWhere(
          (element) => element.value.toString() == value.toString());
}
