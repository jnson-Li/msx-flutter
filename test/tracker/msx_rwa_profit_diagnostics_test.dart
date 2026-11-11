import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_rwa_profit_diagnostics.dart';

void main() {
  const path = '/ex/future-u/trade/rwa/entrust/profit-list';

  test('只投影精确匹配接口，其他路径及空响应不采集', () {
    for (final url in ['/login', '$path/extra', '${path}extra']) {
      expect(msxRwaProfitListDiagnosticResponse(url, {'rc': 0}), isNull);
    }
    expect(msxRwaProfitListDiagnosticResponse(path, null), isNull);
    expect(
      msxRwaProfitListDiagnosticResponse(
          'https://fixture.invalid$path?page=1', {
        'rc': 0,
        'token': 'fixture-secret',
      }),
      {'rc': 0},
    );
  });

  test('保留排查字段原始精度，逐层排除账号、凭证和未允许字段', () {
    expect(
        msxRwaProfitListDiagnosticResponse(path, {
          'returnCode': 0,
          'token': 'fixture-token',
          'result': {
            'items': [
              {
                'symbol': 'AAPL',
                'price': '350.123456789012345678',
                'origQty': '1000.001',
                'leverage': '20',
                'success': true,
                'closePosition': false,
                'uid': 'fixture-uid',
                'email': 'fixture@example.invalid',
                'password': 'fixture-password',
                'unknown': 'fixture-unknown',
              },
            ],
          },
        }),
        {
          'returnCode': 0,
          'result': {
            'items': {
              'count': 1,
              'rows': [
                {
                  'symbol': 'AAPL',
                  'price': '350.123456789012345678',
                  'origQty': '1000.001',
                  'leverage': '20',
                  'success': true,
                  'closePosition': false,
                },
              ],
            },
          },
        });
  });

  test('非法数值、代码和类型不进入投影', () {
    expect(
        msxRwaProfitListDiagnosticResponse(path, {
          'price': 'NaN',
          'stopPrice': double.infinity,
          'origQty': '1e3',
          'leverage': '9' * 25,
          'symbol': 'fixture@example.invalid',
          'state': 'x' * 49,
          'success': 'true',
          'closePosition': 1,
        }),
        isEmpty);
  });

  // 预算以可见的截断标记呈现，避免响应体放大诊断事件。
  test('列表最多 20 条，保留原始条数和截断标记', () {
    final result = msxRwaProfitListDiagnosticResponse(path, {
      'items': List.generate(21, (i) => {'price': '$i'}),
    }) as Map;
    final items = result['items'] as Map;
    expect(items['count'], 21);
    expect(items['truncated'], isTrue);
    expect(items['rows'], hasLength(20));
    expect((items['rows'] as List).last, {'price': '19'});
  });

  test('嵌套超过深度预算时截断', () {
    Object value = {'price': '1'};
    for (var i = 0; i < 6; i++) {
      value = {'data': value};
    }
    var result = msxRwaProfitListDiagnosticResponse(path, value) as Map;
    for (var i = 0; i < 6; i++) {
      result = result['data'] as Map;
    }
    expect(result, {'truncated': true});
  });

  test('宽响应超过节点预算时也停止投影', () {
    final result = msxRwaProfitListDiagnosticResponse(path, {
      'items': List.generate(
          20,
          (_) => {
                'items': List.generate(20, (_) => {'price': '1'}),
              }),
    });
    final rows = ((result as Map)['items'] as Map)['rows'] as List;
    expect(rows.last, {'truncated': true});
  });
}
