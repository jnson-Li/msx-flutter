class MSXWalletsChainInfoModel {
  num? id;
  num? currencyId;
  num? chainId;
  String? currency;
  String? chain;
  String? protocol;
  num? weight;
  num? isNeedMemo;
  num? confirmations;
  String? depositMinAmount;
  String? withdrawMinAmount;
  num? withdrawPrecision;
  num? depositStatus;
  num? withdrawStatus;
  num? relationDepositStatus;
  num? relationWithdrawStatus;
  String? contract;
  bool canMatch = true;
  num? supportDepositSpeed;
  String? tradeLink;
  String? blockLink;
  num? unlockConfirmations;
  num? expectCostTime;
  String? withdrawCloseReason;

  /// 提现通用地址需求接口字段
  bool? match;
  bool? needMemo;
  num? relationId;

  MSXWalletsChainInfoModel(
      {this.id,
      this.currencyId,
      this.chainId,
      this.currency,
      this.chain,
      this.protocol,
      this.weight,
      this.isNeedMemo,
      this.confirmations,
      this.depositMinAmount,
      this.withdrawMinAmount,
      this.withdrawPrecision,
      this.depositStatus,
      this.withdrawStatus,
      this.relationDepositStatus,
      this.relationWithdrawStatus,
      this.contract,
      this.supportDepositSpeed,
      this.tradeLink,
      this.blockLink,
      this.unlockConfirmations,
      this.expectCostTime,
      this.withdrawCloseReason,
      this.match,
      this.needMemo,
      this.relationId});

  MSXWalletsChainInfoModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    currencyId = json['currencyId'];
    chainId = json['chainId'];
    currency = json['currency'];
    chain = json['chain'];
    protocol = json['protocol'];
    weight = json['weight'];
    isNeedMemo = json['isNeedMemo'];
    confirmations = json['confirmations'];
    depositMinAmount = json['depositMinAmount'];
    withdrawMinAmount = json['withdrawMinAmount'];
    withdrawPrecision = json['withdrawPrecision'];
    depositStatus = json['depositStatus'];
    withdrawStatus = json['withdrawStatus'];
    relationDepositStatus = json['relationDepositStatus'];
    relationWithdrawStatus = json['relationWithdrawStatus'];
    contract = json['contract'];
    supportDepositSpeed = json['supportDepositSpeed'];
    tradeLink = json['tradeLink'];
    blockLink = json['blockLink'];
    unlockConfirmations = json['unlockConfirmations'];
    expectCostTime = json['expectCostTime'];
    withdrawCloseReason = json['withdrawCloseReason'];
    match = json['match'];
    needMemo = json['needMemo'];
    relationId = json['relationId'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['currencyId'] = currencyId;
    data['chainId'] = chainId;
    data['currency'] = currency;
    data['chain'] = chain;
    data['protocol'] = protocol;
    data['weight'] = weight;
    data['isNeedMemo'] = isNeedMemo;
    data['confirmations'] = confirmations;
    data['depositMinAmount'] = depositMinAmount;
    data['withdrawMinAmount'] = withdrawMinAmount;
    data['withdrawPrecision'] = withdrawPrecision;
    data['depositStatus'] = depositStatus;
    data['withdrawStatus'] = withdrawStatus;
    data['relationDepositStatus'] = relationDepositStatus;
    data['relationWithdrawStatus'] = relationWithdrawStatus;
    data['contract'] = contract;
    data['supportDepositSpeed'] = supportDepositSpeed;
    data['tradeLink'] = tradeLink;
    data['blockLink'] = blockLink;
    data['unlockConfirmations'] = unlockConfirmations;
    data['expectCostTime'] = expectCostTime;
    data['withdrawCloseReason'] = withdrawCloseReason;
    data['match'] = match;
    data['needMemo'] = needMemo;
    data['relationId'] = relationId;
    return data;
  }
}

extension MSXWalletsChainInfoProperty on MSXWalletsChainInfoModel {
  canDeposit() {
    if (depositStatus == null || relationDepositStatus == null) {
      return false;
    }
    if (depositStatus!.toInt() == 0 || relationDepositStatus!.toInt() == 0) {
      return false;
    }
    return true;
  }

  canWithdraw() {
    if (withdrawStatus == null || relationWithdrawStatus == null) {
      return false;
    }
    if (withdrawStatus!.toInt() == 0 || relationWithdrawStatus!.toInt() == 0) {
      return false;
    }
    return true;
  }
}

class MSXWalletsCoinTipsModel {
  //

  num? id;
  String? content;
  bool? enableNoTipsOption;
  String? title;

  MSXWalletsCoinTipsModel({
    this.id,
    this.content,
    this.enableNoTipsOption,
    this.title,
  });

  MSXWalletsCoinTipsModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    content = json['content'];
    enableNoTipsOption = json['enableNoTipsOption'];
    title = json['title'];
  }
}

class MSXWalletsCoinAddressModel {
  String? address;
  String? memo;
  String? domainAddress; // 域名地址

  MSXWalletsCoinAddressModel({
    this.address,
    this.memo,
    this.domainAddress,
  });

  MSXWalletsCoinAddressModel.fromJson(Map<String, dynamic> json) {
    address = json['address'];
    memo = json['memo'];
    domainAddress = json['domainAddress'];
  }
}

class MSXWalletsFuturesAccountModel {
  num? accountId;
  num? userId;
  bool? allowTransfer;
  bool? allowTrade;
  bool? allowOpenPosition;
  String? openTime;
  num? status;
  bool? open;
  MSXWalletsFuturesAccountModel(
      {this.accountId,
      this.userId,
      this.allowTransfer,
      this.allowTrade,
      this.allowOpenPosition,
      this.openTime,
      this.status,
      this.open});

  MSXWalletsFuturesAccountModel.fromJson(Map<String, dynamic>? json) {
    accountId = json?['accountId'];
    userId = json?['userId'];
    allowTransfer = json?['allowTransfer'];
    allowTrade = json?['allowTrade'];
    allowOpenPosition = json?['allowOpenPosition'];
    openTime = json?['openTime'];
    status = json?['status'];
    open = json?['open'];
  }
}
