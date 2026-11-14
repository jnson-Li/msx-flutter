String _normalizeVersionName(String versionName) =>
    versionName.trim().replaceFirst(RegExp(r'^[Vv]'), '');

/// Formats the logo-area label with the local sequence and native build number.
String formatAboutLogoVersion(
  String versionName,
  String displayBuildSequence,
  String nativeBuildNumber,
) {
  final normalizedVersion = _normalizeVersionName(versionName);
  final normalizedSequence = displayBuildSequence.trim();
  final normalizedNativeBuild = nativeBuildNumber.trim();
  if (normalizedVersion.isEmpty) return '';

  final versionWithSequence = normalizedSequence.isEmpty
      ? normalizedVersion
      : '$normalizedVersion.$normalizedSequence';
  return normalizedNativeBuild.isEmpty
      ? versionWithSequence
      : '$versionWithSequence($normalizedNativeBuild)';
}

/// Formats the check-update row with only the three-part marketing version.
String formatMarketingVersion(String versionName) {
  final normalizedVersion = _normalizeVersionName(versionName);
  return normalizedVersion.isEmpty ? '' : 'V$normalizedVersion';
}
