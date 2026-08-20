import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';

class MSXPayOrderRecordInfoArgs {
  final MSXPayOrderModel? orderModel;
  final MSXPayTransactionModel? transactionModel;
  final bool? isBackHome;

  MSXPayOrderRecordInfoArgs({
    this.orderModel,
    this.transactionModel,
    this.isBackHome,
  });
}
