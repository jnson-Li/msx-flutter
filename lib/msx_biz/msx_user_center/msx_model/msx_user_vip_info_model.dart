


class MSXUserVipInfoModel {
  final num vipMakerFeeRate;
  final num vipTakerFeeRate;
  final bool isAgent;

  MSXUserVipInfoModel(this.vipMakerFeeRate, this.vipTakerFeeRate, this.isAgent);

  factory MSXUserVipInfoModel.fromJson(Map<String, dynamic> json) {
    return MSXUserVipInfoModel(
      json['vipMakerFeeRate'] ?? 0.0,
      json['vipTakerFeeRate'] ?? 0.0,
      json['isAgent'] ?? false,
    );
  }
}