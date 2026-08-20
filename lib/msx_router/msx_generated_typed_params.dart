/// 自动生成的强类型参数类
/// 基于 routes_config.yaml 配置文件生成

/// 现货K线页面参数
class MSXKlineSpotParams {
  final String market;
  final String? type;

  const MSXKlineSpotParams({
    required this.market,
    this.type,
  });

  Map<String, dynamic> toMap() {
    return {
      'market': market,
      'type': type,
    };
  }

  factory MSXKlineSpotParams.fromMap(Map<String, dynamic> map) {
    return MSXKlineSpotParams(
      market: map['market'] as String,
      type: map['type'] as String?,
    );
  }
}

/// 合约K线页面参数
class MSXKlineFuturesParams {
  final String market;
  final String? type;

  const MSXKlineFuturesParams({
    required this.market,
    this.type,
  });

  Map<String, dynamic> toMap() {
    return {
      'market': market,
      'type': type,
    };
  }

  factory MSXKlineFuturesParams.fromMap(Map<String, dynamic> map) {
    return MSXKlineFuturesParams(
      market: map['market'] as String,
      type: map['type'] as String?,
    );
  }
}

/// 福利中心页面参数
class MSXWelfareCenterParams {
  final int? index;

  const MSXWelfareCenterParams({
    this.index,
  });

  Map<String, dynamic> toMap() {
    return {
      'index': index,
    };
  }

  factory MSXWelfareCenterParams.fromMap(Map<String, dynamic> map) {
    return MSXWelfareCenterParams(
      index: map['index'] as int?,
    );
  }
}

/// 行情-现货参数
class MSXMarketSpotParams {
  final String? index;

  const MSXMarketSpotParams({
    this.index,
  });

  Map<String, dynamic> toMap() {
    return {
      'index': index,
    };
  }

  factory MSXMarketSpotParams.fromMap(Map<String, dynamic> map) {
    return MSXMarketSpotParams(
      index: map['index'] as String?,
    );
  }
}

/// 现货交易页面参数
class MSXTradeSpotParams {
  final String market;
  final String? side;

  const MSXTradeSpotParams({
    required this.market,
    this.side,
  });

  Map<String, dynamic> toMap() {
    return {
      'market': market,
      'side': side,
    };
  }

  factory MSXTradeSpotParams.fromMap(Map<String, dynamic> map) {
    return MSXTradeSpotParams(
      market: map['market'] as String,
      side: map['side'] as String?,
    );
  }
}

/// 永续合约交易页面参数
class MSXFuturesUsdMParams {
  final String? market;
  final String? side;

  const MSXFuturesUsdMParams({
    this.market,
    this.side,
  });

  Map<String, dynamic> toMap() {
    return {
      'market': market,
      'side': side,
    };
  }

  factory MSXFuturesUsdMParams.fromMap(Map<String, dynamic> map) {
    return MSXFuturesUsdMParams(
      market: map['market'] as String?,
      side: map['side'] as String?,
    );
  }
}

/// 我的带单主页参数
class MSXFuturesCopyTradeLeaderParams {
  final String? type;
  final String accountId;

  const MSXFuturesCopyTradeLeaderParams({
    this.type,
    required this.accountId,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'accountId': accountId,
    };
  }

  factory MSXFuturesCopyTradeLeaderParams.fromMap(Map<String, dynamic> map) {
    return MSXFuturesCopyTradeLeaderParams(
      type: map['type'] as String?,
      accountId: map['accountId'] as String,
    );
  }
}

/// 资金历史记录页面参数
class MSXWalletsFundingRecordsParams {
  final String? index;

  const MSXWalletsFundingRecordsParams({
    this.index,
  });

  Map<String, dynamic> toMap() {
    return {
      'index': index,
    };
  }

  factory MSXWalletsFundingRecordsParams.fromMap(Map<String, dynamic> map) {
    return MSXWalletsFundingRecordsParams(
      index: map['index'] as String?,
    );
  }
}

/// 合约订单记录页面参数
class MSXFuturesHistoryRecordParams {
  final int? coinType;
  final int? index;

  const MSXFuturesHistoryRecordParams({
    this.coinType,
    this.index,
  });

  Map<String, dynamic> toMap() {
    return {
      'coinType': coinType,
      'index': index,
    };
  }

  factory MSXFuturesHistoryRecordParams.fromMap(Map<String, dynamic> map) {
    return MSXFuturesHistoryRecordParams(
      coinType: map['coinType'] as int?,
      index: map['index'] as int?,
    );
  }
}

/// 充值页面参数
class MSXDepositParams {
  final String currency;

  const MSXDepositParams({
    required this.currency,
  });

  Map<String, dynamic> toMap() {
    return {
      'currency': currency,
    };
  }

  factory MSXDepositParams.fromMap(Map<String, dynamic> map) {
    return MSXDepositParams(
      currency: map['currency'] as String,
    );
  }
}

/// 划转页面参数
class MSXTransferParams {
  final String from;
  final String to;
  final String currency;

  const MSXTransferParams({
    required this.from,
    required this.to,
    required this.currency,
  });

  Map<String, dynamic> toMap() {
    return {
      'from': from,
      'to': to,
      'currency': currency,
    };
  }

  factory MSXTransferParams.fromMap(Map<String, dynamic> map) {
    return MSXTransferParams(
      from: map['from'] as String,
      to: map['to'] as String,
      currency: map['currency'] as String,
    );
  }
}

/// 合约信息页面参数
class MSXFuturesInfoParams {
  final String symbol;

  const MSXFuturesInfoParams({
    required this.symbol,
  });

  Map<String, dynamic> toMap() {
    return {
      'symbol': symbol,
    };
  }

  factory MSXFuturesInfoParams.fromMap(Map<String, dynamic> map) {
    return MSXFuturesInfoParams(
      symbol: map['symbol'] as String,
    );
  }
}

/// P2P买卖页面参数
class MSXQuickBuyP2pTradingParams {
  final String? index;

  const MSXQuickBuyP2pTradingParams({
    this.index,
  });

  Map<String, dynamic> toMap() {
    return {
      'index': index,
    };
  }

  factory MSXQuickBuyP2pTradingParams.fromMap(Map<String, dynamic> map) {
    return MSXQuickBuyP2pTradingParams(
      index: map['index'] as String?,
    );
  }
}

/// P2P订单详情页面参数
class MSXP2pTradingDetailParams {
  final String id;

  const MSXP2pTradingDetailParams({
    required this.id,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
    };
  }

  factory MSXP2pTradingDetailParams.fromMap(Map<String, dynamic> map) {
    return MSXP2pTradingDetailParams(
      id: map['id'] as String,
    );
  }
}

