import 'package:msx/msx_k_line/msx_early_warning/msx_enum/msx_early_warning_enum.dart';

class MSXEarlyWarningModel {
  /// id
  int? id;

  /// 业务类型 SPOT、FUTURES
  String? bizType;

  /// 交易对id
  int? symbolId;

  /// 预警类型0：价格达到，1：价格上涨至，2：价格下跌至，3：24小时涨幅超过，4：24小时跌幅超过
  MSXEarlyWarningType? type;

  /// 预警价格或涨跌幅
  num? targetValue;

  /// 是否重复提醒0否，1是
  int? repeatEnabled;

  MSXEarlyWarningModel({
    this.id,
    this.bizType,
    this.symbolId,
    this.type,
    this.targetValue,
    this.repeatEnabled,
  });

  MSXEarlyWarningModel.fromMap(Map<String, dynamic> data) {
    id = data['id'];
    bizType = data['bizType'];
    symbolId = data['symbolId'];
    type = MSXEarlyWarningType.fromValue(
      data['type'],
    );
    targetValue = data['targetValue'];
    repeatEnabled = data['repeatEnabled'];
  }
}

class MSXEarlyWarningAlertTypeModel {
  int? code;
  String? name;

  MSXEarlyWarningAlertTypeModel({this.code, this.name});

  MSXEarlyWarningAlertTypeModel.fromMap(Map<String, dynamic> data) {
    code = data['code'];
    name = data['name'];
  }
}
