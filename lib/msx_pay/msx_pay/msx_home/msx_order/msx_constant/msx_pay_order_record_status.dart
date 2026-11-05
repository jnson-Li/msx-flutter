import 'package:msx/msx_common/msx_common_export.dart';

class MSXPayOrderRecordStatus {
  static const String pending = "PENDING";
  static const String transfer = "TRANSFER";
  static const String expire = "EXPIRE";
  static const String completed = "COMPLETED";
  static const String failed = "FAILED";
  static const String unknown = "UNKNOWN";
  static const String REVIEW="REVIEW";
  //取消
  static const String canceled="CANCELED";

  static String localized(BuildContext context, String? status,String tradeType) {
    switch (status) {
      case REVIEW:
        return context.l10n().msx_pay_remittance_review;
      case canceled:
        return context.l10n().msx_pay_order_status_expire;
      case "PENDING":
        return context.l10n().msx_pay_order_status_pending;
      case "TRANSFER":
        if(tradeType.toLowerCase()=='buy') {
          return context
              .l10n()
              .msx_pay_order_status_transfer;
        }else{
          return context.l10n().msx_pay_order_status_pending;
        }
      case "EXPIRE":
        return context.l10n().msx_pay_order_status_expire;
      case "COMPLETED":
        return context.l10n().msx_pay_order_status_completed;
      case "FAILED":
        return context.l10n().msx_pay_order_status_failed;
      default:
        return '';
    }
  }
}
