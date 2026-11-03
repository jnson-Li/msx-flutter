import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_widgets/msx_order_book_ratio.dart';
import 'package:rational/rational.dart';

void main() {
  // 使用真实合并/格式化入口，隔离网络和 worker；测试原始字符串到占比的完整数据边界。
  Future<MSXDepthComputeResp> compute(MSX_DepthModel data) async =>
      (await MSXDepthProducer.computeDepthData(MSXDepthComputeMessage(
        data: data,
        mGroupingSeparator: ',',
        mDecimalSeparator: '.',
        askLevel: 20,
        bidLevel: 20,
        isChineseLang: false,
        isChineseSimple: false,
        pricePrecision: 2,
        amountPrecision: 8,
        depthStep: '1',
        needFormatted: true,
      )))!;

  test('HTTP 快照与 WS 合并均保留超长原始数量，百分比不越过舍入边界', () async {
    for (final viaWs in [false, true]) {
      final snapshot = MSX_DepthModel(
        symbol: 'AAPL_USDT',
        bids: {'99.2': '0.1', '99.1': '0.044999999999999999999999'},
        asks: {'100.1': '0.5', '100.2': '0.355000000000000000000001'},
      );
      final data = viaWs
          ? MSX_DepthModel(bids: {}, asks: {}).combine(snapshot)
          : snapshot;
      final result = await compute(data);
      final buy = result.bidFormattedLists!.single;
      final sell = result.askFormattedList!.single;
      expect(buy.rawAmountDecimal, '0.144999999999999999999999');
      expect(sell.rawAmountDecimal, '0.855000000000000000000001');
      final rate = orderBookBidRatio(
        result.bidFormattedLists!.map((e) => e.rawAmountDecimal),
        result.askFormattedList!.map((e) => e.rawAmountDecimal),
      )!;
      expect(orderBookPercentText(rate), '14%');
      expect(orderBookPercentText(Rational.one - rate), '86%');
    }
  });

  test('不同档位的精确累计独立重置，既有数量展示字段仍保持兼容', () async {
    final result = await compute(MSX_DepthModel(
      bids: {'99': '0.1', '98': '0.2'},
      asks: {'101': '0.3', '102': '0.4'},
    ));
    expect(result.bidFormattedLists!.map((e) => e.rawAmountDecimal),
        ['0.1', '0.2']);
    expect(result.askFormattedList!.map((e) => e.rawAmountDecimal),
        ['0.3', '0.4']);
    expect(result.bidLists.map((e) => e.amount), [0.1, 0.2]);
  });

  test('WS 极小正数量不被当作撤单，真实零数量仍删除档位', () async {
    final tiny = '0.${'0' * 399}1';
    final triple = '0.${'0' * 399}3';
    final data = MSX_DepthModel(bids: {}, asks: {}).combine(MSX_DepthModel(
      bids: {'99': tiny},
      asks: {'101': triple},
    ));
    expect(data.bids['99'], tiny);
    final result = await compute(data);
    expect(
        orderBookBidRatio(
          result.bidFormattedLists!.map((e) => e.rawAmountDecimal),
          result.askFormattedList!.map((e) => e.rawAmountDecimal),
        ),
        Rational.parse('0.25'));
    data.combine(MSX_DepthModel(bids: {'99': '0'}, asks: {'101': '0'}));
    expect(data.bids, isEmpty);
    expect(data.asks, isEmpty);
  });
}
