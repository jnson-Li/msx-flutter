class MSXInrPaymentArgs {
  const MSXInrPaymentArgs(
    this.channel,
    this.fiat,
    this.crypto,
    this.fiatAmount, {
    this.channelInfo,
  });

  final String? channel;
  final String? fiat;
  final String? crypto;
  final String? fiatAmount;
  final String? channelInfo;
}

class MSXPayInrQuote {
  const MSXPayInrQuote({
    this.cryptoAmount,
    this.exchangeRate,
    this.paymentCurrency,
    this.paymentAmount,
  });

  factory MSXPayInrQuote.fromJson(Map<String, dynamic> json) {
    return MSXPayInrQuote(
      cryptoAmount: json['cryptoAmount'] as String?,
      exchangeRate: json['exchangeRate'] as String?,
      paymentCurrency: json['paymentCurrency'] as String?,
      paymentAmount: json['paymentAmount'] as String?,
    );
  }

  final String? cryptoAmount;
  final String? exchangeRate;
  final String? paymentCurrency;
  final String? paymentAmount;
}
