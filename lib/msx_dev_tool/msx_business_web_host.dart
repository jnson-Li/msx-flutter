const _businessWebHosts = {'msx.tech', 'msxzcun.click'};

/// Identifies business WebView origins whose storage is removed on account cleanup.
bool isBusinessWebStorageHost(String host) {
  final normalizedHost = host.toLowerCase();
  return _businessWebHosts.any(
    (domain) => normalizedHost == domain || normalizedHost.endsWith('.$domain'),
  );
}
