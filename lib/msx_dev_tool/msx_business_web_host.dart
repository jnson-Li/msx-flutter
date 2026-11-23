const businessWebStorageDomains = {'msx.tech', 'msxzcun.click'};
const devToolWebSessionHosts = {'localhost', '127.0.0.1'};

/// 调试会话只识别明确的本机地址，支持不同开发服务端口。
bool isDevToolWebSessionUri(Uri uri) =>
    (uri.scheme == 'http' || uri.scheme == 'https') &&
    !uri.authority.contains('@') &&
    devToolWebSessionHosts.contains(uri.host);

/// Identifies business WebView origins whose storage is removed on account cleanup.
bool isBusinessWebStorageHost(String host) {
  final normalizedHost = host.toLowerCase();
  return businessWebStorageDomains.any(
    (domain) => normalizedHost == domain || normalizedHost.endsWith('.$domain'),
  );
}
