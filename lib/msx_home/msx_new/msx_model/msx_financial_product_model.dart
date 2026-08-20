/// 金融产品数据模型
class MSXFinancialProductModel {
  /// 币种名称
  final String? currencyName;
  
  /// 币种id
  final String? currencyId;
  
  /// 最小apy
  final String? minApy;
  
  /// 最大apy
  final String? maxApy;
  
  /// 产品id
  final String? productId;

  const MSXFinancialProductModel({
    this.currencyName,
    this.currencyId,
    this.minApy,
    this.maxApy,
    this.productId,
  });

  MSXFinancialProductModel copyWith({
    String? currencyName,
    String? currencyId,
    String? minApy,
    String? maxApy,
    String? productId,
  }) {
    return MSXFinancialProductModel(
      currencyName: currencyName ?? this.currencyName,
      currencyId: currencyId ?? this.currencyId,
      minApy: minApy ?? this.minApy,
      maxApy: maxApy ?? this.maxApy,
      productId: productId ?? this.productId,
    );
  }

  factory MSXFinancialProductModel.fromJson(Map<String, dynamic> json) {
    return MSXFinancialProductModel(
      currencyName: json['currency']?.toString(),
      currencyId: json['currencyId']?.toString(),
      minApy: json['minApy']?.toString(),
      maxApy: json['maxApy']?.toString(),
      productId: json['maxApyProductId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'currencyName': currencyName,
        'currencyId': currencyId,
        'minApy': minApy,
        'maxApy': maxApy,
        'productId': productId,
      };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXFinancialProductModel && other.productId == productId;
  }

  @override
  int get hashCode => productId.hashCode;

  @override
  String toString() {
    return 'MSXFinancialProductModel(currencyName: $currencyName, currencyId: $currencyId, minApy: $minApy, maxApy: $maxApy, productId: $productId)';
  }
}

