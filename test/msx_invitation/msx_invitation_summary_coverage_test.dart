import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';

void main() {
  // 汇总金额来自协议字符串，累计返佣、返现和交易量需分别保留。
  for (final amount in [
    '0',
    '1.2300',
    '0.000000000000000001',
    '9007199254740993.000000000000000001'
  ]) {
    test('邀请汇总金额 $amount 往返不舍入', () {
      final json = <String, dynamic>{
        'rebateAmount': amount,
        'rebateBackAmount': '0.000000000000000058',
        'tradeUserNum': 0,
        'inviteesNum': 7,
      };
      final summary = MSXDataSummary.fromJson(json);
      expect(summary.rebateAmount, amount);
      expect(summary.rebateBackAmount, '0.000000000000000058');
      expect(summary.tradeUserNum, 0);
      expect(summary.inviteesNum, 7);
      expect(summary.toJson(), json);
      final tradeJson = <String, dynamic>{
        'applyChannelTradeLimit': '10000.0001',
        'inviteesTradeAmount': amount,
      };
      final trade = MSXTradeSummary.fromJson(tradeJson);
      expect(trade.inviteesTradeAmount, amount);
      expect(trade.toJson(), tradeJson);
    });
  }
  test('汇总缺失数据不伪造零金额或零人数', () {
    expect(MSXDataSummary.fromJson({}).toJson().values, everyElement(isNull));
    expect(MSXTradeSummary.fromJson({}).toJson().values, everyElement(isNull));
  });
}
