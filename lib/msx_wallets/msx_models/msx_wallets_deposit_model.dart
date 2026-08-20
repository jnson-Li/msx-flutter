class MSXWalletsDepositConfig {
  String? transferToAccount;
  bool? depositSwitchLimit;
  bool? withdrawSwitchLimit;
  int? maxDepositAddrNum;

  MSXWalletsDepositConfig(
      {this.transferToAccount,
      this.depositSwitchLimit,
      this.withdrawSwitchLimit,
      this.maxDepositAddrNum});

  MSXWalletsDepositConfig.fromJson(Map<String, dynamic> json) {
    transferToAccount = json['transferToAccount'];
    depositSwitchLimit = json['depositSwitchLimit'];
    withdrawSwitchLimit = json['withdrawSwitchLimit'];
    maxDepositAddrNum = json['maxDepositAddrNum'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['transferToAccount'] = transferToAccount;
    data['depositSwitchLimit'] = depositSwitchLimit;
    data['withdrawSwitchLimit'] = withdrawSwitchLimit;
    data['maxDepositAddrNum'] = maxDepositAddrNum;
    return data;
  }
}

class MSXWalletsMoreAddressModel {
  String? id;
  num? userId;
  num? accountId;
  num? chainId;
  String? chain;
  String? address;
  String? memo;
  bool? isDefault;
  String? remark;
  num? createdTimes;

  MSXWalletsMoreAddressModel(
      {this.id,
      this.userId,
      this.accountId,
      this.chainId,
      this.chain,
      this.address,
      this.memo,
      this.isDefault,
      this.remark,
      this.createdTimes});

  MSXWalletsMoreAddressModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    userId = json['userId'];
    accountId = json['accountId'];
    chainId = json['chainId'];
    chain = json['chain'];
    address = json['address'];
    memo = json['memo'];
    isDefault = json['isDefault'];
    remark = json['remark'];
    createdTimes = json['createdTimes'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['userId'] = userId;
    data['accountId'] = accountId;
    data['chainId'] = chainId;
    data['chain'] = chain;
    data['address'] = address;
    data['memo'] = memo;
    data['isDefault'] = isDefault;
    data['remark'] = remark;
    data['createdTimes'] = createdTimes;
    return data;
  }
}
