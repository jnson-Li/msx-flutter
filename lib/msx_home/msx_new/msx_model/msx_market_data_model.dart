import 'package:flutter/foundation.dart';

/// 即将上线币种模型
class MSXUpcomingModel {
  final int? id;
  final int? symbolId;
  final String? symbol;
  final int? startTime;

  const MSXUpcomingModel({
    this.id,
    this.symbolId,
    this.symbol,
    this.startTime,
  });

  MSXUpcomingModel copyWith({
    int? id,
    int? symbolId,
    String? symbol,
    int? startTime,
  }) {
    return MSXUpcomingModel(
      id: id ?? this.id,
      symbolId: symbolId ?? this.symbolId,
      symbol: symbol ?? this.symbol,
      startTime: startTime ?? this.startTime,
    );
  }

  factory MSXUpcomingModel.fromJson(Map<String, dynamic> json) {
    return MSXUpcomingModel(
      id: _asInt(json['id']),
      symbolId: _asInt(json['symbolId']),
      symbol: json['symbol']?.toString(),
      startTime: _asInt(json['startTime']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbolId': symbolId,
        'symbol': symbol,
        'startTime': startTime,
      };

  // 便捷属性
  DateTime? get startDateTime => _timestampToDateTime(startTime);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXUpcomingModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'MSXUpcomingModel(id: $id, symbolId: $symbolId, symbol: $symbol, startTime: $startTime)';
  }
}

/// Spotlight币种模型
class MSXSpotlightModel {
  final int? id;
  final int? symbolId;
  final String? symbol;
  final int? startTime;
  final int? endTime;
  /// 交易类型 1:  spot 2: future
  final int? tradeType;

  const MSXSpotlightModel({
    this.id,
    this.symbolId,
    this.symbol,
    this.startTime,
    this.endTime,
    this.tradeType,
  });

  MSXSpotlightModel copyWith({
    int? id,
    int? symbolId,
    String? symbol,
    int? startTime,
    int? endTime,
    int? tradeType,
  }) {
    return MSXSpotlightModel(
      id: id ?? this.id,
      symbolId: symbolId ?? this.symbolId,
      symbol: symbol ?? this.symbol,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      tradeType: tradeType ?? this.tradeType,
    );
  }

  factory MSXSpotlightModel.fromJson(Map<String, dynamic> json) {
    return MSXSpotlightModel(
      id: _asInt(json['id']),
      symbolId: _asInt(json['symbolId']),
      symbol: json['symbol']?.toString(),
      startTime: _asInt(json['startTime']),
      endTime: _asInt(json['endTime']),
      tradeType: _asInt(json['tradeType']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbolId': symbolId,
        'symbol': symbol,
        'startTime': startTime,
        'endTime': endTime,
        'tradeType': tradeType,
      };

  // 便捷属性
  DateTime? get startDateTime => _timestampToDateTime(startTime);
  DateTime? get endDateTime => _timestampToDateTime(endTime);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXSpotlightModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'MSXSpotlightModel(id: $id, symbolId: $symbolId, symbol: $symbol, startTime: $startTime, endTime: $endTime)';
  }
}

/// 恐惧贪婪指数模型
class MSXFearAndGreedIndexModel {
  final int? currIndex;
  final int? yesterdayIndex;
  final int? lastWeekIndex;
  final int? lastMonthIndex;

  const MSXFearAndGreedIndexModel({
    this.currIndex,
    this.yesterdayIndex,
    this.lastWeekIndex,
    this.lastMonthIndex,
  });

  MSXFearAndGreedIndexModel copyWith({
    int? currIndex,
    int? yesterdayIndex,
    int? lastWeekIndex,
    int? lastMonthIndex,
  }) {
    return MSXFearAndGreedIndexModel(
      currIndex: currIndex ?? this.currIndex,
      yesterdayIndex: yesterdayIndex ?? this.yesterdayIndex,
      lastWeekIndex: lastWeekIndex ?? this.lastWeekIndex,
      lastMonthIndex: lastMonthIndex ?? this.lastMonthIndex,
    );
  }

  factory MSXFearAndGreedIndexModel.fromJson(Map<String, dynamic> json) {
    return MSXFearAndGreedIndexModel(
      currIndex: _asInt(json['currIndex']),
      yesterdayIndex: _asInt(json['yesterdayIndex']),
      lastWeekIndex: _asInt(json['lastWeekIndex']),
      lastMonthIndex: _asInt(json['lastMonthIndex']),
    );
  }

  Map<String, dynamic> toJson() => {
        'currIndex': currIndex,
        'yesterdayIndex': yesterdayIndex,
        'lastWeekIndex': lastWeekIndex,
        'lastMonthIndex': lastMonthIndex,
      };

  // 便捷属性
  /// 获取情绪状态描述
  String get emotionStatus {
    final index = currIndex ?? 0;
    if (index >= 0 && index <= 25) return 'Extreme Fear';
    if (index > 25 && index <= 45) return 'Fear';
    if (index > 45 && index <= 55) return 'Neutral';
    if (index > 55 && index <= 75) return 'Greed';
    if (index > 75 && index <= 100) return 'Extreme Greed';
    return 'Unknown';
  }

  /// 获取情绪状态颜色
  String get emotionColor {
    final index = currIndex ?? 0;
    if (index >= 0 && index <= 25) return 'red'; // Extreme Fear
    if (index > 25 && index <= 45) return 'orange'; // Fear
    if (index > 45 && index <= 55) return 'yellow'; // Neutral
    if (index > 55 && index <= 75) return 'lightgreen'; // Greed
    if (index > 75 && index <= 100) return 'green'; // Extreme Greed
    return 'gray';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXFearAndGreedIndexModel && other.currIndex == currIndex;
  }

  @override
  int get hashCode => currIndex.hashCode;

  @override
  String toString() {
    return 'MSXFearAndGreedIndexModel(currIndex: $currIndex, yesterdayIndex: $yesterdayIndex, lastWeekIndex: $lastWeekIndex, lastMonthIndex: $lastMonthIndex)';
  }
}

/// 金融产品模型
class MSXFinancialModel {
  /// 币种id
  final int? currencyId;
  
  /// 币种名称
  final String? currencyName;
  
  /// 理财类型 1:活期, 2:定期
  final int? financialType;
  
  /// 最小年化
  final String? minApy;
  
  /// 最大年化
  final String? maxApy;
  
  /// 理财id
  final int? productId;

  const MSXFinancialModel({
    this.currencyId,
    this.currencyName,
    this.financialType,
    this.minApy,
    this.maxApy,
    this.productId,
  });

  MSXFinancialModel copyWith({
    int? currencyId,
    String? currencyName,
    int? financialType,
    String? minApy,
    String? maxApy,
    int? productId,
  }) {
    return MSXFinancialModel(
      currencyId: currencyId ?? this.currencyId,
      currencyName: currencyName ?? this.currencyName,
      financialType: financialType ?? this.financialType,
      minApy: minApy ?? this.minApy,
      maxApy: maxApy ?? this.maxApy,
      productId: productId ?? this.productId,
    );
  }

  factory MSXFinancialModel.fromJson(Map<String, dynamic> json) {
    return MSXFinancialModel(
      currencyId: _asInt(json['currencyId']),
      currencyName: json['currencyName']?.toString(),
      financialType: _asInt(json['financialType']),
      minApy: json['minApy']?.toString(),
      maxApy: json['maxApy']?.toString(),
      productId: _asInt(json['productId']),
    );
  }

  Map<String, dynamic> toJson() => {
        'currencyId': currencyId,
        'currencyName': currencyName,
        'financialType': financialType,
        'minApy': minApy,
        'maxApy': maxApy,
        'productId': productId,
      };

  // 便捷属性
  /// 获取理财类型描述
  String get financialTypeDescription {
    switch (financialType) {
      case 1:
        return '活期';
      case 2:
        return '定期';
      default:
        return '未知';
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXFinancialModel && other.productId == productId;
  }

  @override
  int get hashCode => productId.hashCode;

  @override
  String toString() {
    return 'MSXFinancialModel(currencyId: $currencyId, currencyName: $currencyName, financialType: $financialType, minApy: $minApy, maxApy: $maxApy, productId: $productId)';
  }
}

/// 市场数据综合模型
class MSXMarketDataModel {
  final MSXUpcomingModel? upcoming;
  final MSXSpotlightModel? spotlight;
  final MSXFearAndGreedIndexModel? fearAndGreedIndex;
  final MSXFinancialModel? financial;

  const MSXMarketDataModel({
    this.upcoming,
    this.spotlight,
    this.fearAndGreedIndex,
    this.financial,
  });

  MSXMarketDataModel copyWith({
    MSXUpcomingModel? upcoming,
    MSXSpotlightModel? spotlight,
    MSXFearAndGreedIndexModel? fearAndGreedIndex,
    MSXFinancialModel? financial,
  }) {
    return MSXMarketDataModel(
      upcoming: upcoming ?? this.upcoming,
      spotlight: spotlight ?? this.spotlight,
      fearAndGreedIndex: fearAndGreedIndex ?? this.fearAndGreedIndex,
      financial: financial ?? this.financial,
    );
  }

  factory MSXMarketDataModel.fromJson(Map<String, dynamic> json) {
    return MSXMarketDataModel(
      upcoming: json['upcoming'] != null ? MSXUpcomingModel.fromJson(json['upcoming']) : null,
      spotlight: json['spotlight'] != null ? MSXSpotlightModel.fromJson(json['spotlight']) : null,
      fearAndGreedIndex: json['fearAndGreedIndex'] != null ? MSXFearAndGreedIndexModel.fromJson(json['fearAndGreedIndex']) : null,
      financial: json['financial'] != null ? MSXFinancialModel.fromJson(json['financial']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'upcoming': upcoming?.toJson(),
        'spotlight': spotlight?.toJson(),
        'fearAndGreedIndex': fearAndGreedIndex?.toJson(),
        'financial': financial?.toJson(),
      };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXMarketDataModel &&
        other.upcoming == upcoming &&
        other.spotlight == spotlight &&
        other.fearAndGreedIndex == fearAndGreedIndex &&
        other.financial == financial;
  }

  @override
  int get hashCode => Object.hash(upcoming, spotlight, fearAndGreedIndex, financial);

  @override
  String toString() {
    return 'MSXMarketDataModel(upcoming: $upcoming, spotlight: $spotlight, fearAndGreedIndex: $fearAndGreedIndex, financial: $financial)';
  }
}

// 辅助方法
int? _asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String) return int.tryParse(value);
  if (value is double) return value.toInt();
  return null;
}

List<String>? _asStringList(dynamic value) {
  if (value == null) return null;
  if (value is List) {
    return value.map((e) => e.toString()).toList();
  }
  return null;
}

DateTime? _timestampToDateTime(int? timestamp) {
  if (timestamp == null) return null;
  // 支持 10位或13位时间戳：统一转换为毫秒
  final millis = timestamp > 1000000000000 ? timestamp : timestamp * 1000;
  return DateTime.fromMillisecondsSinceEpoch(millis);
}
