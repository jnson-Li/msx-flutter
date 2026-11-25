/* {
		"welfareId": 74091323254445,
		"amount": "45",
		"coin": "usdt",
		"leverage": 1,
		"startTime": 1692845548570,
		"endTime": 1693536748570,
		"symbol": "btc_usdt",
		"positionType": "ISOLATED",
		"type": "FUTURE_EXPERIENCE",
		"contractType": "PERPETUAL"
	}, */
class MSXFuturesCouponModel {
  int welfareId = 0;
  String symbol = "";
  String coin = "";
  String type = "";
  int startTime = 0;
  int endTime = 0;
  int leverage = 0;
  String amount = "";
  String positionType = "";
  String contractType = "";

  /// 可支持得币对
  List<MSXCouponSymbols>? symbols;

  /// 获取支持的所有币对
  String? get getSymbolsStr {
    return symbols?.map((value) {
      return value.symbol?.toUpperCase().replaceAll('_', '');
    },
    ).join(', ');
  }

  MSXFuturesCouponModel(
      {required this.welfareId,
      required this.symbol,
      required this.coin,
      required this.type,
      required this.startTime,
      required this.endTime,
      required this.leverage,
      required this.amount,
      required this.positionType,
      required this.contractType,
      this.symbols});

  MSXFuturesCouponModel.fromJson(Map<String, dynamic> json) {
    welfareId = int.tryParse('${json['welfareId']}') ?? 0;
    amount = json['amount'] ?? '';
    coin = json['coin'] ?? '';
    startTime = int.tryParse('${json['startTime']}') ?? 0;
    endTime = int.tryParse('${json['endTime']}') ?? 0;
    leverage = int.tryParse('${json['leverage']}') ?? 0;
    type = json['type'] ?? '';
    positionType = json['positionType'] ?? '';
    symbol = json['symbol'] ?? '';
    contractType = json['contractType'] ?? '';
    if (json['symbols'] != null) {
      symbols = <MSXCouponSymbols>[];
      json['symbols'].forEach((v) {
        symbols!.add(MSXCouponSymbols.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'welfareId': welfareId,
      'symbol': symbol,
      'coin': coin,
      'type': type,
      'startTime': startTime,
      'endTime': endTime,
      'leverage': leverage,
      'amount': amount,
      'positionType': positionType,
      'contractType': contractType,
    };
  }
}

//
class MSXFuturesBounsConfigModel {
  String coin = "";
  String amount = "";

  MSXFuturesBounsConfigModel({
    required this.coin,
    required this.amount,
  });

  factory MSXFuturesBounsConfigModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesBounsConfigModel(
      coin: map['coin'] ?? '',
      amount: map['amount'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'coin': coin,
      'amount': amount,
    };
  }
}

/// 可支持得币对列表
class MSXCouponSymbols {
  /// 币对名
  String? symbol;

  /// 类型
  String? contractType;

  MSXCouponSymbols({this.symbol, this.contractType});

  MSXCouponSymbols.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    contractType = json['contractType'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['symbol'] = this.symbol;
    data['contractType'] = this.contractType;
    return data;
  }
}
