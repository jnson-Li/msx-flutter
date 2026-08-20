class MSXFuturesPowerInfoModel {
  /// 总补偿算力
  String? totalSendPower;

  /// 总净盈亏
  String? lossAmount;

  /// 坐总盈亏点位
  int? lossAmountPoint;

  /// 坐标轴最大点位
  int? maxPoint;

  /// 当前净盈亏
  String? todayLossAmount;

  /// 是否是特邀用户
  bool? status;

  MSXFuturesPowerInfoModel(
      {this.totalSendPower,
      this.lossAmount,
      this.lossAmountPoint,
      this.maxPoint,
      this.todayLossAmount,
      this.status});

  MSXFuturesPowerInfoModel.fromJson(Map<String, dynamic> json) {
    totalSendPower = json['totalSendPower'];
    lossAmount = json['lossAmount'];
    lossAmountPoint = json['lossAmountPoint'];
    maxPoint = json['maxPoint'];
    todayLossAmount = json['todayLossAmount'];
    status = json['status'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['totalSendPower'] = this.totalSendPower;
    data['lossAmount'] = this.lossAmount;
    data['lossAmountPoint'] = this.lossAmountPoint;
    data['maxPoint'] = this.maxPoint;
    data['todayLossAmount'] = this.todayLossAmount;
    data['status'] = this.status;
    return data;
  }
}
