String _normalizeVersionName(String versionName) =>
    versionName.trim().replaceFirst(RegExp(r'^[Vv]'), '');

/// Formats the marketing version shared by the logo and check-update row.
String formatMarketingVersion(String versionName) {
  final normalizedVersion = _normalizeVersionName(versionName);
  return normalizedVersion.isEmpty ? '' : 'V$normalizedVersion';
}
