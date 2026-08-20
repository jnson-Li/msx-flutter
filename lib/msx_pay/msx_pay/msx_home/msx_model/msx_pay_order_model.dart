import 'dart:math';

enum MSXPayOrderStatus {
  pending("PENDING"),
  review("REVIEW"),
  transfer("TRANSFER"),
  completed("COMPLETED"),
  canceled("CANCELED"),
  failed("FAILED"),
  expire("EXPIRE");

  final String value;

  const MSXPayOrderStatus(this.value);

  /// 字符串转换为枚举（忽略大小写），找不到返回 null
  static MSXPayOrderStatus? fromString(String? status) {
    if (status == null) return null;

    final normalized = status.trim().toUpperCase();

    for (final e in MSXPayOrderStatus.values) {
      if (e.value.toUpperCase() == normalized) {
        return e;
      }
    }
    return null;
  }
}

class MSXPayOrderModel {
  String? orderId;
  String? txId;
  String? bizId;
  String? status;
  String? crypto;
  String? cryptoAmount;
  String? fiat;
  String? fiatAmount;
  String? usdAmount;
  String? fee;
  int? createTime;
  int? completeTime;

  /// 未支付订单过期时间
  int? expireTime;
  int? systemTime;
  String? channel;

  /// 入金渠道
  String? channelCode;

  String? paymentMethod;
  String? fiatRate;
  String? cryptoRate;
  String? cryptoFiatRate;

  /// buy sell;
  String? tradeType;
  MSXPayMethod? payMethod;

  // 上传申述状态 1 代表已经上传
  int? receiptStatus;

  ///收款方式
  MSXPayMethod? receiptMethod;

  ///实付款金额
  String? realFiatAmount;

  int? txType;

  String? paymentUrl;
  MSXPayOrderModel({
    this.orderId,
    this.txId,
    this.bizId,
    this.status,
    this.crypto,
    this.cryptoAmount,
    this.fiat,
    this.fiatAmount,
    this.usdAmount,
    this.fee,
    this.createTime,
    this.completeTime,
    this.expireTime,
    this.systemTime,
    this.channel,
    this.channelCode,
    this.paymentMethod,
    this.fiatRate,
    this.cryptoRate,
    this.cryptoFiatRate,
    this.tradeType,
    this.payMethod,
    this.receiptStatus,
    this.receiptMethod,
    this.realFiatAmount,
    this.txType,
    this.paymentUrl,
  });

  factory MSXPayOrderModel.fromJson(Map<String, dynamic> json) {
    return MSXPayOrderModel(
      orderId: json['orderId'] as String?,
      txId: json['txId'] as String?,
      bizId: json['bizId'] as String?,
      status: json['status'] as String?,
      crypto: json['crypto'] as String?,
      cryptoAmount: json['cryptoAmount'] as String?,
      fiat: json['fiat'] as String?,
      fiatAmount: json['fiatAmount'] as String?,
      usdAmount: json['usdAmount'] as String?,
      fee: json['fee'] as String?,
      createTime: json['createTime'] as int?,
      completeTime: json['completeTime'] as int?,
      expireTime: json['expireTime'] as int?,
      systemTime: json['systemTime'] as int?,
      channel: json['channel'] as String?,
      channelCode: json['channelCode'] as String?,
      paymentMethod: json['paymentMethod'] as String?,
      fiatRate: json['fiatRate'] as String?,
      cryptoRate: json['cryptoRate'] as String?,
      cryptoFiatRate: json['cryptoFiatRate'] as String?,
      tradeType: json['tradeType'] as String?,
      payMethod: MSXPayMethod.fromJson(json['payMethod']),
      receiptStatus: json['receiptStatus'] as int?,
      realFiatAmount: json['realFiatAmount'] as String?,
      paymentUrl: json['paymentUrl'],
      receiptMethod: json['receiptMethod'] != null
          ? MSXPayMethod.fromJson((json['receiptMethod']))
          : null,
        txType: json['txType'] as int?);
  }

  int get countDown {
    return max(0, ((expireTime ?? 0) - (systemTime ?? 0)) ~/ 1000);
  }

  /// 更新当前对象的字段为 other 的值
  void updateFrom(MSXPayOrderModel other) {
    orderId = other.orderId;
    txId = other.txId;
    bizId = other.bizId;
    status = other.status;
    crypto = other.crypto;
    cryptoAmount = other.cryptoAmount;
    fiat = other.fiat;
    fiatAmount = other.fiatAmount;
    usdAmount = other.usdAmount;
    fee = other.fee;
    createTime = other.createTime;
    completeTime = other.completeTime;
    expireTime = other.expireTime;
    systemTime = other.systemTime;
    channel = other.channel;
    channelCode = other.channelCode;
    paymentMethod = other.paymentMethod;
    fiatRate = other.fiatRate;
    cryptoRate = other.cryptoRate;
    cryptoFiatRate = other.cryptoFiatRate;
    tradeType = other.tradeType;
    payMethod = other.payMethod;
    receiptStatus = other.receiptStatus;
    receiptMethod = other.receiptMethod;
    realFiatAmount=other.realFiatAmount;
    paymentUrl = other.paymentUrl;
    txType = other.txType;
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'txId': txId,
      'bizId': bizId,
      'status': status,
      'crypto': crypto,
      'cryptoAmount': cryptoAmount,
      'fiat': fiat,
      'fiatAmount': fiatAmount,
      'usdAmount': usdAmount,
      'fee': fee,
      'createTime': createTime,
      'completeTime': completeTime,
      'expireTime': expireTime,
      "systemTime": systemTime,
      'channel': channel,
      'channelCode': channelCode,
      'paymentMethod': paymentMethod,
      'fiatRate': fiatRate,
      'cryptoRate': cryptoRate,
      'cryptoFiatRate': cryptoFiatRate,
      'tradeType': tradeType,
      'payMethod': this.payMethod?.toJson(),
      'receiptStatus': receiptStatus,
      'receiptMethod': receiptMethod,
      "paymentUrl": paymentUrl,
      "txType": txType,
    };
  }
}

class MSXPayMethod {
  final String? type; // 支付类型，例如 "bank"
  final String? typeName; //支付类型 显示名称
  final String? account; // 账号，例如 邮箱、手机号、卡号
  final String? name; //银行名
  final String? bankAccount; //银行卡片全
  const MSXPayMethod({
    this.type,
    this.typeName,
    this.account,
    this.name,
    this.bankAccount,
  });

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'typeName': typeName,
      'account': account,
      'name': name,
      'bankAccount': bankAccount,
    };
  }

  factory MSXPayMethod.fromJson(Map<String, dynamic> json) {
    return MSXPayMethod(
      type: json['type'] as String?,
      typeName: json['typeName'] as String?,
      account: json['account'] as String?,
      name: json['name'],
      bankAccount:
          json['bankAccount'] != null ? json['bankAccount'] as String? : null,
    );
  }
}
