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
