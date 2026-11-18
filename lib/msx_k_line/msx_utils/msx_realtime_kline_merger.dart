import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:k_chart/entity/index.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 合并服务端 K 线和两次推送之间的临时成交价，不污染 Repository 原始缓存。
class MSXRealtimeKlineMerger {
  const MSXRealtimeKlineMerger._();

  /// 所有具备实时 K 线推送的 CEX/股票市场都需要处理换柱衔接。
  static bool supportsServerBarMerge(MSXKlineMarketType marketType) {
    switch (marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.rwaFutures:
        return true;
      case MSXKlineMarketType.onChainType:
        return false;
    }
  }

  /// 现货、杠杆和 RWA 现货会用成交推送临时推动 K 线。
  static bool supportsTradeMerge(MSXKlineMarketType marketType) {
    switch (marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
      case MSXKlineMarketType.rwaFutures:
      case MSXKlineMarketType.stock:
        return true;
      case MSXKlineMarketType.onChainType:
        return false;
    }
  }

  /// 服务端同柱推送完整覆盖本地临时值；新柱出现时先用新柱开盘价收口上一柱。
  static List<KLineEntity> mergeServerBars({
    required List<KLineEntity> serverBars,
    List<KLineEntity>? displayedBars,
  }) {
    final merged = cloneBars(serverBars);
    if (merged.isEmpty || displayedBars == null || displayedBars.isEmpty) {
      return merged;
    }

    final displayedLastTime = displayedBars.last.time;
    final serverLast = merged.last;
    final serverLastTime = serverLast.time;
    if (displayedLastTime == null ||
        serverLastTime == null ||
        serverLastTime <= displayedLastTime) {
      return merged;
    }

    final previousIndex =
        merged.lastIndexWhere((bar) => bar.time == displayedLastTime);
    if (previousIndex < 0) {
      return merged;
    }

    final previous = merged[previousIndex];
    final linkedClose = serverLast.open;
    previous.close = linkedClose;
    previous.high = max(max(previous.open, previous.high), linkedClose);
    previous.low = min(min(previous.open, previous.low), linkedClose);
    return merged;
  }

  /// 仅用属于最后一柱时间窗口的成交更新临时 OHLC；成交量仍以服务端 K 线为准。
  static bool applyTrade({
    required List<KLineEntity> bars,
    required int? tradeTime,
    required String? tradePrice,
    required MSXKlineInterval interval,
    required int pricePrecision,
  }) {
    if (bars.isEmpty || tradeTime == null || tradePrice == null) {
      return false;
    }

    final current = bars.last;
    final barStart = current.time;
    final price = Decimal.tryParse(tradePrice);
    if (barStart == null || price == null || price < Decimal.zero) {
      return false;
    }

    final barEnd = _nextBarStart(barStart, interval);
    if (tradeTime < barStart || tradeTime >= barEnd) {
      return false;
    }

    final safePrecision = max(0, pricePrecision);
    final truncatedPrice =
        double.parse(price.floor(scale: safePrecision).toString());
    final nextHigh = max(max(current.open, current.high), truncatedPrice);
    final nextLow = min(min(current.open, current.low), truncatedPrice);
    if (current.close == truncatedPrice &&
        current.high == nextHigh &&
        current.low == nextLow) {
      return false;
    }
    current.close = truncatedPrice;
    current.high = nextHigh;
    current.low = nextLow;
    return true;
  }

  static List<KLineEntity> cloneBars(List<KLineEntity> bars) {
    return bars.map(_cloneBar).toList();
  }

  static KLineEntity _cloneBar(KLineEntity bar) {
    return KLineEntity.fromCustom(
      open: bar.open,
      close: bar.close,
      time: bar.time,
      high: bar.high,
      low: bar.low,
      vol: bar.vol,
      amount: bar.amount,
      turnover: bar.turnover,
      change: bar.change,
      ratio: bar.ratio,
    );
  }

  static int _nextBarStart(int barStart, MSXKlineInterval interval) {
    if (interval != MSXKlineInterval.month1) {
      return barStart + interval.millisecondsRefreshTime();
    }

    // 月线按自然月推进，保留服务端柱起点的 UTC 日时分秒。
    final start = DateTime.fromMillisecondsSinceEpoch(barStart, isUtc: true);
    final targetMonth = DateTime.utc(start.year, start.month + 1, 1);
    final lastDay =
        DateTime.utc(targetMonth.year, targetMonth.month + 1, 0).day;
    final target = DateTime.utc(
      targetMonth.year,
      targetMonth.month,
      min(start.day, lastDay),
      start.hour,
      start.minute,
      start.second,
      start.millisecond,
      start.microsecond,
    );
    return target.millisecondsSinceEpoch;
  }
}
