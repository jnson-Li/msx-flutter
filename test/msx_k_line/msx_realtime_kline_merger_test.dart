import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/entity/index.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_utils/msx_realtime_kline_merger.dart';

KLineEntity bar({
  required int time,
  required double open,
  required double high,
  required double low,
  required double close,
  double volume = 1,
}) {
  return KLineEntity.fromCustom(
    open: open,
    close: close,
    time: time,
    high: high,
    low: low,
    vol: volume,
    amount: volume,
  );
}

void main() {
  group('适用市场范围', () {
    test('CEX 市场都合并服务器 K 线和成交推送', () {
      const cexMarkets = [
        MSXKlineMarketType.spot,
        MSXKlineMarketType.margin,
        MSXKlineMarketType.uType,
        MSXKlineMarketType.cType,
        MSXKlineMarketType.deUType,
        MSXKlineMarketType.deCType,
        MSXKlineMarketType.forceType,
        MSXKlineMarketType.simUType,
        MSXKlineMarketType.simCType,
      ];

      for (final marketType in cexMarkets) {
        expect(
          MSXRealtimeKlineMerger.supportsServerBarMerge(marketType),
          isTrue,
          reason: '$marketType 应合并服务器 K 线',
        );
        expect(
          MSXRealtimeKlineMerger.supportsTradeMerge(marketType),
          isTrue,
          reason: '$marketType 应合并成交推送',
        );
      }
    });

    test('RWA 现货合并服务器 K 线与成交，链上快照不参与实时合并', () {
      expect(
        MSXRealtimeKlineMerger.supportsServerBarMerge(
          MSXKlineMarketType.stock,
        ),
        isTrue,
      );
      expect(
        MSXRealtimeKlineMerger.supportsTradeMerge(MSXKlineMarketType.stock),
        isTrue,
      );
      expect(
        MSXRealtimeKlineMerger.supportsServerBarMerge(
          MSXKlineMarketType.onChainType,
        ),
        isFalse,
      );
      expect(
        MSXRealtimeKlineMerger.supportsTradeMerge(
          MSXKlineMarketType.onChainType,
        ),
        isFalse,
      );
    });
  });

  group('实时成交合并', () {
    test('只更新当前柱并按价格精度向下截断', () {
      final bars = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 101,
          low: 99,
          close: 100,
        ),
      ];

      final updated = MSXRealtimeKlineMerger.applyTrade(
        bars: bars,
        tradeTime: 90 * 1000,
        tradePrice: '101.239',
        interval: MSXKlineInterval.minute1,
        pricePrecision: 2,
      );

      expect(updated, isTrue);
      expect(bars.single.close, 101.23);
      expect(bars.single.high, 101.23);
      expect(bars.single.low, 99);
      expect(bars.single.vol, 1);
    });

    test('高低价始终包含开盘价', () {
      final bars = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 99,
          low: 101,
          close: 100,
        ),
      ];

      MSXRealtimeKlineMerger.applyTrade(
        bars: bars,
        tradeTime: 90 * 1000,
        tradePrice: '100',
        interval: MSXKlineInterval.minute1,
        pricePrecision: 2,
      );

      expect(bars.single.high, 100);
      expect(bars.single.low, 100);
    });

    test('拒绝上一柱和下一柱边界的成交', () {
      final bars = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 101,
          low: 99,
          close: 100,
        ),
      ];

      expect(
        MSXRealtimeKlineMerger.applyTrade(
          bars: bars,
          tradeTime: 59 * 1000,
          tradePrice: '98',
          interval: MSXKlineInterval.minute1,
          pricePrecision: 2,
        ),
        isFalse,
      );
      expect(
        MSXRealtimeKlineMerger.applyTrade(
          bars: bars,
          tradeTime: 120 * 1000,
          tradePrice: '102',
          interval: MSXKlineInterval.minute1,
          pricePrecision: 2,
        ),
        isFalse,
      );
      expect(bars.single.close, 100);
    });

    test('截断后没有 OHLC 变化时不触发重绘', () {
      final bars = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 101.23,
          low: 99,
          close: 101.23,
        ),
      ];

      expect(
        MSXRealtimeKlineMerger.applyTrade(
          bars: bars,
          tradeTime: 90 * 1000,
          tradePrice: '101.239',
          interval: MSXKlineInterval.minute1,
          pricePrecision: 2,
        ),
        isFalse,
      );
    });
  });

  group('服务端 K 线合并', () {
    test('同柱推送完整覆盖本地成交产生的临时影线', () {
      final displayed = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 110,
          low: 90,
          close: 108,
        ),
      ];
      final server = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 102,
          low: 99,
          close: 101,
          volume: 5,
        ),
      ];

      final merged = MSXRealtimeKlineMerger.mergeServerBars(
        serverBars: server,
        displayedBars: displayed,
      );

      expect(merged.single.open, 100);
      expect(merged.single.high, 102);
      expect(merged.single.low, 99);
      expect(merged.single.close, 101);
      expect(merged.single.vol, 5);
    });

    test('新柱开盘价收口上一柱并扩展影线', () {
      final displayed = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 102,
          low: 99,
          close: 101,
        ),
      ];
      final server = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 102,
          low: 99,
          close: 101,
        ),
        bar(
          time: 120 * 1000,
          open: 103,
          high: 104,
          low: 102,
          close: 103.5,
        ),
      ];

      final merged = MSXRealtimeKlineMerger.mergeServerBars(
        serverBars: server,
        displayedBars: displayed,
      );

      expect(merged.first.close, 103);
      expect(merged.first.high, 103);
      expect(merged.first.low, 99);
      expect(merged.last.open, 103);
      expect(merged.last.close, 103.5);
    });

    test('合并结果不修改 Repository 原始对象', () {
      final server = [
        bar(
          time: 60 * 1000,
          open: 100,
          high: 102,
          low: 99,
          close: 101,
        ),
      ];

      final merged = MSXRealtimeKlineMerger.mergeServerBars(
        serverBars: server,
      );
      merged.single.close = 999;

      expect(server.single.close, 101);
    });
  });

  test('月线使用自然月边界判断成交归属', () {
    final start = DateTime.utc(2026, 1, 31).millisecondsSinceEpoch;
    final bars = [
      bar(time: start, open: 100, high: 100, low: 100, close: 100),
    ];

    expect(
      MSXRealtimeKlineMerger.applyTrade(
        bars: bars,
        tradeTime: DateTime.utc(2026, 2, 27).millisecondsSinceEpoch,
        tradePrice: '101',
        interval: MSXKlineInterval.month1,
        pricePrecision: 2,
      ),
      isTrue,
    );
    expect(
      MSXRealtimeKlineMerger.applyTrade(
        bars: bars,
        tradeTime: DateTime.utc(2026, 2, 28).millisecondsSinceEpoch,
        tradePrice: '102',
        interval: MSXKlineInterval.month1,
        pricePrecision: 2,
      ),
      isFalse,
    );
  });
}
