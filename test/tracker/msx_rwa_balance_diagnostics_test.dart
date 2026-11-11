import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_rwa_balance_diagnostics.dart';

void main() {
  const path = '/ex/future-u/user/rwa/balance/detail';

  test('只采集精确匹配的 RWA 余额详情，不扩大普通合约或其他接口范围', () {
    for (final url in [
      '/ex/future-u/user/balance/detail',
      '$path/extra',
      '${path}extra',
      '/login',
    ]) {
      expect(msxRwaBalanceDiagnosticResponse(url, {'code': 200}), isNull);
    }
    expect(msxRwaBalanceDiagnosticResponse(path, null), isNull);
  });

  test('保留余额所有模型字段的原始精度，递归排除身份、凭证与自由文本', () {
    expect(
      msxRwaBalanceDiagnosticResponse(
          'https://fixture.invalid$path?coin=USDT', {
        'code': 200,
        'token': 'synthetic-secret',
        'msg': 'synthetic-message',
        'data': {
          'coin': 'USDT',
          'availableBalance': '123.123456789012345678',
          'walletBalance': '0.000000000000000001',
          'isolatedMargin': '0',
          'crossedMargin': '-1.25',
          'openOrderMarginFrozen': '2.00',
          'bonus': '0.58',
          'coupon': '10',
          'uid': 'synthetic-uid',
          'accountId': 'synthetic-account',
          'email': 'synthetic@example.invalid',
        },
      }),
      {
        'code': 200,
        'data': {
          'coin': 'USDT',
          'availableBalance': '123.123456789012345678',
          'walletBalance': '0.000000000000000001',
          'isolatedMargin': '0',
          'crossedMargin': '-1.25',
          'openOrderMarginFrozen': '2.00',
          'bonus': '0.58',
          'coupon': '10',
        },
      },
    );
  });

  test('业务失败、空对象和异常结构可辨识，错误自由文本不落盘', () {
    expect(
        msxRwaBalanceDiagnosticResponse(path, {
          'code': 400,
          'msgInfo': {
            'code': 'contract_not_open',
            'args': ['synthetic-private'],
          },
          'data': null,
          'success': false,
        }),
        {
          'code': 400,
          'msgInfo': {'code': 'contract_not_open'},
          'data': {'bodyType': 'Null'},
          'success': false,
        });
    expect(msxRwaBalanceDiagnosticResponse(path, {}), isEmpty);
    expect(msxRwaBalanceDiagnosticResponse(path, 'synthetic-private'),
        {'bodyType': 'String'});
  });

  test('非法金额、币种和类型不会进入投影', () {
    expect(
        msxRwaBalanceDiagnosticResponse(path, {
          'walletBalance': 'NaN',
          'availableBalance': double.infinity,
          'bonus': '1e3',
          'coupon': '9' * 25,
          'coin': 'synthetic@example.invalid',
          'success': 'true',
        }),
        isEmpty);
  });

  test('异常深度和宽度响应显式截断', () {
    Object nested = {'walletBalance': '1'};
    for (var i = 0; i < 6; i++) {
      nested = {'data': nested};
    }
    var result = msxRwaBalanceDiagnosticResponse(path, nested) as Map;
    for (var i = 0; i < 6; i++) {
      result = result['data'] as Map;
    }
    expect(result, {'truncated': true});
    Object wide = {'walletBalance': '1'};
    for (var i = 0; i < 4; i++) {
      wide = {'data': wide, 'result': wide, 'msgInfo': wide};
    }
    final projected = msxRwaBalanceDiagnosticResponse(path, wide) as Map;
    expect(projected['msgInfo'], {'truncated': true});
  });
}
