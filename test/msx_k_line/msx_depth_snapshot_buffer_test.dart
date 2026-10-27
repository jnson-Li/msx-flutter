import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_snapshot_loader.dart';

MSX_DepthModel update(int id,
    {int? first, String symbol = 'A', int levels = 1}) {
  return MSX_DepthModel(
    symbol: symbol,
    lastUpdateId: id,
    bids: {for (var i = 0; i < levels; i++) '${i + 1}': '$id'},
    asks: {},
  )..firstUpdateId = first ?? id;
}

void main() {
  // 使用假时钟和较小容量触发边界，不连接 REST、WS 或 worker isolate。
  void bufferTest(
    String name,
    Future<void> Function(WidgetTester, MSXDepthProducer, List<bool>) body, {
    bool isStock = false,
  }) {
    testWidgets(name, (tester) async {
      final refreshes = <bool>[];
      final producer = MSXDepthProducer(
        needFormatted: false,
        isStock: isStock,
        maxBufferedMessages: 2,
        maxBufferedLevels: 4,
        snapshotWaitTimeout: const Duration(seconds: 10),
        onSnapshotRequired: () => refreshes.add(true),
      )..changeSymbol('A');
      try {
        await body(tester, producer, refreshes);
      } finally {
        producer.close();
        await tester.pump();
        await tester.pump(const Duration(seconds: 11));
      }
    });
  }

  bufferTest('快照到来前按序缓存，衔接后重放并释放计数', (_, producer, refreshes) async {
    producer.wsDataCome(update(11));
    producer.wsDataCome(update(12));
    expect(producer.bufferedMessageCount, 2);
    producer.historyCome(update(10));
    expect(producer.synchronizedDepth!.bids, {'1': '12'});
    expect(producer.synchronizedDepth!.lastUpdateId, 12);
    expect(producer.bufferedMessageCount, 0);
    expect(producer.bufferedLevelCount, 0);
    producer.wsDataCome(update(13));
    expect(producer.synchronizedDepth!.lastUpdateId, 13);
    expect(refreshes, isEmpty);
    // 在异步渲染开始前停止，测试只验证数据同步，不启动 worker。
    producer.close();
  });

  bufferTest('消息数恰好达上限允许，下一条超限整批丢弃且拒绝旧快照', (_, p, refreshes) async {
    p.wsDataCome(update(11));
    p.wsDataCome(update(12));
    expect(refreshes, isEmpty);
    p.wsDataCome(update(13));
    expect(p.bufferedMessageCount, 0);
    expect(p.bufferedLevelCount, 0);
    expect(refreshes.length, 1);
    p.historyCome(update(12));
    expect(p.synchronizedDepth, isNull);
    p.wsDataCome(update(14));
    p.historyCome(update(13));
    expect(p.synchronizedDepth!.lastUpdateId, 14);
    expect(p.synchronizedDepth!.bids, {'1': '14'});
    p.close();
  });

  bufferTest('双侧累计档位数超限，即使消息数未超限也释放', (_, p, refreshes) async {
    final first = update(11, levels: 2)..asks = {'3': '1', '4': '1'};
    p.wsDataCome(first);
    expect(p.bufferedLevelCount, 4);
    p.wsDataCome(update(12));
    expect(p.bufferedLevelCount, 0);
    expect(p.bufferedMessageCount, 0);
    expect(refreshes.length, 1);
  });

  bufferTest('单条超大消息不入队，后续空缓存也不能接受缺少该消息的旧快照', (_, p, refreshes) async {
    p.wsDataCome(update(11, levels: 5));
    expect(p.bufferedMessageCount, 0);
    p.historyCome(update(10));
    expect(p.synchronizedDepth, isNull);
    p.historyCome(update(11));
    expect(p.synchronizedDepth!.lastUpdateId, 11);
    expect(refreshes.length, 2);
    p.close();
  });

  bufferTest('等待时间从首条消息计算，后续消息不能无限续期', (tester, p, refreshes) async {
    p.wsDataCome(update(11));
    await tester.pump(const Duration(seconds: 9));
    p.wsDataCome(update(12));
    expect(refreshes, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(p.bufferedMessageCount, 0);
    expect(refreshes.length, 1);
    await tester.pump(const Duration(seconds: 20));
    expect(refreshes.length, 1);
    p.historyCome(update(11));
    expect(p.synchronizedDepth, isNull);
  });

  bufferTest('快照太旧无法衔接时不发布不完整盘口', (_, p, refreshes) async {
    p.wsDataCome(update(12));
    p.historyCome(update(10));
    expect(p.synchronizedDepth, isNull);
    expect(p.bufferedMessageCount, 1);
    expect(refreshes.length, 1);
    p.historyCome(update(11));
    expect(p.synchronizedDepth!.lastUpdateId, 12);
    p.close();
  });

  bufferTest('快照覆盖所有增量或落在首条范围内均可正确恢复', (_, p, refreshes) async {
    p.wsDataCome(update(13, first: 11));
    p.historyCome(update(11));
    expect(p.synchronizedDepth!.lastUpdateId, 13);
    p.changeSymbol('B');
    p.wsDataCome(update(11, symbol: 'B'));
    p.historyCome(update(15, symbol: 'B'));
    expect(p.synchronizedDepth!.lastUpdateId, 15);
    p.wsDataCome(update(16, symbol: 'B'));
    expect(p.synchronizedDepth!.lastUpdateId, 16);
    expect(refreshes, isEmpty);
    p.close();
  });

  bufferTest('等待期间断档保留新批次，旧快照不能跨缺口拼接', (_, p, refreshes) async {
    p.wsDataCome(update(11));
    p.wsDataCome(update(14));
    expect(p.bufferedMessageCount, 1);
    expect(refreshes.length, 1);
    p.historyCome(update(11));
    expect(p.synchronizedDepth, isNull);
    p.historyCome(update(13));
    expect(p.synchronizedDepth!.lastUpdateId, 14);
    p.close();
  });

  bufferTest('已同步后发生断档转入有界等待，补偿后恢复', (_, p, refreshes) async {
    p.historyCome(update(10));
    p.wsDataCome(update(12));
    expect(p.synchronizedDepth, isNull);
    expect(p.bufferedMessageCount, 1);
    expect(refreshes.length, 1);
    p.historyCome(update(11));
    expect(p.synchronizedDepth!.lastUpdateId, 12);
    p.close();
  });

  bufferTest('其他交易对迟到消息不会清空当前缓存', (_, p, refreshes) async {
    p.wsDataCome(update(11));
    p.wsDataCome(update(100, symbol: 'B'));
    expect(p.bufferedMessageCount, 1);
    p.historyCome(update(100, symbol: 'B'));
    expect(p.synchronizedDepth, isNull);
    expect(refreshes, isEmpty);
  });

  bufferTest('切币或停止后取消等待计时器并清除序号下限', (tester, p, refreshes) async {
    p.wsDataCome(update(100, levels: 5));
    p.changeSymbol('B');
    p.wsDataCome(update(2, symbol: 'B'));
    p.historyCome(update(1, symbol: 'B'));
    expect(p.synchronizedDepth!.lastUpdateId, 2);
    p.changeSymbol(null);
    await tester.pump(const Duration(seconds: 11));
    expect(p.bufferedMessageCount, 0);
    expect(refreshes.length, 1);
    expect(p.synchronizedDepth, isNull);
  });

  bufferTest('关闭后超时与迟到消息均不触发重同步', (tester, p, refreshes) async {
    p.wsDataCome(update(11));
    p.close();
    p.wsDataCome(update(12));
    p.historyCome(update(11));
    await tester.pump(const Duration(seconds: 11));
    expect(p.bufferedMessageCount, 0);
    expect(p.synchronizedDepth, isNull);
    expect(refreshes, isEmpty);
  });

  bufferTest('股票全量推送不进入增量缓存规则', (_, p, refreshes) async {
    p.wsDataCome(update(20, levels: 5));
    p.historyCome(update(10));
    expect(p.bufferedMessageCount, 0);
    expect(p.synchronizedDepth!.lastUpdateId, 20);
    expect(refreshes, isEmpty);
    p.close();
  }, isStock: true);

  bufferTest('持续一万条增量，缓存计数始终不突破上限', (_, p, refreshes) async {
    for (var id = 1; id <= 10000; id++) {
      p.wsDataCome(update(id));
      expect(p.bufferedMessageCount, lessThanOrEqualTo(2));
      expect(p.bufferedLevelCount, lessThanOrEqualTo(4));
    }
    expect(refreshes, isNotEmpty);
  });

  bufferTest('没有 WS 时快照直接建立序号，成功后不会再触发等待超时', (tester, p, refreshes) async {
    p.historyCome(update(10, levels: 0));
    p.wsDataCome(update(11, levels: 0));
    expect(p.synchronizedDepth!.lastUpdateId, 11);
    await tester.pump();
    await tester.pump(const Duration(seconds: 11));
    expect(refreshes, isEmpty);
    expect(p.bufferedMessageCount, 0);
  });

  testWidgets('缓存溢出与请求调度联动，废弃在途旧快照并用新快照恢复', (tester) async {
    final requests = <Completer<MSX_DepthModel?>>[];
    late MSXDepthProducer producer;
    MSX_DepthModel? restored;
    final loader = MSXDepthSnapshotLoader<MSX_DepthModel>(
      load: () {
        final request = Completer<MSX_DepthModel?>();
        requests.add(request);
        return request.future;
      },
      onData: (depth) {
        producer.historyCome(depth);
        restored = producer.synchronizedDepth;
        // 数据同步验证完成即关闭，避免单测调用实际 worker 计算。
        producer.close();
      },
      onError: (_) => fail('不应产生请求错误'),
    );
    producer = MSXDepthProducer(
      needFormatted: false,
      maxBufferedMessages: 2,
      onSnapshotRequired: loader.refresh,
    )..changeSymbol('A');
    try {
      loader.start();
      producer.wsDataCome(update(11));
      producer.wsDataCome(update(12));
      producer.wsDataCome(update(13));
      requests.first.complete(update(10));
      await tester.pump();
      expect(restored, isNull);
      expect(requests.length, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(requests.length, 2);
      producer.wsDataCome(update(14));
      requests.last.complete(update(13));
      await tester.pump();
      expect(restored!.lastUpdateId, 14);
      expect(restored!.bids, {'1': '14'});
      expect(producer.bufferedMessageCount, 0);
    } finally {
      loader.stop();
      producer.close();
      await tester.pump();
      await tester.pump(const Duration(seconds: 11));
    }
  });

  test('非法缓存容量或等待时间拒绝创建', () {
    expect(() => MSXDepthProducer(needFormatted: false, maxBufferedMessages: 0),
        throwsArgumentError);
    expect(() => MSXDepthProducer(needFormatted: false, maxBufferedLevels: 0),
        throwsArgumentError);
    expect(
        () => MSXDepthProducer(
            needFormatted: false, snapshotWaitTimeout: Duration.zero),
        throwsArgumentError);
  });
}
