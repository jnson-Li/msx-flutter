/// 当前平台租户由后端确认是 1。保留显式租户值，并在 AppInfo 未就绪时仍发送正确端类型。
void msxApplyPlatformHeaders(Map<String, dynamic> headers,
    {required bool isIOS, required bool isAndroid}) {
  headers.putIfAbsent('tenant-id', () => '1');
  headers['app-os'] = isIOS
      ? 'ios'
      : isAndroid
          ? 'android'
          : 'web';
}

/// 默认请求 JSON；调用方已显式指定 `Accept`（不区分大小写）时保持不变。
///
/// 服务端会按 `Accept` 选择响应转换器，文件下载若被强制成 `application/json`，
/// 二进制内容会被当作文本序列化而损坏。
void msxApplyDefaultAcceptHeader(Map<String, dynamic> headers) {
  final hasAccept = headers.keys.any((key) => key.toLowerCase() == 'accept');
  if (!hasAccept) {
    headers['Accept'] = 'application/json';
  }
}
