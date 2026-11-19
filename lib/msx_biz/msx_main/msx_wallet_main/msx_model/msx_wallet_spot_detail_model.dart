class MSXWalletsBillDetailModel {
  String? id;
  int? type;

  ///类型 0 区块 1内部转账
  String? currency;
  String? chain;
  String? address;
  String? blockLink;
  String? completeBlockLink;
  String? transactionId;
  String? tradeLink;
  String? completeTradeLink;
  String? memo;
  int? status;
  String? amount;
  int? confirmations;
  int? maxConfirmations;
  int? createdTimes;
  int? confirmTimes;
  int? updatedTimes;
  int? internalTransferType;

  /// 0区块链内部 1用户内部
  int? accountType;

  String? countryCode;

  /// 转出方地址（充值详情展示用；用户内部转账时为对方收款账号）
  String? fromAddr;

  /// 手续费
  double? fee;

  ///未解锁数量
  num? unLockConfirmations;

  ///最大解锁数量
  num? unLockMaxConfirmations;

  MSXWalletsBillDetailModel(
      {this.id,
      this.type,
      this.currency,
      this.chain,
      this.address,
      this.blockLink,
      this.completeBlockLink,
      this.transactionId,
      this.tradeLink,
      this.completeTradeLink,
      this.memo,
      this.status,
      this.amount,
      this.confirmations,
      this.maxConfirmations,
      this.createdTimes,
      this.confirmTimes,
      this.updatedTimes,
      this.internalTransferType,
      this.countryCode,
      this.accountType,
      this.fromAddr,
      this.fee,
      this.unLockConfirmations,
      this.unLockMaxConfirmations});

  /// 充值详情“转出地址 / 账号”行的展示值：优先取 fromAddr，为空时退回 address；
  /// 有国家码时补上 +国家码 前缀（用户内部转账的手机号账号）。
  String get depositFromDisplay {
    final from = (fromAddr ?? '').isNotEmpty ? fromAddr! : (address ?? '');
    final code = countryCode ?? '';
    return code.isEmpty ? from : '+$code $from';
  }

  MSXWalletsBillDetailModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    type = json['type'];
    currency = json['currency'];
    chain = json['chain'];
    address = json['address'];
    blockLink = json['blockLink'];
    completeBlockLink = json['completeBlockLink'];
    transactionId = json['transactionId'];
    tradeLink = json['tradeLink'];
    completeTradeLink = json['completeTradeLink'];
    memo = json['memo'];
    status = json['status'];
    amount = json['amount'];
    confirmations = json['confirmations'];
    maxConfirmations = json['maxConfirmations'];
    createdTimes = json['createdTimes'];
    confirmTimes = json['confirmTimes'];
    updatedTimes = json['updatedTimes'];
    internalTransferType = json['internalTransferType'];
    countryCode = json['countryCode'];
    accountType = json['accountType'];
    fromAddr = json['fromAddr'];
    fee = json['fee'];
    unLockConfirmations = json['unLockConfirmations'];
    unLockMaxConfirmations = json['unLockMaxConfirmations'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['type'] = type;
    data['currency'] = currency;
    data['chain'] = chain;
    data['address'] = address;
    data['blockLink'] = blockLink;
    data['completeBlockLink'] = completeBlockLink;
    data['transactionId'] = transactionId;
    data['tradeLink'] = tradeLink;
    data['completeTradeLink'] = completeTradeLink;
    data['memo'] = memo;
    data['status'] = status;
    data['amount'] = amount;
    data['confirmations'] = confirmations;
    data['maxConfirmations'] = maxConfirmations;
    data['createdTimes'] = createdTimes;
    data['confirmTimes'] = confirmTimes;
    data['updatedTimes'] = updatedTimes;
    data['internalTransferType'] = internalTransferType;
    data['countryCode'] = countryCode;
    data['accountType'] = accountType;
    data['fromAddr'] = fromAddr;
    data['fee'] = fee;
    data['unLockConfirmations'] = unLockConfirmations;
    data['unLockMaxConfirmations'] = unLockMaxConfirmations;
    return data;
  }
}

class MSXCustomWalletsBillDetailItemMode {
  final String title;
  final String value;
  final bool showCopy;
  final bool showUnderLine;

  MSXCustomWalletsBillDetailItemMode(
      this.title, this.value, this.showCopy, this.showUnderLine);
}

class MSXWalletsBillWithdrawDetailModel {
  String? id;
  int? type;
  String? currency;
  String? chain;
  String? memo;
  int? status;
  String? amount;
  String? realAmount;
  String? fee;
  String? feeCurrency;
  num? confirmations;
  num? maxConfirmations;
  String? address;
  String? blockLink;
  String? completeBlockLink;
  String? transactionId;
  String? tradeLink;
  String? completeTradeLink;
  int? createdTimes;
  int? auditTimes;
  int? updatedTimes;
  int? toUserId;
  int? internalTransferType;
  String? countryCode;
  int? accountType;
  int? currencyId;
  int? chainId;
  int? isAllowUrge;
  int? isUrge;
  int? isAuditAgain;
  num? isNeedMemo;
  String? failReason;
  int? isEscort;

  MSXWalletsBillWithdrawDetailModel(
      {this.id,
      this.type,
      this.currency,
      this.chain,
      this.memo,
      this.status,
      this.amount,
      this.realAmount,
      this.fee,
      this.feeCurrency,
      this.confirmations,
      this.maxConfirmations,
      this.address,
      this.blockLink,
      this.completeBlockLink,
      this.transactionId,
      this.tradeLink,
      this.completeTradeLink,
      this.createdTimes,
      this.auditTimes,
      this.updatedTimes,
      this.toUserId,
      this.internalTransferType,
      this.countryCode,
      this.accountType,
      this.currencyId,
      this.chainId,
      this.isAllowUrge,
      this.isUrge,
      this.isAuditAgain,
      this.isNeedMemo,
      this.failReason,
      this.isEscort});

  String getWithdrawAmount() {
    if (feeCurrency == currency) {
      return realAmount ?? '0';
    } else {
      return amount ?? '0';
    }
  }

  MSXWalletsBillWithdrawDetailModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    type = json['type'];
    currency = json['currency'];
    chain = json['chain'];
    memo = json['memo'];
    status = json['status'];
    amount = json['amount'];
    realAmount = json['realAmount'];
    fee = json['fee'];
    feeCurrency = json['feeCurrency'];
    confirmations = json['confirmations'];
    maxConfirmations = json['maxConfirmations'];
    address = json['address'];
    blockLink = json['blockLink'];
    completeBlockLink = json['completeBlockLink'];
    transactionId = json['transactionId'];
    tradeLink = json['tradeLink'];
    completeTradeLink = json['completeTradeLink'];
    createdTimes = json['createdTimes'];
    auditTimes = json['auditTimes'];
    updatedTimes = json['updatedTimes'];
    toUserId = json['toUserId'];
    internalTransferType = json['internalTransferType'];
    countryCode = json['countryCode'];
    accountType = json['accountType'];
    currencyId = json['currencyId'];
    chainId = json['chainId'];
    isAllowUrge = json['isAllowUrge'];
    isUrge = json['isUrge'];
    isAuditAgain = json['isAuditAgain'];
    isNeedMemo = json['isNeedMemo'];
    failReason = json['failReason'];
    isEscort = json['isEscort'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['type'] = type;
    data['currency'] = currency;
    data['chain'] = chain;
    data['memo'] = memo;
    data['status'] = status;
    data['amount'] = amount;
    data['realAmount'] = realAmount;
    data['fee'] = fee;
    data['confirmations'] = confirmations;
    data['maxConfirmations'] = maxConfirmations;
    data['address'] = address;
    data['blockLink'] = blockLink;
    data['completeBlockLink'] = completeBlockLink;
    data['transactionId'] = transactionId;
    data['tradeLink'] = tradeLink;
    data['completeTradeLink'] = completeTradeLink;
    data['createdTimes'] = createdTimes;
    data['auditTimes'] = auditTimes;
    data['updatedTimes'] = updatedTimes;
    data['toUserId'] = toUserId;
    data['internalTransferType'] = internalTransferType;
    data['countryCode'] = countryCode;
    data['accountType'] = accountType;
    data['currencyId'] = currencyId;
    data['chainId'] = chainId;
    data['isAllowUrge'] = isAllowUrge;
    data['isUrge'] = isUrge;
    data['isAuditAgain'] = isAuditAgain;
    data['isNeedMemo'] = isNeedMemo;
    data['failReason'] = failReason;
    data['isEscort'] = isEscort;
    return data;
  }
}
