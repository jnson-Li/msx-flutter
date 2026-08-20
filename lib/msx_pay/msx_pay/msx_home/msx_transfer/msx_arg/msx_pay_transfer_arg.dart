import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';

class MSXPayTransactionRecordInfoArgs {
  final MSXPayTransactionModel transaction;
  final bool? isBackHome;

  MSXPayTransactionRecordInfoArgs({
    required this.transaction,
    this.isBackHome,
  });
}
