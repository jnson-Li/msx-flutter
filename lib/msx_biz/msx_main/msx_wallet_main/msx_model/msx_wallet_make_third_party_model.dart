class MSXWalletMakeThirdPartyModel {
  bool limit = false;

  MSXWalletMakeThirdPartyModel({
    required this.limit,
  });

  factory MSXWalletMakeThirdPartyModel.fromJson(Map<String, dynamic> json) {
    return MSXWalletMakeThirdPartyModel(
      limit: json['limit'],
    );
  }
}