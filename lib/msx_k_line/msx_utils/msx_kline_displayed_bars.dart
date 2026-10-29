import 'package:k_chart/entity/index.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_series.dart';

/// 当前画在图上的 K 线柱。
/// 跟随价格基准的市场重拉首屏前丢掉这些柱，并作废已经开始、尚未发布的计算。
class MSXKlineDisplayedBars {
  List<KLineEntity>? bars;

  int _generation = 0;

  /// 记下当前世代。计算跨过 await 之后，用 [accepts] 确认基准没有再换过。
  int capture() => _generation;

  /// 世代仍是开始计算时的那一代，结果才能写回。
  bool accepts(int capturedGeneration) => capturedGeneration == _generation;

  /// U 本位和 RWA 合约在已有周期时重拉首屏，必须丢掉旧柱。
  /// 币本位等不换 K 线、或周期还没就绪的情况保留现有柱和进行中的计算。
  bool invalidateForBasisSwitch({
    required MSXKlineMarketType marketType,
    required bool hasActiveInterval,
  }) {
    if (!msxKlineSeriesFollowsPriceBasis(marketType) || !hasActiveInterval) {
      return false;
    }
    bars = null;
    _generation++;
    return true;
  }
}
