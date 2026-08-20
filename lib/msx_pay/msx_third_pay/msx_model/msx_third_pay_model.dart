import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';

class MSXPayFiatModel {
  int? id;
  String? fiat;
  String? symbol;
  num? maxAmount;
  num? minAmount;
  String? colorCode;

  MSXPayFiatModel(
      {this.id, this.fiat, this.symbol, this.maxAmount, this.minAmount});

  MSXPayFiatModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    fiat = json['fiat'];
    symbol = json['symbol'];
    maxAmount = json['maxAmount'];
    minAmount = json['minAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['fiat'] = fiat;
    data['symbol'] = symbol;
    data['maxAmount'] = maxAmount;
    data['minAmount'] = minAmount;
    return data;
  }
}

class MSXPayFiatModelSelector {
  int? fiatId;
  String? fiat;

  MSXPayFiatModelSelector({this.fiatId, this.fiat});

  MSXPayFiatModelSelector.fromJson(Map<String, dynamic> json) {
    fiatId = json['fiatId'];
    fiat = json['fiat'];

  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['fiatId'] = fiatId;
    data['fiat'] = fiat;
    return data;
  }
}

class MSXPayCryptosModel {
  int? id;
  String? crypto;
  List<num>? chainIds;
  num? minAmount;
  String? imgUrl;
  int? maxPrecision;
  int? decimals;

  MSXPayCryptosModel({this.id, this.crypto, this.chainIds, this.minAmount,this.decimals});

  MSXPayCryptosModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    crypto = json['crypto'];
    chainIds = json['chainIds'].cast<num>();
    minAmount = json['minAmount'];
    decimals = json['decimals'];

  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['crypto'] = crypto;
    data['chainIds'] = chainIds;
    data['minAmount'] = minAmount;
    data['decimals'] = decimals;

    return data;
  }
}

class MSXPayCryptosModelSelector {
  int? cryptoId;
  String? crypto;


  MSXPayCryptosModelSelector({this.cryptoId, this.crypto,});

  MSXPayCryptosModelSelector.fromJson(Map<String, dynamic> json) {
    cryptoId = json['cryptoId'];
    crypto = json['crypto'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['cryptoId'] = cryptoId;
    data['crypto'] = crypto;
    return data;
  }
}

class MSXPayMethodsModel {
  int? id;
  String? method;
  String? iconUrl;

  MSXPayMethodsModel({this.id, this.method, this.iconUrl});

  MSXPayMethodsModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    method = json['method'];
    iconUrl = json['iconUrl'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['method'] = method;
    data['iconUrl'] = iconUrl;
    return data;
  }
}

class MSXPayLimitModel {
  int? fiatId;
  int? cryptoId;
  int? methodId;
  num? maxAmount;
  num? minAmount;

  MSXPayLimitModel(
      {this.fiatId,
      this.cryptoId,
      this.methodId,
      this.minAmount,
      this.maxAmount});

  MSXPayLimitModel.fromJson(Map<String, dynamic> json) {
    fiatId = json['fiatId'];
    cryptoId = json['cryptoId'];
    methodId = json['methodId'];
    minAmount = json['minAmount'];
    maxAmount = json['maxAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['fiatId'] = fiatId;
    data['cryptoId'] = cryptoId;
    data['methodId'] = methodId;
    data['minAmount'] = minAmount;
    data['maxAmount'] = maxAmount;
    return data;
  }
}

class MSXPayChannelModel {
  int? channelId;
  String? channel;
  String? iconUrl;
  String? amount;
  bool? best;
  String? chainId;

  MSXPayChannelModel(
      {this.channelId,
      this.channel,
      this.iconUrl,
      this.amount,
      this.best,
      this.chainId});

  MSXPayChannelModel.fromJson(Map<String, dynamic> json) {
    channelId = json['channelId'];
    channel = json['channel'];
    iconUrl = json['iconUrl'];
    amount = json['amount'];
    best = json['best'];
    chainId = json['chainId'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['channelId'] = channelId;
    data['channel'] = channel;
    data['iconUrl'] = iconUrl;
    data['amount'] = amount;
    data['best'] = best;
    data['chainId'] = chainId;
    return data;
  }
}

class MSXPayChannelConfigModel {
  int? channelId;
  String? channel;
  String? iconUrl;
  String? disclaimer;
  int? process;

  MSXPayChannelConfigModel(
      {this.channelId,
      this.channel,
      this.iconUrl,
      this.disclaimer,
      this.process});

  MSXPayChannelConfigModel.fromJson(Map<String, dynamic> json) {
    channelId = json['channelId'];
    channel = json['channel'];
    iconUrl = json['iconUrl'];
    disclaimer = json['disclaimer'];
    process = json['process'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['channelId'] = channelId;
    data['channel'] = channel;
    data['iconUrl'] = iconUrl;
    data['disclaimer'] = disclaimer;
    data['process'] = process;
    return data;
  }
}

class MSXPayChannelOrderInfoModel {
  String? channel;
  String? quoteId;
  String? price;
  String? fee;
  String? jcFee;
  String? paymentAmount;
  String? amount;
  String? fiat;
  String? crypto;
  String? feeUnit;

  MSXPayChannelOrderInfoModel(
      {this.channel,
      this.quoteId,
      this.price,
      this.fee,
      this.jcFee,
      this.paymentAmount,
      this.amount,
      this.fiat,
      this.crypto,
      this.feeUnit});

  MSXPayChannelOrderInfoModel.fromJson(Map<String, dynamic> json) {
    channel = json['channel'];
    quoteId = json['quoteId'];
    price = json['price'];
    fee = json['fee'];
    jcFee = json['jcFee'];
    paymentAmount = json['paymentAmount'];
    amount = json['amount'];
    fiat = json['fiat'];
    crypto = json['crypto'];
    feeUnit = json['feeUnit'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['channel'] = channel;
    data['quoteId'] = quoteId;
    data['price'] = price;
    data['fee'] = fee;
    data['jcFee'] = jcFee;
    data['paymentAmount'] = paymentAmount;
    data['amount'] = amount;
    data['fiat'] = fiat;
    data['crypto'] = crypto;
    return data;
  }
}

class MSXPayOrderLimit {
  int? fiatId;
  int? cryptoId;
  int? methodId;
  num? maxAmount;
  num? minAmount;

  MSXPayOrderLimit(
      {this.fiatId,
      this.cryptoId,
      this.methodId,
      this.maxAmount,
      this.minAmount});

  MSXPayOrderLimit.fromJson(Map<String, dynamic> json) {
    fiatId = json['fiatId'];
    cryptoId = json['cryptoId'];
    methodId = json['methodId'];
    maxAmount = json['maxAmount'];
    minAmount = json['minAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['fiatId'] = fiatId;
    data['cryptoId'] = cryptoId;
    data['methodId'] = methodId;
    data['maxAmount'] = maxAmount;
    data['minAmount'] = minAmount;
    return data;
  }
}


class MSXEstimatedQuotation{
  String? channel;
  String? quoteId;
  String? price;
  String? fee;
  String? feeUnit;
  String? jcFee;
  String? paym;
  String? entAmount;
  String? amount;
  String? fiat;
  String? crypto;

  MSXEstimatedQuotation({
      this.channel,
      this.quoteId,
      this.price,
      this.fee,
      this.feeUnit,
      this.jcFee,
      this.paym,
      this.entAmount,
      this.amount,
      this.fiat,
      this.crypto});


  MSXEstimatedQuotation.fromJson(Map<String, dynamic> json) {
    channel = json['channel'];
    quoteId = json['quoteId'];
    price = json['price'];
    fee = json['fee'];
    feeUnit=json['feeUnit'];
    jcFee = json['jcFee'];
    paym=json['paym'];
    entAmount=json['entAmount'];
    amount = json['amount'];
    fiat = json['fiat'];
    crypto = json['crypto'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['channel'] = channel;
    data['quoteId'] = quoteId;
    data['price'] = price;
    data['fee'] = fee;
    data['feeUnit'] = feeUnit;
    data['jcFee'] = jcFee;
    data['paym'] = paym;
    data['entAmount'] = entAmount;
    data['amount'] = amount;
    data['fiat'] = fiat;
    data['crypto'] = crypto;
    return data;
  }
}

class MSXThirdPayOrderDetail{
  String? id;
  String? method;
  String? channel;
  String? fiat;
  double? fiatAmount;
  String? crypto;
  double? cryptoAmount;
  String? orderType;
  double? feeAmount;
  double? quotePrice;
  String? redirectUrl;
  String? status;
  int? createdTime;


  MSXThirdPayOrderDetail({this.id, this.method, this.channel, this.fiat,
      this.fiatAmount, this.crypto, this.cryptoAmount, this.orderType,
      this.feeAmount, this.quotePrice, this.redirectUrl, this.status,
      this.createdTime});

  MSXThirdPayOrderDetail.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    method = json['method'];
    channel = json['channel'];
    fiat = json['fiat'];
    fiatAmount = json['fiatAmount'];
    crypto = json['crypto'];
    cryptoAmount = json['cryptoAmount'];
    orderType = json['orderType'];
    feeAmount = json['feeAmount'];
    quotePrice = json['quotePrice'];
    redirectUrl = json['redirectUrl'];
    status = json['status'];
    createdTime = json['createdTime'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['method'] = method;
    data['channel'] = channel;
    data['fiat'] = fiat;
    data['fiatAmount'] = fiatAmount;
    data['crypto'] = crypto;
    data['cryptoAmount'] = cryptoAmount;
    data['orderType'] = orderType;
    data['feeAmount'] = feeAmount;
    data['redirectUrl'] = redirectUrl;
    data['status'] = status;
    data['createdTime'] = createdTime;
    return data;
  }
}


class MSXThirdPayFilterStatus{
  MSXThirdPayStatus? thirdPayTradeType;
  String? name;
  MSXThirdPayFilterStatus({this.thirdPayTradeType, this.name});
}
class MSXThirdPayFiltrTradeType{
  MSXThirdPayTradeType? thirdPayTradeType;
  String? name;
  MSXThirdPayFiltrTradeType({this.thirdPayTradeType, this.name});
}