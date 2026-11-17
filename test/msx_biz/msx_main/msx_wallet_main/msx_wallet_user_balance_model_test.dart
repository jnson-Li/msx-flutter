import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

MSXWalletUserBalanceModel _model({
  String? coinName = 'aapl',
  String? coinDisplayName,
  String? costPrice,
  String? profit,
  String? coinLogo = 'old.png',
  String? coinFullName = 'Apple Old',
  String? coinId = '1',
  int? coinPrecision = 4,
}) {
  return MSXWalletUserBalanceModel(
    coinName: coinName,
    coinDisplayName: coinDisplayName,
    costPrice: costPrice,
    profit: profit,
    coinLogo: coinLogo,
    coinFullName: coinFullName,
    coinId: coinId,
    coinPrecision: coinPrecision,
    coinAvailableAmount: '10.5',
    coinTotal: '12.5',
    coinConvertAmount: '1234.50',
    coinConvert: '1.1',
    frozenAmount: '2',
    freeze: '0.5',
  )
    ..isOffLine = false
    ..coinAvailableConvertAmount = '999.9';
}

void main() {
  group('displayTitle', () {
    test('优先使用去空格后的展示名', () {
      expect(_model(coinDisplayName: '  AAPL  ').displayTitle, 'AAPL');
    });

    test('展示名为空或仅空白时回退到大写币种名', () {
      expect(_model(coinDisplayName: '').displayTitle, 'AAPL');
      expect(_model(coinDisplayName: '   ').displayTitle, 'AAPL');
      expect(_model().displayTitle, 'AAPL');
    });

    test('币种名也缺失时显示占位符', () {
      expect(_model(coinName: null).displayTitle, '--');
    });
  });

  group('hasCostPrice', () {
    test('合法十进制成本价启用持仓信息', () {
      expect(_model(costPrice: '12.34').hasCostPrice, isTrue);
    });

    test('零成本也需要展示，不能当成缺失', () {
      expect(_model(costPrice: '0').hasCostPrice, isTrue);
      expect(_model(costPrice: '0.00').hasCostPrice, isTrue);
    });

    test('缺失、空串、空白和非法字符串都视为没有成本价', () {
      expect(_model().hasCostPrice, isFalse);
      expect(_model(costPrice: '').hasCostPrice, isFalse);
      expect(_model(costPrice: ' ').hasCostPrice, isFalse);
      expect(_model(costPrice: 'abc').hasCostPrice, isFalse);
      expect(_model(costPrice: 'NaN').hasCostPrice, isFalse);
    });
  });

  group('withHolding', () {
    test('只合并服务端最新的成本价和盈亏，余额等字段保持当前快照', () {
      final current = _model(costPrice: '10', profit: '1');
      final fresh = _model(
        costPrice: '20.50',
        profit: '-3.25',
        coinLogo: 'fresh.png',
        coinId: '99',
      );

      final merged = current.withHolding(fresh);

      expect(merged.costPrice, '20.50');
      expect(merged.profit, '-3.25');
      // 其余字段来自当前快照，不被 fresh 覆盖。
      expect(merged.coinLogo, 'old.png');
      expect(merged.coinId, '1');
      expect(merged.coinAvailableAmount, '10.5');
      expect(merged.coinTotal, '12.5');
      expect(merged.coinConvertAmount, '1234.50');
      expect(merged.coinConvert, '1.1');
      expect(merged.frozenAmount, '2');
      expect(merged.freeze, '0.5');
      expect(merged.coinAvailableConvertAmount, '999.9');
      expect(merged.isOffLine, isFalse);
    });

    test('服务端已清除成本价时，合并后也变为空，不保留旧值', () {
      final merged = _model(costPrice: '10', profit: '1')
          .withHolding(_model(costPrice: null, profit: null));

      expect(merged.costPrice, isNull);
      expect(merged.profit, isNull);
      expect(merged.hasCostPrice, isFalse);
    });

    test('返回新对象，不修改原对象', () {
      final current = _model(costPrice: '10');

      final merged = current.withHolding(_model(costPrice: '20'));

      expect(identical(merged, current), isFalse);
      expect(current.costPrice, '10');
    });
  });

  group('withCurrencyConfig', () {
    test('配置补齐展示名、logo、全称、ID 和精度，余额与成本保持不变', () {
      final merged = _model(costPrice: '10', profit: '1').withCurrencyConfig(
        MSXCurrencyConfig(
          displayName: ' AAPL/USDT ',
          logo: ' new.png ',
          fullName: 'Apple Inc.',
          id: 77,
          maxPrecision: 6,
          isListing: 1,
        ),
      );

      expect(merged.coinDisplayName, 'AAPL/USDT');
      expect(merged.coinLogo, 'new.png');
      expect(merged.coinFullName, 'Apple Inc.');
      expect(merged.coinId, '77');
      expect(merged.coinPrecision, 6);
      expect(merged.isOffLine, isFalse);
      expect(merged.costPrice, '10');
      expect(merged.profit, '1');
      expect(merged.coinAvailableAmount, '10.5');
      expect(merged.coinTotal, '12.5');
      expect(merged.coinConvertAmount, '1234.50');
      expect(merged.coinAvailableConvertAmount, '999.9');
    });

    test('配置字段缺失、为空或仅空白时保留原值', () {
      final merged = _model(coinDisplayName: 'KEEP').withCurrencyConfig(
        MSXCurrencyConfig(displayName: '  ', logo: ''),
      );

      expect(merged.coinDisplayName, 'KEEP');
      expect(merged.coinLogo, 'old.png');
      expect(merged.coinFullName, 'Apple Old');
      expect(merged.coinId, '1');
      expect(merged.coinPrecision, 4);
    });

    test('isListing 为 0 标记下架，非 0 标记上架', () {
      expect(
        _model().withCurrencyConfig(MSXCurrencyConfig(isListing: 0)).isOffLine,
        isTrue,
      );
      expect(
        _model().withCurrencyConfig(MSXCurrencyConfig(isListing: 1)).isOffLine,
        isFalse,
      );
    });

    test('配置没有给出上架状态时保留原下架状态', () {
      final offline = _model()..isOffLine = true;

      expect(
        offline.withCurrencyConfig(MSXCurrencyConfig()).isOffLine,
        isTrue,
      );
    });

    test('返回新对象，不修改原对象', () {
      final current = _model();

      final merged = current.withCurrencyConfig(
        MSXCurrencyConfig(logo: 'new.png'),
      );

      expect(identical(merged, current), isFalse);
      expect(current.coinLogo, 'old.png');
    });
  });
}
