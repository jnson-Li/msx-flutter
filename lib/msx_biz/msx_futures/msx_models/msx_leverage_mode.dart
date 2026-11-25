
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';

class MSXJCLeverageMode {

  // 杠杆模式:1,2
  MSXJCLeverModeType? leverageMode;
  // 仓位类型:CROSSED(全仓);ISOLATED(逐仓),可用值:CROSSED,ISOLATED
  String? positionType;
  // 双向持仓简约: 逐仓、全仓，保证金模式调整是否对全部合约生效
  bool? positionTypeAllSymbol;

  MSXJCLeverageMode.fromJson(Map<String, dynamic> json) {
    leverageMode = MSXJCLeverModeType.fromValue(
      json['leverageMode'] ?? 2,
    );
    positionType = json['positionType'];
    positionTypeAllSymbol = json['positionTypeAllSymbol'];
  }

  // 是否为简约模式
  bool get isSimpleMode {
    return leverageMode == MSXJCLeverModeType.ReductionMode;
  }
}