import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_qr_result_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_cexpay_transfer_by_model.dart';

enum MSXPayEnterAmountFromType {
  scanPay, // 扫码付款
  transfer, // 转账
  home, //转账是首页的情况
  gatewayScanPay, // 网关扫码支付
}

class MSXPayEnterAmountPageArgs {
  final MSXUserInfoModel? userInfo;
  final MSXPayQrResultModel? qrCodeResult;
  final MSXPayTransferByModel? transferBy;
  final MSXPayEnterAmountFromType fromType;

  MSXPayEnterAmountPageArgs(
      {required this.fromType, this.userInfo, this.qrCodeResult, this.transferBy});
}
