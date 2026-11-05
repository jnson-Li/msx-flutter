/// applicationId : 123456
/// status : "pending"
/// createdAt : "2023-08-01T10:00:00Z"

class MSXApplyCardStateModel {
  MSXApplyCardStateModel({
      this.applicationId, 
      this.status, 
      this.createdAt,});

  MSXApplyCardStateModel.fromJson(dynamic json) {
    applicationId = json['applicationId'];
    status = json['status'];
    createdAt = json['createdAt'];
  }
  String? applicationId;
  String? status;
  String? createdAt;
MSXApplyCardStateModel copyWith({  String? applicationId,
  String? status,
  String? createdAt,
}) => MSXApplyCardStateModel(  applicationId: applicationId ?? this.applicationId,
  status: status ?? this.status,
  createdAt: createdAt ?? this.createdAt,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['applicationId'] = applicationId;
    map['status'] = status;
    map['createdAt'] = createdAt;
    return map;
  }

}


class MSXCardState {
  MSXCardState({
    this.applicationId,
    this.cardType,
    this.status,
    this.rejectReason,
    this.createdAt,
    this.updatedAt,});

  MSXCardState.fromJson(dynamic json) {
    applicationId = json['applicationId'];
    cardType = json['cardType'];
    status = json['status'];
    rejectReason = json['rejectReason'];
    createdAt = json['createdAt'];
    updatedAt = json['updatedAt'];
  }

  String? applicationId;
  String? cardType;
  String? status;
  String? rejectReason;
  String? createdAt;
  String? updatedAt;

  MSXCardState copyWith({ String? applicationId,
    String? cardType,
    String? status,
    String? rejectReason,
    String? createdAt,
    String? updatedAt,
  }) =>
      MSXCardState(
        applicationId: applicationId ?? this.applicationId,
        cardType: cardType ?? this.cardType,
        status: status ?? this.status,
        rejectReason: rejectReason ?? this.rejectReason,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['applicationId'] = applicationId;
    map['cardType'] = cardType;
    map['status'] = status;
    map['rejectReason'] = rejectReason;
    map['createdAt'] = createdAt;
    map['updatedAt'] = updatedAt;
    return map;
  }
}

class MSXCardDetail {
  MSXCardDetail({
    this.cardId,
    this.lastLour,
    this.expiryDate,
    this.balance,
    this.status,
    this.phone,
    this.createdAt,
  this.areaCode,
  this.enable3ds,
  });

  MSXCardDetail.fromJson(dynamic json) {
    cardId = json['cardId'];
    lastLour = json['lastLour'];
    expiryDate = json['expiryDate'];
    balance = json['balance'];
    status = json['status'];
    phone = json['phone'];
    createdAt = json['created_at'];
    areaCode=json['areaCode'];
    enable3ds=json['enable3ds'];
  }
  String? cardId;
  String? lastLour;
  String? expiryDate;
  double? balance;
  String? status;
  String? phone;
  String? createdAt;
  String? areaCode;
  bool? enable3ds;
  MSXCardDetail copyWith({  String? cardId,
    String? lastLour,
    String? expiryDate,
    double? balance,
    String? status,
    String? phone,
    String? createdAt,
    String? areaCode,
    bool? enable3ds,
  }) => MSXCardDetail(  cardId: cardId ?? this.cardId,
    lastLour: lastLour ?? this.lastLour,
    expiryDate: expiryDate ?? this.expiryDate,
    balance: balance ?? this.balance,
    status: status ?? this.status,
    phone: phone ?? this.phone,
    createdAt: createdAt ?? this.createdAt,
    areaCode:areaCode??this.areaCode,
    enable3ds:enable3ds??this.enable3ds,

  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['cardId'] = cardId;
    map['lastLour'] = lastLour;
    map['expiryDate'] = expiryDate;
    map['balance'] = balance;
    map['status'] = status;
    map['phone'] = phone;
    map['created_at'] = createdAt;
    map['areaCode']=areaCode;
    map['enable3ds']=enable3ds;
    return map;
  }

}



class MSXCardBalance {
  MSXCardBalance({
    this.cardId,
    this.balance,
    this.currency,
    this.updatedAt,});

  MSXCardBalance.fromJson(dynamic json) {
    cardId = json['cardId'];
    balance = json['balance'];
    currency = json['currency'];
    updatedAt = json['updatedAt'];
  }
  String? cardId;
  double? balance;
  String? currency;
  String? updatedAt;
  MSXCardBalance copyWith({  String? cardId,
    double? balance,
    String? currency,
    String? updatedAt,
  }) => MSXCardBalance(  cardId: cardId ?? this.cardId,
    balance: balance ?? this.balance,
    currency: currency ?? this.currency,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['cardId'] = cardId;
    map['balance'] = balance;
    map['currency'] = currency;
    map['updatedAt'] = updatedAt;
    return map;
  }

}

class MSXUpdatePhone {
  MSXUpdatePhone({
    this.cardId,
    this.oldPhone,
    this.newPhone,
    this.updatedAt,});

  MSXUpdatePhone.fromJson(dynamic json) {
    cardId = json['cardId'];
    oldPhone = json['oldPhone'];
    newPhone = json['newPhone'];
    updatedAt = json['updatedAt'];
  }
  String? cardId;
  String? oldPhone;
  String? newPhone;
  String? updatedAt;
  MSXUpdatePhone copyWith({  String? cardId,
    String? oldPhone,
    String? newPhone,
    String? updatedAt,
  }) => MSXUpdatePhone(  cardId: cardId ?? this.cardId,
    oldPhone: oldPhone ?? this.oldPhone,
    newPhone: newPhone ?? this.newPhone,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['cardId'] = cardId;
    map['oldPhone'] = oldPhone;
    map['newPhone'] = newPhone;
    map['updatedAt'] = updatedAt;
    return map;
  }

}



class MSXCardCancellationModel {
  MSXCardCancellationModel({
    this.cardId,
    this.status,
    this.closedAt,
    this.remainingBalance,
    this.refundAccount,});

  MSXCardCancellationModel.fromJson(dynamic json) {
    cardId = json['cardId'];
    status = json['status'];
    closedAt = json['closedAt'];
    remainingBalance = json['remainingBalance'];
    refundAccount = json['refundAccount'];
  }
  String? cardId;
  String? status;
  String? closedAt;
  int? remainingBalance;
  String? refundAccount;
  MSXCardCancellationModel copyWith({  String? cardId,
    String? status,
    String? closedAt,
    int? remainingBalance,
    String? refundAccount,
  }) => MSXCardCancellationModel(  cardId: cardId ?? this.cardId,
    status: status ?? this.status,
    closedAt: closedAt ?? this.closedAt,
    remainingBalance: remainingBalance ?? this.remainingBalance,
    refundAccount: refundAccount ?? this.refundAccount,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['cardId'] = cardId;
    map['status'] = status;
    map['closedAt'] = closedAt;
    map['remainingBalance'] = remainingBalance;
    map['refundAccount'] = refundAccount;
    return map;
  }

}

class MSXCardRecrods {
  MSXCardRecrods({
    this.items,
    this.totalCount,
    this.pageCount,});

  MSXCardRecrods.fromJson(dynamic json) {
    if (json['items'] != null) {
      items = [];
      json['items'].forEach((v) {
        items?.add(MSXTransactionRecord.fromJson(v));
      });
    }
    totalCount = json['totalCount'];
    pageCount = json['pageCount'];
  }
  List<MSXTransactionRecord>? items;
  int? totalCount;
  int? pageCount;
  MSXCardRecrods copyWith({  List<MSXTransactionRecord>? items,
    int? totalCount,
    int? pageCount,
  }) => MSXCardRecrods(  items: items ?? this.items,
    totalCount: totalCount ?? this.totalCount,
    pageCount: pageCount ?? this.pageCount,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (items != null) {
      map['items'] = items?.map((v) => v.toJson()).toList();
    }
    map['totalCount'] = totalCount;
    map['pageCount'] = pageCount;
    return map;
  }

}

/// transactionId : 90
/// type : "topup"
/// amount : 20.00000000
/// fee : 0E-8
/// currency : "usdt"
/// status : "success"
/// referenceId : "511638192027546560"
/// transactionTime : "2025-07-05T03:27:31.000+00:00"
/// completedTime : "2025-07-05T03:27:31.000+00:00"

class MSXTransactionRecord {
  MSXTransactionRecord({
    this.transactionId,
    this.type,
    this.amount,
    this.fee,
    this.currency,
    this.status,
    this.referenceId,
    this.transactionTime,
    this.completedTime,});

  MSXTransactionRecord.fromJson(dynamic json) {
    transactionId = json['transactionId'];
    type = json['type'];
    amount = json['amount'];
    fee = json['fee'];
    currency = json['currency'];
    status = json['status'];
    referenceId = json['referenceId'];
    transactionTime = json['transactionTime'];
    completedTime = json['completedTime'];
  }
  String? transactionId;
  String? type;
  double? amount;
  double? fee;
  String? currency;
  String? status;
  String? referenceId;
  String? transactionTime;
  String? completedTime;
  MSXTransactionRecord copyWith({  String? transactionId,
    String? type,
    double? amount,
    double? fee,
    String? currency,
    String? status,
    String? referenceId,
    String? transactionTime,
    String? completedTime,
  }) => MSXTransactionRecord(  transactionId: transactionId ?? this.transactionId,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    fee: fee ?? this.fee,
    currency: currency ?? this.currency,
    status: status ?? this.status,
    referenceId: referenceId ?? this.referenceId,
    transactionTime: transactionTime ?? this.transactionTime,
    completedTime: completedTime ?? this.completedTime,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['transactionId'] = transactionId;
    map['type'] = type;
    map['amount'] = amount;
    map['fee'] = fee;
    map['currency'] = currency;
    map['status'] = status;
    map['referenceId'] = referenceId;
    map['transactionTime'] = transactionTime;
    map['completedTime'] = completedTime;
    return map;
  }

}



class MSXPhoneVerifyCode {
  MSXPhoneVerifyCode({
    this.userId,
    this.smsMsg,
    this.phone,});

  MSXPhoneVerifyCode.fromJson(dynamic json) {
    userId = json['userId'];
    smsMsg = json['smsMsg'];
    phone = json['phone'];
  }
  String? userId;
  String? smsMsg;
  String? phone;
  MSXPhoneVerifyCode copyWith({  String? userId,
    String? smsMsg,
    String? phone,
  }) => MSXPhoneVerifyCode(  userId: userId ?? this.userId,
    smsMsg: smsMsg ?? this.smsMsg,
    phone: phone ?? this.phone,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['userId'] = userId;
    map['smsMsg'] = smsMsg;
    map['phone'] = phone;
    return map;
  }

}

class MSXQuestionBean {
  String title; //标题
  String content; //内容

  MSXQuestionBean({required this.title, required this.content});
}




class MSXCardDes {
  MSXCardDes({
    this.cardNumber,
    this.cvv,
    this.expiryDate,
    this.cardId,});

  MSXCardDes.fromJson(dynamic json) {
    cardNumber = json['cardNumber'];
    cvv = json['cvv'];
    expiryDate = json['expiryDate'];
    cardId = json['cardId'];
  }
  String? cardNumber;
  String? cvv;
  String? expiryDate;
  String? cardId;
  MSXCardDes copyWith({  String? cardNumber,
    String? cvv,
    String? expiryDate,
    String? cardId,
  }) => MSXCardDes(  cardNumber: cardNumber ?? this.cardNumber,
    cvv: cvv ?? this.cvv,
    expiryDate: expiryDate ?? this.expiryDate,
    cardId: cardId ?? this.cardId,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['cardNumber'] = cardNumber;
    map['cvv'] = cvv;
    map['expiryDate'] = expiryDate;
    map['cardId'] = cardId;
    return map;
  }

}


class MSXSavoExchangeRate {
  MSXSavoExchangeRate({
    this.fromCurrency,
    this.fromToRate,
    this.toCurrency,
    this.rechargeFee,
    this.toFromRate,});

  MSXSavoExchangeRate.fromJson(dynamic json) {
    fromCurrency = json['fromCurrency'];
    fromToRate = json['fromToRate'];
    toCurrency = json['toCurrency'];
    toFromRate = json['toFromRate'];
    rechargeFee=json['rechargeFee'];
  }
  String? fromCurrency;
  String? fromToRate;
  String? toCurrency;
  String? toFromRate;
  String? rechargeFee;
  MSXSavoExchangeRate copyWith({  String? fromCurrency,
    String? fromToRate,
    String? toCurrency,
    String? toFromRate,
    String? rechargeFee,
  }) => MSXSavoExchangeRate(  fromCurrency: fromCurrency ?? this.fromCurrency,
    fromToRate: fromToRate ?? this.fromToRate,
    toCurrency: toCurrency ?? this.toCurrency,
    toFromRate: toFromRate ?? this.toFromRate,
    rechargeFee:rechargeFee??this.rechargeFee,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['fromCurrency'] = fromCurrency;
    map['fromToRate'] = fromToRate;
    map['toCurrency'] = toCurrency;
    map['toFromRate'] = toFromRate;
    map['rechargeFee']=rechargeFee;
    return map;
  }

}


class MSXRechargeResult {
  MSXRechargeResult({
    this.transactionId,
    this.cardId,
    this.status,
    this.referenceId,});

  MSXRechargeResult.fromJson(dynamic json) {
    transactionId = json['transactionId'];
    cardId = json['cardId'];
    status = json['status'];
    referenceId = json['referenceId'];
  }
  String? transactionId;
  String? cardId;
  String? status;
  String? referenceId;
  MSXRechargeResult copyWith({  String? transactionId,
    String? cardId,
    String? status,
    String? referenceId,
  }) => MSXRechargeResult(  transactionId: transactionId ?? this.transactionId,
    cardId: cardId ?? this.cardId,
    status: status ?? this.status,
    referenceId: referenceId ?? this.referenceId,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['transactionId'] = transactionId;
    map['cardId'] = cardId;
    map['status'] = status;
    map['referenceId'] = referenceId;
    return map;
  }

}