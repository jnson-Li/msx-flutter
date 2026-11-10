import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_coupon_model.dart';

void main() {
  // 券本金保留十进制字符串，整数 ID 与时间同时兼容协议字符串。
  for (final stringify in [false, true]) {
    test('体验金券完整解析，整数字段字符串化=$stringify', () {
      final expected = <String, dynamic>{
        'welfareId': 7,
        'symbol': 'btc_usdt',
        'coin': 'usdt',
        'type': 'FUTURE_EXPERIENCE',
        'startTime': 1700000000000,
        'endTime': 1700000010000,
        'leverage': 20,
        'amount': '9007199254740993.000000000000000001',
        'positionType': 'ISOLATED',
        'contractType': 'PERPETUAL',
      };
      final json = Map<String, dynamic>.from(expected);
      if (stringify) {
        for (final key in ['welfareId', 'startTime', 'endTime', 'leverage']) {
          json[key] = '${json[key]}';
        }
      }
      final model = MSXFuturesCouponModel.fromJson(json);
      expect(model.amount, expected['amount']);
      expect(model.toMap(), expected);
    });
  }
  test('非法整数字段回退零，缺失金额及合约类型保持空值', () {
    final model = MSXFuturesCouponModel.fromJson({
      'welfareId': 'bad',
      'startTime': '',
      'endTime': null,
      'leverage': true,
    });
    expect(model.toMap(), {
      'welfareId': 0,
      'symbol': '',
      'coin': '',
      'type': '',
      'startTime': 0,
      'endTime': 0,
      'leverage': 0,
      'amount': '',
      'positionType': '',
      'contractType': '',
    });
  });
  test('可用币对按顺序转大写展示，不改变协议币对和合约类型', () {
    final symbols = [
      {'symbol': 'btc_usdt', 'contractType': 'PERPETUAL'},
      {'symbol': 'eth_usdt', 'contractType': 'CURRENT_QUARTER'},
    ];
    final model = MSXFuturesCouponModel.fromJson({'symbols': symbols});
    expect(model.getSymbolsStr, 'BTCUSDT, ETHUSDT');
    expect(model.symbols!.map((e) => e.toJson()), symbols);
    expect(MSXFuturesCouponModel.fromJson({}).getSymbolsStr, isNull);
    expect(MSXFuturesCouponModel.fromJson({'symbols': []}).getSymbolsStr, '');
  });
  test('体验金配置保留极小金额和未知默认值', () {
    final json = {'coin': 'usdt', 'amount': '0.000000000000000001'};
    expect(MSXFuturesBounsConfigModel.fromMap(json).toMap(), json);
    expect(MSXFuturesBounsConfigModel.fromMap({}).toMap(),
        {'coin': '', 'amount': ''});
    expect(MSXCouponSymbols.fromJson({}).toJson(),
        {'symbol': null, 'contractType': null});
  });
}
