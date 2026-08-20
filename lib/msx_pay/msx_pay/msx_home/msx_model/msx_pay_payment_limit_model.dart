class MSXPayPaymentLimitModel {
  final int? userId;

  final String? dailyUseLimit; // 日使用额度
  final String? dailyLimit; // 日限制
  final String? remainingAmount; // 日剩余

  final String? monthlyUseLimit; // 月使用额度
  final String? monthlyLimit; // 月限制
  final String? monthRemainingAmount; // 月剩余

  final String? yearlyUseLimit; // 年使用额度
  final String? yearlyLimit; // 年限制
  final String? yearRemainingAmount; // 年剩余

  MSXPayPaymentLimitModel({
    this.userId,
    this.dailyUseLimit,
    this.dailyLimit,
    this.remainingAmount,
    this.monthlyUseLimit,
    this.monthlyLimit,
    this.monthRemainingAmount,
    this.yearlyUseLimit,
    this.yearlyLimit,
    this.yearRemainingAmount,
  });

  factory MSXPayPaymentLimitModel.fromJson(Map<String, dynamic> json) {
    return MSXPayPaymentLimitModel(
      userId: json['userId'],
      dailyUseLimit: json['dailyUseLimit']?.toString(),
      dailyLimit: json['dailyLimit']?.toString(),
      remainingAmount: json['remainingAmount']?.toString(),
      monthlyUseLimit: json['monthlyUseLimit']?.toString(),
      monthlyLimit: json['monthlyLimit']?.toString(),
      monthRemainingAmount: json['monthRemainingAmount']?.toString(),
      yearlyUseLimit: json['yearlyUseLimit']?.toString(),
      yearlyLimit: json['yearlyLimit']?.toString(),
      yearRemainingAmount: json['yearRemainingAmount']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'dailyUseLimit': dailyUseLimit,
      'dailyLimit': dailyLimit,
      'remainingAmount': remainingAmount,
      'monthlyUseLimit': monthlyUseLimit,
      'monthlyLimit': monthlyLimit,
      'monthRemainingAmount': monthRemainingAmount,
      'yearlyUseLimit': yearlyUseLimit,
      'yearlyLimit': yearlyLimit,
      'yearRemainingAmount': yearRemainingAmount,
    };
  }
}
