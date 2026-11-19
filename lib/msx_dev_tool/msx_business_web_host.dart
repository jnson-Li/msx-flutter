const businessWebStorageDomains = {'msx.tech', 'msxzcun.click'};

/// Identifies business WebView origins whose storage is removed on account cleanup.
bool isBusinessWebStorageHost(String host) {
  final normalizedHost = host.toLowerCase();
  return businessWebStorageDomains.any(
    (domain) => normalizedHost == domain || normalizedHost.endsWith('.$domain'),
  );
}
