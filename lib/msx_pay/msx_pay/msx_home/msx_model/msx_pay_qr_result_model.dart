/// 收款二维码模型
class MSXPayQrResultModel {
  final int? qrcodeType;
  final MSXPayUserInfoModel? userInfo;
  final double? amount;
  final String? amountStr;
  final bool? expired;
  final String? currency;
  final bool? used;
  final String? qrcodeId;

  MSXPayQrResultModel({
    this.qrcodeType,
    this.userInfo,
    this.amount,
    this.amountStr,
    this.expired,
    this.currency,
    this.used,
    this.qrcodeId,
  });

  factory MSXPayQrResultModel.fromJson(Map<String, dynamic> json) {
    return MSXPayQrResultModel(
      qrcodeType: json['qrcodeType'] as int?,
      userInfo: json['userInfo'] == null ? null : MSXPayUserInfoModel.fromJson(json['userInfo']),
      amount: (json['amount'] as num?)?.toDouble(),
      amountStr: json['amountStr'] as String?,
      expired: json['expired'] as bool?,
      currency: json['currency'] as String?,
      used: json['used'] as bool?,
      qrcodeId: json['qrcodeId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'qrcodeType': qrcodeType,
      'userInfo': userInfo?.toJson(),
      'amount': amount,
      'amountStr': amountStr,
      'expired': expired,
      'currency': currency,
      'used': used,
      'qrcodeId': qrcodeId,
    };
  }
}

/// 用户信息模型（新增 nickname）
class MSXPayUserInfoModel {
  final String? avatarUrl;
  final int? userId;
  final String? nickname; // 新增字段

  MSXPayUserInfoModel({
    this.avatarUrl,
    this.userId,
    this.nickname,
  });

  factory MSXPayUserInfoModel.fromJson(Map<String, dynamic> json) {
    return MSXPayUserInfoModel(
      avatarUrl: json['avatarUrl'] as String?,
      userId: json['userId'] as int?,
      nickname: json['nickname'] as String?, // 解析 nickname
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'avatarUrl': avatarUrl,
      'userId': userId,
      'nickname': nickname, // 反序列化 nickname
    };
  }
}
