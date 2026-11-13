import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_stocks/msx_api/msx_stock_trade_repository.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

void main() {
  final repository = MSXbitStockTradeRepository();

  test('委托筛选页签映射到全部、成交和默认类型', () {
    expect(repository.getScreenType(tabIndex: 1), MSXSpotTradeScreenType.all);
    expect(repository.getScreenType(tabIndex: 2), MSXSpotTradeScreenType.deal);
    expect(repository.getScreenType(tabIndex: 0), MSXSpotTradeScreenType.other);
    expect(repository.getScreenType(), MSXSpotTradeScreenType.other);
  });

  test('价差表按代码区分并在价格达到上界时切换档位', () {
    final regular = MSXStockStateModel.fromJson({'spreadTableCode': '01'});
    final alternate = MSXStockStateModel.fromJson({'spreadTableCode': '04'});
    expect(repository.getTickerSize(input: '0.249', symbolState: regular),
        '0.001');
    expect(
      repository.getTickerSize(
          input: '0.249999999999999999', symbolState: regular),
      '0.001',
    );
    expect(
        repository.getTickerSize(input: '0.25', symbolState: regular), '0.005');
    expect(repository.getTickerSize(input: '0.25', symbolState: alternate),
        '0.001');
    expect(
        repository.getTickerSize(input: '5', symbolState: alternate), '0.005');
    expect(
        repository.getTickerSize(input: '9995', symbolState: regular), isNull);
    expect(repository.getTickerSize(input: '9999', symbolState: alternate),
        isNull);
    expect(repository.getTickerSize(input: 'invalid', symbolState: regular),
        isNull);
    expect(repository.getTickerSize(input: '5'), isNull);
    expect(
      repository.getTickerSize(
        input: '5',
        symbolState:
            MSXStockStateModel.fromJson({'spreadTableCode': 'unknown'}),
      ),
      isNull,
    );
  });

  test('价格校验区分整步进、非整步进和低于最小步进', () {
    expect(repository.tickerSizeConform(input: '0.255', tickerSize: '0.005'),
        isTrue);
    expect(repository.tickerSizeConform(input: '0.256', tickerSize: '0.005'),
        isFalse);
    expect(repository.tickerSizeConform(input: '0.001', tickerSize: '0.005'),
        isFalse);
    expect(
        repository.tickerSizeConform(input: '', tickerSize: '0.005'), isTrue);
    expect(
        repository.tickerSizeConform(input: '0.256', tickerSize: null), isTrue);
  });

  test('盘口回填按有效步进向下对齐，无价差表时保留原始输入', () {
    final state = MSXStockStateModel.fromJson({'spreadTableCode': '01'});
    expect(repository.autoAdjustPrice(input: '0.257', symbolState: state),
        '0.255');
    expect(
      repository.autoAdjustPrice(
          input: '0.249999999999999999', symbolState: state),
      '0.249',
    );
    expect(repository.autoAdjustPrice(input: '0.255', symbolState: state),
        '0.255');
    expect(repository.autoAdjustPrice(input: '50.079', symbolState: state),
        '50.05');
    expect(repository.autoAdjustPrice(input: '50.0790'), '50.0790');
    expect(repository.autoAdjustPrice(input: '', symbolState: state), '');
  });
}
