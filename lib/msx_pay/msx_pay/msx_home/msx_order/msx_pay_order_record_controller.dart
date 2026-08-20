import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_order_model.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

enum MSXOrderRecordType {
  payment,
  buyAndSell,
}

/// 控制器：MSXPayHomeController
class MSXPayOrderRecordController extends GetxController {
  RxString expireTime = ''.obs;
  MSXOrderRecordType currentOrderRecordType = MSXOrderRecordType.payment;

  /// about payment order list param
  String? paymentState;
  final List<MSXPayPaymentOrderModel> paymentDataArray = [];
  late int paymentCurrentPage = 1;
  RxBool paymentIsWaitingLoad = true.obs;
  late bool paymentHasNextPage = true;
  late DateTime paymentStartTime, paymentEndTime;
  int? paymentTxType;
  String? paymentCurrentTypeDisplayName;
  String? paymentCurrentStatusDisplayName;
  String? paymentStatus; // 1-处理中 2-成功 3-失败
  final paymentRefreshController = RefreshController(initialRefresh: false);
  /// about buy or sell order list param
  final List<MSXPayOrderModel> bsDataArray = [];
  late int bsCurrentPage = 1;
  RxBool bsIsWaitingLoad = true.obs;
  late bool bsHasNextPage = true;
  late DateTime bsStartTime, bsEndTime;
  int? bsTxType;
  String? bsCurrentTypeDisplayName;
  String? bsCurrentStatusDisplayName;
  String? bsStatus; // 1-处理中 2-成功 3-失败
  final bsRefreshController = RefreshController(initialRefresh: false);

  ///network
  final networkRepository = MSXPayRepository();

  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
    var last30 = getSubtractDay(30);
    bsStartTime = last30.first;
    bsEndTime = last30.second;
    paymentStartTime = last30.first;
    paymentEndTime = last30.second;
  }

//
  _bsFinishLoad() {
    if (bsRefreshController.isLoading) {
      bsRefreshController.loadComplete();
    }
    if (bsRefreshController.isRefresh) {
      bsRefreshController.refreshCompleted();
    }
    bsIsWaitingLoad.value = false;
  }

  //buy&&sell
  void bsRefreshData({bool isRefresh = true}) async {
    if (isRefresh) {
      bsCurrentPage = 1;
      bsDataArray.clear();
      bsIsWaitingLoad.value = true;
    } else {
      bsCurrentPage++;
    }
    await fetchOrderRecord();
    _bsFinishLoad();
  }

  Future fetchOrderRecord() async {
    List<MSXPayOrderModel>? result;
    try {
      result = await networkRepository.fetchOrderRecordList(
          status: bsStatus,
          page: bsCurrentPage,
          startTime: bsStartTime.millisecondsSinceEpoch,
          endTime: bsEndTime.millisecondsSinceEpoch,
          pageSize: 20);
    } catch (e) {}
    if (result != null) {
      bsDataArray.addAll(result);
      bsHasNextPage = result.length >= 20;
    }
    bsIsWaitingLoad.value = false;
  }

  //payment
  void paymentRefreshData({bool isRefresh = true}) async {
    if (isRefresh) {
      paymentCurrentPage = 1;
      paymentDataArray.clear();
      paymentIsWaitingLoad.value = true;
    } else {
      paymentCurrentPage++;
    }
    await paymentOrderRecord();
    _paymentFinishLoad();
  }

  Future paymentOrderRecord() async {
    List<MSXPayPaymentOrderModel>? result;
    try {
      result = await networkRepository.fetchPaymentOrderRecordList(
          txType: paymentTxType,
          status: paymentStatus,
          page: paymentCurrentPage,
          startTime: paymentStartTime.millisecondsSinceEpoch,
          endTime: paymentEndTime.millisecondsSinceEpoch,
          pageSize: 20);
    } catch (e) {}
    if (result != null) {
      paymentDataArray.addAll(result);
      paymentHasNextPage = result.length >= 20;
    }
    paymentIsWaitingLoad.value = false;
  }

  _paymentFinishLoad() {
    if (paymentRefreshController.isLoading) {
      paymentRefreshController.loadComplete();
    }
    if (paymentRefreshController.isRefresh) {
      paymentRefreshController.refreshCompleted();
    }
    paymentIsWaitingLoad.value = false;
  }

  void onClose() {
    paymentRefreshController.dispose();
    bsRefreshController.dispose();
    super.onClose();
  }
}
