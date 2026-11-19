import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

class _Listener implements MSXDepthListener {
  final formatted = <String>[];
  List<MSXDepthItemModel>? lastBuy;
  List<MSXDepthItemModel>? lastSell;

  @override
  void didReceiveDepthData(
      {required String symbol,
      required List<MSXDepthItem> asks,
      required List<MSXDepthItem> bids}) {}

  @override
  void didReceiveFormattedDepthData(String symbol, List<MSXDepthItemModel> buy,
      List<MSXDepthItemModel> sell) {
    formatted.add(symbol);
    lastBuy = buy;
    lastSell = sell;
  }
}

/// 无盘口 RWA 合约的快照：接口返回 HTTP 200，但 s/u/b/a 全是 null。
MSXFuturesDepth _emptyFuturesSnapshot() => MSXFuturesDepth.fromJson({
      't': null,
      's': null,
      'u': null,
      'b': null,
      'a': null,
    });

void main() {
  group('无盘口快照', () {
    test('接口未带交易对时，用请求的交易对补齐，避免被当成其他交易对丢弃', () {
      final model = MSX_DepthModel.fromFuturesDepth(_emptyFuturesSnapshot(),
          fallbackSymbol: 'nem_usdt');

      expect(model.symbol, 'nem_usdt');
      expect(model.bids, isEmpty);
      expect(model.asks, isEmpty);
    });

    test('接口带了交易对时，以接口为准，不被兜底值覆盖', () {
      final snapshot = MSXFuturesDepth(
          symbol: 'btc_usdt', lastUpdateId: 7, bids: {'1': '2'}, asks: {});

      final model =
          MSX_DepthModel.fromFuturesDepth(snapshot, fallbackSymbol: 'nem_usdt');

      expect(model.symbol, 'btc_usdt');
      expect(model.lastUpdateId, 7);
    });

    testWidgets('空快照也要发布空盘口，K 线页据此结束骨架并显示 --', (tester) async {
      final listener = _Listener();
      final producer = MSXDepthProducer(needFormatted: true)
        ..delegate = listener
        ..changeSymbol('nem_usdt');
      try {
        producer.historyCome(MSX_DepthModel.fromFuturesDepth(
            _emptyFuturesSnapshot(),
            fallbackSymbol: 'nem_usdt'));
        await tester.pump();

        expect(listener.formatted, ['nem_usdt']);
        expect(listener.lastBuy, isEmpty);
        expect(listener.lastSell, isEmpty);
      } finally {
        producer.close();
        await tester.pump(const Duration(seconds: 11));
      }
    });

    testWidgets('回归：缺少交易对的空快照会被丢弃，盘口永远收不到回调', (tester) async {
      final listener = _Listener();
      final producer = MSXDepthProducer(needFormatted: true)
        ..delegate = listener
        ..changeSymbol('nem_usdt');
      try {
        // 不传兜底交易对，等价于修复前的行为。
        producer.historyCome(
            MSX_DepthModel.fromFuturesDepth(_emptyFuturesSnapshot()));
        await tester.pump();

        expect(listener.formatted, isEmpty);
        expect(producer.synchronizedDepth, isNull);
      } finally {
        producer.close();
        await tester.pump(const Duration(seconds: 11));
      }
    });
  });
}
