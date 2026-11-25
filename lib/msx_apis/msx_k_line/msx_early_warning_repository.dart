import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_model/msx_early_warning_model.dart';

class MSXEarlyWarningRepository {
  final String _exMarket = '/ex/market';

  /// 新增预警
  String get _userConfigAdd => '$_exMarket/private/user-config/add';

  /// 预警查询
  String get _userConfigList => '$_exMarket/private/user-config/list';

  /// 预警类型下拉
  String get _userConfigAlertOptions =>
      '$_exMarket/private/user-config/alert-options';

  /// 预警删除
  String get _userConfigDelete => '$_exMarket/private/user-config/delete';
}

extension MSXEarlyWarningRequest on MSXEarlyWarningRepository {
  /// 新增预警
  /// [bizType] 业务类型 SPOT,FUTURES
  /// [symbolId] 交易对id
  /// [type] 预警类型0：价格达到，1：价格上涨至，2：价格下跌至，3：24小时涨幅超过，4：24小时跌幅超过
  /// [targetValue] 预警价格或涨跌幅
  /// [repeatEnabled] 是否重复提醒0否，1是
  Future<bool?> addEarlyWarning({
    required String bizType,
    required int symbolId,
    required int type,
    required num targetValue,
    required int repeatEnabled,
  }) async {
    final parameters = {
      'bizType': bizType,
      'symbolId': symbolId,
      'type': type,
      'targetValue': targetValue,
      'repeatEnabled': repeatEnabled,
    };
    final result = await MSXRequest().post(path: _userConfigAdd, data: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 预警查询
  /// [bizType] 业务类型 SPOT,FUTURES
  /// [symbolId] 交易对id
  Future<List<MSXEarlyWarningModel>?> getEarlyWarningList(
      {String? bizType, int? symbolId}) async {
    var parameters = {
      'bizType': bizType,
      'symbolId': symbolId,
    };
    parameters.removeWhere((key, value) => value == null);
    final result =
        await MSXRequest().get(path: _userConfigList, queryParameters: parameters);
    if (result is List) {
      return result.map((e) => MSXEarlyWarningModel.fromMap(e)).toList();
    }
    return null;
  }

  /// 预警类型下拉
  Future<List<MSXEarlyWarningAlertTypeModel>?> getAlertOptions() async {
    final result = await MSXRequest().get(path: _userConfigAlertOptions);
    if (result is List) {
      return result.map((e) => MSXEarlyWarningAlertTypeModel.fromMap(e)).toList();
    }
    return null;
  }

  /// 预警删除
  Future<bool?> deleteEarlyWarning({required List<int> ids}) async {
    final parameters = {
      'ids': ids,
    };
    final result = await MSXRequest()
        .delete(
          path: _userConfigDelete, queryParameters: parameters,
        );
    if (result is bool) {
      return result;
    }
    return null;
  }
}
