import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';

class MSXJCFuturesShareModel {
  String positionSide = "";
  String positionSideLabel = "";
  String positionTypeLabel = ""; //全仓、逐仓类型
  double floatRealised;
  String title = "";
  String futureType = "";
  int leverage = 0;
  String futuresRoiValue = "";
  double rawRoi = 0;
  String value = "";
  String buySymble = "";
  String openPrice = "";
  String titleLabelName = "";
  String newPriceText = "";
  String inviteCode = "";
  String inviteCodeImage = "";
  String symbol = "";
  String qrAddress = "";
  int positions = 0;
  // 是否是分享带单员
  bool isShareLeader = false;

  /// 收益率时间段
  MSXRecentDays? days;

  MSXJCFuturesShareModel({
    required this.positionSide,
    required this.positionSideLabel,
    required this.floatRealised,
    required this.title,
    required this.futureType,
    required this.leverage,
    required this.futuresRoiValue,
    required this.rawRoi,
    required this.value,
    required this.buySymble,
    required this.openPrice,
    required this.titleLabelName,
    required this.newPriceText,
    required this.inviteCode,
    required this.inviteCodeImage,
    required this.symbol,
    required this.qrAddress,
    this.positionTypeLabel = '',
    this.positions = 0,
  });

  get leverageLabel => "${leverage}x";

  get typeSideLeverageLabel {
    var label = " · ${futureType} · ${positionSideLabel}";
    if (leverage > 0) {
      return "${label} · ${leverageLabel}";
    }
    return label;
  }
}
