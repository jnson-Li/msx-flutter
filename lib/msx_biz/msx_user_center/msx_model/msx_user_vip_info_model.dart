


class MSXUserVipInfoModel {
  final num vipMakerFeeRate;
  final num vipTakerFeeRate;
  MSXUserVipInfoModel(this.vipMakerFeeRate, this.vipTakerFeeRate);

  factory MSXUserVipInfoModel.fromJson(Map<String, dynamic> json) {
    return MSXUserVipInfoModel(
      json['vipMakerFeeRate'] ?? 0.0,
      json['vipTakerFeeRate'] ?? 0.0,
    );
  }
}
