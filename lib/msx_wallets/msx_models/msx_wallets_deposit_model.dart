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

  Map<String, dynamic> toJson() => {
        'transferToAccount': transferToAccount,
        'depositSwitchLimit': depositSwitchLimit,
        'withdrawSwitchLimit': withdrawSwitchLimit,
        'maxDepositAddrNum': maxDepositAddrNum,
      };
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'accountId': accountId,
        'chainId': chainId,
        'chain': chain,
        'address': address,
        'memo': memo,
        'isDefault': isDefault,
        'remark': remark,
        'createdTimes': createdTimes,
      };
}
