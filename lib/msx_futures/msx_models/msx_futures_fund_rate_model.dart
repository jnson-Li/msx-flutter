import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

class MSXFuturesFundRateModel {
  factory MSXFuturesFundRateModel.fromFundRate(MSXFuturesFundRate m) {
    Map<String, dynamic> map = {
      'symbol': m.symbol,
      'fundingRate': m.rate,
    };
    return MSXFuturesFundRateModel.fromMap(map);
  }
    String symbol = "";
    double fundingRate = 0;
    // 百分比展示保留接口原始十进制，避免先转换浮点再缩放。
    final String? rawFundingRate;
    String get fundingRateText => rawFundingRate ?? fundingRate.toString();
    int nextCollectionTime = 0;
    int collectionInternal = 0;

  MSXFuturesFundRateModel({
    required this.symbol,
    required this.fundingRate,
    this.rawFundingRate,
    required this.nextCollectionTime,
    required this.collectionInternal,
  });

  factory MSXFuturesFundRateModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesFundRateModel(
      symbol: map['symbol'] ?? '',
      rawFundingRate: map['fundingRate']?.toString(),
      fundingRate: double.tryParse('${map['fundingRate']}') ?? 0.0,
      nextCollectionTime: int.tryParse('${map['nextCollectionTime']}') ?? 0,
      collectionInternal: int.tryParse('${map['collectionInternal']}') ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'symbol': symbol,
      'fundingRate': fundingRate,
      'nextCollectionTime': nextCollectionTime,
      'collectionInternal': collectionInternal,
    };
  }
}
