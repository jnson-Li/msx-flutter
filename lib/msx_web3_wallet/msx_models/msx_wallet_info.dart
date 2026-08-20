class MSXWalletInfo {
  final String address;
  final bool isCreated;
  final String? encryptedPrivateKey;

  MSXWalletInfo({
    required this.address,
    required this.isCreated,
    this.encryptedPrivateKey,
  });
}