/// 仅投影 RWA 余额详情的业务码、币种及余额字段，不采集身份和自由文本。
/// 金额沿用协议原始值，不计算、不舍入；预算限制异常响应的递归规模。
Object? msxRwaBalanceDiagnosticResponse(String url, Object? body) {
  if (Uri.tryParse(url)?.path != '/ex/future-u/user/rwa/balance/detail' ||
      body == null) {
    return null;
  }
  const amounts = {
    'availableBalance',
    'isolatedMargin',
    'crossedMargin',
    'openOrderMarginFrozen',
    'walletBalance',
    'bonus',
    'coupon',
  };
  const codes = {'code', 'returnCode', 'rc', 'mc', 'coin'};
  final number = RegExp(r'^-?[0-9]{1,24}(\.[0-9]{1,18})?$');
  final code = RegExp(r'^(?:-?[0-9]{1,8}|[A-Za-z][A-Za-z0-9_.-]{0,47})$');
  var remainingNodes = 30;

  // 只沿已知响应容器递归；非对象响应保留类型，区分无响应与异常结构。
  Object? project(Object? value, int depth) {
    if (depth > 5 || remainingNodes-- <= 0) return {'truncated': true};
    if (value is! Map) return {'bodyType': value.runtimeType.toString()};
    final result = <String, Object?>{};
    for (final field in const ['data', 'result', 'msgInfo']) {
      if (value.containsKey(field)) {
        result[field] = project(value[field], depth + 1);
      }
    }
    for (final field in {...amounts, ...codes, 'success'}) {
      final raw = value[field];
      if (field == 'success' && raw is bool) {
        result[field] = raw;
      } else if (raw is String || raw is num) {
        final pattern = amounts.contains(field) ? number : code;
        if (field != 'success' && pattern.hasMatch(raw.toString())) {
          result[field] = raw;
        }
      }
    }
    return result;
  }

  return project(body, 0);
}
