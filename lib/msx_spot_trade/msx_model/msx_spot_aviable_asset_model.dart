
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

/// 现货可用资产model
class MSXAvailableAsset {
  Map<String, MSXAvailable>? asset; //key:现货是币种名，杠杆是市场名 ， value：可用
  MSXBizType? bizType;

  MSXAvailableAsset({this.asset, this.bizType});
}

class MSXAvailable {
  String? quotaCurrency;
  String? quoteAvailable;
  String? baseCurrency;
  String? baseAvailable;

  MSXAvailable(
      {this.quoteAvailable,
      this.quotaCurrency,
      this.baseAvailable,
      this.baseCurrency});
}
