import 'package:decimal/decimal.dart';

class MSXFiatAmountInput {
  ///0 fiat 1 crypto
  String? id;
  String? title;
  String? inputHint;
  String? icon;
  String? currency;
  String? colorCode;
  String? value;
  Decimal? lowLimit;
  Decimal? upLimit;
  bool? showFiatError;
  int? precision;
  bool? isShowAvailable;
  String? avaiableAmount;
  MSXFiatAmountInput(this.id, this.title, this.inputHint, this.icon,
      this.currency, this.colorCode, this.value, this.precision,
      {this.isShowAvailable, this.avaiableAmount});

  void setInputHint(String? inputHint) {
    this.inputHint = inputHint;
  }

  void setLimit(Decimal? lowLimit, Decimal? upLimit) {
    this.lowLimit = lowLimit;
    this.upLimit = upLimit;
  }

  @override
  String toString() {
    return 'MSXFiatAmountInput{id: $id, title: $title, inputHint: $inputHint, icon: $icon, currency: $currency, colorCode: $colorCode, value: $value}';
  }
}

class MSXFiatPaymentChannel {
  MSXFiatPaymentChannel({
    this.channel,
    this.icon,
    this.channelId,
    this.upLimit,
    this.lowLimit,
    this.cryptoFiatRate,
    this.channelCode,
  });

  MSXFiatPaymentChannel.fromJson(dynamic json) {
    channel = json['channel'];
    icon = json['icon'];
    channelId = json['channelId'];
    upLimit = json['upLimit'];
    lowLimit = json['lowLimit'];
    cryptoFiatRate = json['cryptoFiatRate'];
    channelCode = json['channelCode'];
  }
  String? channel;
  String? icon;
  int? channelId;
  String? upLimit;
  String? lowLimit;
  String? cryptoFiatRate;
  String? channelCode;
  MSXFiatPaymentChannel copyWith({
    String? channel,
    String? icon,
    int? channelId,
    String? upLimit,
    String? lowLimit,
    String? cryptoFiatRate,
    String? channelCode,
  }) =>
      MSXFiatPaymentChannel(
        channel: channel ?? this.channel,
        icon: icon ?? this.icon,
        channelId: channelId ?? this.channelId,
        upLimit: upLimit ?? this.upLimit,
        lowLimit: lowLimit ?? this.lowLimit,
        cryptoFiatRate: cryptoFiatRate ?? this.cryptoFiatRate,
        channelCode: channelCode ?? this.channelCode,
      );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['channel'] = channel;
    map['icon'] = icon;
    map['channelId'] = channelId;
    map['upLimit'] = upLimit;
    map['lowLimit'] = lowLimit;
    map['cryptoFiatRate'] = cryptoFiatRate;
    map['channelCode'] = channelCode;
    return map;
  }
}

class MSXFiatPaymentCurrency {
  MSXFiatPaymentCurrency({
    this.symbol,
    this.currency,
    this.precision,
  });

  MSXFiatPaymentCurrency.fromJson(dynamic json) {
    symbol = json['symbol'];
    currency = json['currency'];
    precision = json['precision'];
  }
  String? symbol;
  String? currency;
  String? colorCode;
  String? iconUrl;
  int? precision;
  MSXFiatPaymentCurrency copyWith({
    String? symbol,
    String? currency,
  }) =>
      MSXFiatPaymentCurrency(
        symbol: symbol ?? this.symbol,
        currency: currency ?? this.currency,
        precision: precision,
      );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['symbol'] = symbol;
    map['currency'] = currency;
    map['precision'] = precision;
    return map;
  }
}
