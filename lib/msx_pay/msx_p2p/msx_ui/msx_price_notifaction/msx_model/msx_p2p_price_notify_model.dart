class MSXP2pPriceNotifyModel {
  final int? id;
  final int? tradeType;
  final String? crypto; // 如 USDT、BTC
  final String? fiat; // 如 CNY、USD
  final double? price; // 目标价格

  MSXP2pPriceNotifyModel({
    this.id,
    this.tradeType,
    this.crypto,
    this.fiat,
    this.price,
  });

  factory MSXP2pPriceNotifyModel.fromJson(Map<String, dynamic> json) {
    return MSXP2pPriceNotifyModel(
      id: json['id'] as int?,
      tradeType: json['tradeType'] as int?,
      crypto: json['crypto'] as String?,
      fiat: json['fiat'] as String?,
      price: (json['price'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tradeType': tradeType,
      'crypto': crypto,
      'fiat': fiat,
      'price': price,
    };
  }
}
