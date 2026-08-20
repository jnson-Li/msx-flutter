class MSXWalletFrozenSummary {
  String? currency;
  num? frozenAmount;
  num? type;//1：手续费 2：时间周期
  String? feeType;//手续费类型 现货：SPOT 合约：FUTURES 现货/合约：SPOT,FUTURES
  num? timeCycle;//时间周期 -- 时间周期天数
  num? timeCycleUnlockAmount;//时间周期 -- 周期解锁数量
  num? feeDiscountRate;
  num? createdTime;
  num? expirationTime;//手续费 -- 手续费抵扣比例

  MSXWalletFrozenSummary(
      {this.currency,
      this.frozenAmount,
      this.type,
      this.feeType,
      this.timeCycle,
      this.timeCycleUnlockAmount,
      this.feeDiscountRate,
      this.createdTime,
      this.expirationTime});

  MSXWalletFrozenSummary.fromJson(Map<String, dynamic> json) {
    currency = json['currency'];
    frozenAmount = json['frozenAmount'];
    type = json['type'];
    feeType = json['feeType'];
    timeCycle = json['timeCycle'];
    timeCycleUnlockAmount = json['timeCycleUnlockAmount'];
    feeDiscountRate = json['feeDiscountRate'];
    createdTime = json['createdTime'];
    expirationTime = json['expirationTime'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['currency'] = currency;
    data['frozenAmount'] = frozenAmount;
    data['type'] = type;
    data['feeType'] = feeType;
    data['timeCycle'] = timeCycle;
    data['timeCycleUnlockAmount'] = timeCycleUnlockAmount;
    data['feeDiscountRate'] = feeDiscountRate;
    data['createdTime'] = createdTime;
    data['expirationTime'] = expirationTime;
    return data;
  }
}

class MSXWalletUnlockRecords {
  num? createdTime;
  num? amount;

  MSXWalletUnlockRecords({this.createdTime, this.amount});

  MSXWalletUnlockRecords.fromJson(Map<String, dynamic> json) {
    createdTime = json['createdTime'];
    amount = json['amount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['createdTime'] = createdTime;
    data['amount'] = amount;
    return data;
  }
}
