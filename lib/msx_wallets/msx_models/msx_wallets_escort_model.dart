class XCMCexWalletsEscortModel {
  bool? enable;
  int? days;
  double? fee;
  bool? whiteEnable;
  bool? white;

  XCMCexWalletsEscortModel({
    this.enable,
    this.days,
    this.fee,
    this.whiteEnable,
    this.white,
  });

  XCMCexWalletsEscortModel.fromJson(Map<String, dynamic> json) {
    enable = json['enable'];
    days = json['days'];
    fee = double.tryParse(json['fee'] ?? "0");
    whiteEnable = json['whiteEnable'];
    white = json['white'];
  }
}
