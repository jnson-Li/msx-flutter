import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

class MSXFuturesPriceModel {
  factory MSXFuturesPriceModel.fromPrice(MSXFuturesMarkIndexPrice m) {
    return MSXFuturesPriceModel.fromMap(
      m.toMap(),
    );
  }

  /// 交易对
  String s = "";

  /// 最新价格
  String p = "";

  /// 时间
  double t = 0.0;

  // 缺时间戳的有效价格可更新显示，同时保留已知时间用于拦截旧行情。
  final double? previousTimestamp;

  double get latestKnownTimestamp => t > 0 ? t : previousTimestamp ?? 0;

  MSXJCCoinSelectedPrice type = MSXJCCoinSelectedPrice.INDEX;

  MSXFuturesPriceModel({
    required this.s,
    required this.p,
    required this.t,
    required this.type,
    this.previousTimestamp,
  });

  factory MSXFuturesPriceModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesPriceModel(
      s: map['s'] ?? '',
      p: map['p'] ?? '',
      t: map['t']?.toDouble() ?? 0.0,
      type: map['type'] == MSXJCCoinSelectedPrice.MARK.name
          ? MSXJCCoinSelectedPrice.MARK
          : MSXJCCoinSelectedPrice.INDEX,
    );
  }

  MSXFuturesPriceModel copyWith({
    String? s,
    String? p,
    double? t,
    double? previousTimestamp,
    MSXJCCoinSelectedPrice? type,
  }) {
    return MSXFuturesPriceModel(
      s: s ?? this.s,
      p: p ?? this.p,
      t: t ?? this.t,
      previousTimestamp: previousTimestamp ?? this.previousTimestamp,
      type: type ?? this.type,
    );
  }
}
