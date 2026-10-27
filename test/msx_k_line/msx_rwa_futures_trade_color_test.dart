import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_apis/msx_k_line/msx_trade_repository.dart';

void main() {
  test('RWA futures colors buy aggressor up and sell aggressor down', () {
    final buy = MSXFuturesTrade(type: 'BID').toTradeRecordModel(rwa: true);
    final sell = MSXFuturesTrade(type: 'ASK').toTradeRecordModel(rwa: true);

    // 列表里 isBuy 为 true 才画跌色。
    expect(buy.isBuy, isFalse);
    expect(sell.isBuy, isTrue);
  });

  test('regular futures keeps the existing trade color flag', () {
    final buy = MSXFuturesTrade(type: 'BID').toTradeRecordModel();
    final sell = MSXFuturesTrade(type: 'ASK').toTradeRecordModel();

    expect(buy.isBuy, isFalse);
    expect(sell.isBuy, isTrue);
  });
}
