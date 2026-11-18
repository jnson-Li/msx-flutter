/// 主账号和子账号共用的安全评分；设备不支持时通行密钥不加分。
int securityScore({
  required bool google,
  required bool email,
  required bool password,
  required bool verified,
  required bool passkeySupported,
  required bool passkeyBound,
}) =>
    [google, email, password, verified, passkeySupported && passkeyBound]
        .where((enabled) => enabled)
        .length;

enum MSXSecurityLevelGrade { low, middle, high }

MSXSecurityLevelGrade securityLevelGrade(int score) {
  if (score <= 2) return MSXSecurityLevelGrade.low;
  if (score < 5) return MSXSecurityLevelGrade.middle;
  return MSXSecurityLevelGrade.high;
}

double securityLevelProgress(int score) =>
    score <= 2 ? 2 / 5 : score.clamp(3, 5) / 5;
