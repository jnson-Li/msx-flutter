/// 极验配置诊断只保留 enabled 原值；其余字段只记录类型和长度，避免泄露新增敏感字段。
Map<String, Object?> msxCaptchaResponseForLog(Object? response) {
  if (response is! Map) {
    return {
      'responsePresent': response != null,
      'responseType': response.runtimeType.toString()
    };
  }
  return {
    'responsePresent': true,
    'response': response.map((key, value) => MapEntry(
        key.toString(),
        key == 'enabled' && value is bool
            ? value
            : {
                'present': value != null,
                'type': value.runtimeType.toString(),
                if (value is String) 'length': value.length,
                if (value is Map || value is List) 'redacted': true,
              })),
  };
}
