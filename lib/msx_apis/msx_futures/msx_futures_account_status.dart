import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

enum _UnavailableAccountStatus { missingBusinessCode }

/// 仅用于合约 account/info：HTTP 200 的空对象兼容为未开户。
/// 非空响应仍需成功业务码；缺失码与成功响应中的空 data 必须区分。
dynamic decodeFuturesAccountStatusResponse(Response<dynamic> response) {
  try {
    if (response.statusCode == 200) {
      final raw = response.data;
      final body = raw is String ? jsonDecode(raw) : raw;
      if (body is Map && body.isEmpty) return <String, dynamic>{};
      if (body is! Map || body['code'] == null) {
        logger.w('Futures account status ignored: missing business code, '
            'path=${response.requestOptions.uri.path}');
        return _UnavailableAccountStatus.missingBusinessCode;
      }
    }
    return MSXDioWrapper.responseWrapper(response);
  } on FormatException catch (_, stack) {
    // 仅在新增开户解码边界去掉原始响应片段，公共 GET 日志及脱敏规则保持原样。
    Error.throwWithStackTrace(
        const FormatException('Invalid futures account status JSON'), stack);
  }
}

/// null 表示忽略本次查询，不更新状态、不弹窗，也不能据此放行交易。
/// 只有空对象或明确的 open=false 表示未开户；缺失/非法字段不能猜测权限。
bool? futuresAccountOpenStatus(dynamic data) {
  if (data == _UnavailableAccountStatus.missingBusinessCode) return null;
  if (data is Map) {
    if (data.isEmpty) return false;
    if (data['open'] is bool) return data['open'] as bool;
  }
  logger.w('Futures account status ignored: missing or invalid open field');
  return null;
}
