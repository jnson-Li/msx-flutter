// 仅处理 RWA 止盈止损列表，按字段白名单投影响应，不保存完整正文。
// 数值保留原始精度，不作计算；代码字段仅做格式校验，不代表身份验证或内容脱敏。
// 深度、节点及条数预算限制诊断事件大小，其他接口一律不采集响应字段。
Object? msxRwaProfitListDiagnosticResponse(String url, Object? body) {
  if (Uri.tryParse(url)?.path != '/ex/future-u/trade/rwa/entrust/profit-list' ||
      body == null) {
    return null;
  }

  const containers = {'data', 'result', 'msgInfo', 'items'};
  const numericFields = {
    'total',
    'size',
    'page',
    'pageNum',
    'pageSize',
    'totalPages',
    'price',
    'stopPrice',
    'origQty',
    'executedQty',
    'avgPrice',
    'createdTime',
    'updatedTime',
    'leverage',
  };
  const codes = {
    'code',
    'returnCode',
    'rc',
    'mc',
    'symbol',
    'state',
    'orderSide',
    'positionSide',
    'orderType',
    'entrustType',
    'triggerType',
  };
  final number = RegExp(r'^-?[0-9]{1,24}(\.[0-9]{1,18})?$');
  final code = RegExp(r'^(?:-?[0-9]{1,8}|[A-Za-z][A-Za-z0-9_.-]{0,47})$');

  var remainingNodes = 100;
  Object? project(Object? value, int depth) {
    if (depth > 5 || remainingNodes-- <= 0) return {'truncated': true};
    if (value is List) {
      return {
        'count': value.length,
        'rows': [for (final item in value.take(20)) project(item, depth + 1)],
        if (value.length > 20) 'truncated': true,
      };
    }
    if (value is! Map) return {'bodyType': value.runtimeType.toString()};
    final result = <String, Object?>{};
    for (final field in containers) {
      if (value.containsKey(field)) {
        result[field] = project(value[field], depth + 1);
      }
    }
    for (final field in {
      ...numericFields,
      ...codes,
      'success',
      'closePosition'
    }) {
      final raw = value[field];
      if (raw is bool && (field == 'success' || field == 'closePosition')) {
        result[field] = raw;
      } else if (raw is String || raw is num) {
        final text = raw.toString();
        final isAllowed = numericFields.contains(field)
            ? number.hasMatch(text)
            : codes.contains(field) && code.hasMatch(text);
        if (isAllowed) {
          result[field] = raw;
        }
      }
    }
    return result;
  }

  return project(body, 0);
}
