import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';

class _Listener implements MSXDepthListener {
  final symbols = <String>[];
  final amounts = <double>[];
  int formattedCalls = 0;

  @override
  void didReceiveDepthData(
      {required String symbol,
      required List<MSXDepthItem> asks,
      required List<MSXDepthItem> bids}) {
    symbols.add(symbol);
    if (bids.isNotEmpty) amounts.add(bids.first.amount);
  }

  @override
  void didReceiveFormattedDepthData(String symbol, List<MSXDepthItemModel> buy,
      List<MSXDepthItemModel> sell) {
    formattedCalls++;
  }
}

// 手动控制计算完成时间，观察实际提交数和输入快照；不启动真实 worker 或网络。
class _Computer {
  final messages = <MSXDepthComputeMessage>[];
  final pending = <Completer<MSXDepthComputeResp?>>[];
  int running = 0;
  int peak = 0;

  Future<MSXDepthComputeResp?> call(MSXDepthComputeMessage message) {
    messages.add(message);
    final completer = Completer<MSXDepthComputeResp?>();
    pending.add(completer);
    running++;
    if (running > peak) peak = running;
    return completer.future.whenComplete(() => running--);
  }

  void complete(int index) {
    final message = messages[index];
    final amount = double.parse(message.data.bids.values.first);
    pending[index].complete(MSXDepthComputeResp(
      askList: [],
      bidLists: [
        MSXDepthItem(
            price: 1,
            amount: amount,
            depthAmount: amount,
            type: MSXDepthType.bid,
            amountInQuote: amount,
            depthAmountInQuote: amount)
      ],
      symbol: message.data.symbol,
      maxAskVolume: 0,
      maxBidVolume: amount,
      needFormatted: message.needFormatted,
    ));
  }
}

MSX_DepthModel _depth(int id, {String symbol = 'A'}) => MSX_DepthModel(
      symbol: symbol,
      lastUpdateId: id,
      bids: {'1': '$id'},
      asks: {},
    )..firstUpdateId = id;

void main() {
  void computeTest(
      String name,
      Future<void> Function(
              WidgetTester, MSXDepthProducer, _Computer, _Listener)
          body) {
    testWidgets(name, (tester) async {
      final computer = _Computer();
      final listener = _Listener();
      final producer = MSXDepthProducer(
        needFormatted: true,
        depthComputer: computer.call,
      )..delegate = listener;
      producer.changeSymbol('A');
      try {
        await body(tester, producer, computer, listener);
      } finally {
        producer.close();
        for (final task in computer.pending) {
          if (!task.isCompleted) task.complete(null);
        }
        await tester.pump();
        await tester.pump(const Duration(seconds: 11));
      }
    });
  }

  computeTest('慢任务期间多轮节流只合并一次，下一次使用全部增量后的最新盘口',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    expect(computer.messages.length, 1);
    for (var id = 2; id <= 8; id++) {
      producer.wsDataCome(_depth(id));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(computer.messages.length, 1);
    expect(computer.messages.first.data.bids, {'1': '1'});
    expect(producer.synchronizedDepth!.bids, {'1': '8'});
    computer.complete(0);
    await tester.pump();
    expect(computer.messages.length, 2);
    expect(computer.messages.last.data.bids, {'1': '8'});
    computer.complete(1);
    await tester.pump();
    expect(listener.amounts, [1, 8]);
    expect(listener.formattedCalls, 2);
    expect(computer.peak, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(computer.messages.length, 2);
  });

  computeTest('快任务保留 300ms 节流，历史双入口不重复计算同一版本',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    computer.complete(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(computer.messages.length, 1);
    producer.wsDataCome(_depth(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 299));
    expect(computer.messages.length, 1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(computer.messages.length, 2);
    computer.complete(1);
    await tester.pump();
    expect(listener.amounts, [1, 2]);
  });

  computeTest('新快照也不能绕过运行约束，旧同步版本不回写',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    producer.historyCome(_depth(10));
    await tester.pump();
    expect(computer.messages.length, 1);
    computer.complete(0);
    await tester.pump();
    expect(listener.amounts, isEmpty);
    expect(computer.messages.last.data.lastUpdateId, 10);
    computer.complete(1);
    await tester.pump();
    expect(listener.amounts, [10]);
    expect(computer.peak, 1);
  });

  computeTest('切币时在途任务不回写，最新交易对等待旧任务结束后计算',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    producer.changeSymbol('B');
    producer.historyCome(_depth(20, symbol: 'B'));
    await tester.pump();
    expect(computer.messages.length, 1);
    computer.complete(0);
    await tester.pump();
    expect(listener.symbols, isEmpty);
    expect(computer.messages.last.data.symbol, 'B');
    computer.complete(1);
    await tester.pump();
    expect(listener.symbols, ['B']);
    expect(computer.peak, 1);
  });

  computeTest('档位/步进变化使旧格式失效，重算读取最新配置',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    producer.changeDepthStp('0.1');
    producer.setDepthLevel(5, 7);
    producer.updateOrderbookShowcount(10);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    computer.complete(0);
    await tester.pump();
    expect(listener.amounts, isEmpty);
    expect(computer.messages.last.depthStep, '0.1');
    expect(computer.messages.last.askLevel, 10);
    expect(computer.messages.last.bidLevel, 10);
    computer.complete(1);
    await tester.pump();
    expect(listener.formattedCalls, 1);
  });

  computeTest('计算异常释放运行状态，已合并的新数据仍可计算',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    producer.wsDataCome(_depth(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    computer.pending.first.completeError(StateError('mock failure'));
    await tester.pump();
    expect(computer.messages.length, 2);
    computer.complete(1);
    await tester.pump();
    expect(listener.amounts, [2]);
    expect(computer.peak, 1);
  });

  computeTest('空计算结果不会锁住调度，后续新版本仍能刷新',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    computer.pending.first.complete(null);
    await tester.pump();
    producer.wsDataCome(_depth(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(computer.messages.length, 2);
    computer.complete(1);
    await tester.pump();
    expect(listener.amounts, [2]);
  });

  computeTest('关闭时取消尾部刷新，已提交计算返回也不回调或补派发',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    producer.wsDataCome(_depth(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    producer.close();
    computer.complete(0);
    await tester.pump();
    expect(listener.amounts, isEmpty);
    expect(computer.messages.length, 1);
  });

  computeTest('停止订阅时清理待计算数据，迟到结果不发布',
      (tester, producer, computer, listener) async {
    producer.historyCome(_depth(1));
    await tester.pump();
    producer.wsDataCome(_depth(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    producer.changeSymbol(null);
    computer.complete(0);
    await tester.pump();
    expect(listener.symbols, isEmpty);
    expect(computer.messages.length, 1);
  });
}
