
class MSXJCFuturesCoinAdlModel {

  /// 多头adl
  int longQuantile = 0;
  /// 空头adl
  int shortQuantile = 0;
  /// 交易对
  String symbol = "";
  final int? assetType;
  /// 是否体验金
  bool welfareAccount = false;

  MSXJCFuturesCoinAdlModel({
    required this.longQuantile,
    required this.shortQuantile,
    required this.symbol,
    required this.welfareAccount,
    this.assetType,
  });

  factory MSXJCFuturesCoinAdlModel.fromMap(Map<String, dynamic> map) {
    return MSXJCFuturesCoinAdlModel(
      longQuantile: int.tryParse('${map['longQuantile']}') ?? 0,
      shortQuantile: int.tryParse(
        '${map['shortQuantile']}',
      ) ?? 0,
      symbol: map['symbol'] ?? '',
      welfareAccount: map['welfareAccount'] ?? false,
      assetType: int.tryParse(map['assetType']?.toString() ?? ''),
    );
  }
}
