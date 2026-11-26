const int kSecurityMaxScore = 6;

/// 主账号和子账号共用的安全评分；设备不支持时通行密钥不加分，防钓鱼码已设置加 1 分。
int securityScore({
  required bool google,
  required bool email,
  required bool password,
  required bool verified,
  required bool passkeySupported,
  required bool passkeyBound,
  bool antiPhishing = false,
}) =>
    [
      google,
      email,
      password,
      verified,
      passkeySupported && passkeyBound,
      antiPhishing,
    ].where((enabled) => enabled).length;

enum MSXSecurityLevelGrade { low, middle, high }

MSXSecurityLevelGrade securityLevelGrade(int score) {
  if (score <= 2) return MSXSecurityLevelGrade.low;
  if (score < kSecurityMaxScore) return MSXSecurityLevelGrade.middle;
  return MSXSecurityLevelGrade.high;
}

double securityLevelProgress(int score) =>
    score <= 2 ? 2 / kSecurityMaxScore : score.clamp(3, kSecurityMaxScore) / kSecurityMaxScore;
