class MSXSecurityAuthenticationResult {
  String twoFABizID;
  String faResultId;
  String? hostUUID;

  MSXSecurityAuthenticationResult({
    required this.twoFABizID,
    required this.faResultId,
    this.hostUUID
  });
}
