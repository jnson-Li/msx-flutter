import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_information_contract_type.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  group('合约信息合约类型筛选', () {
    test('RWA 固定展示 U 本位且不提供类型切换', () {
      expect(
        shouldShowFuturesInfoContractTypeSelector(
          MSXKlineMarketType.rwaFutures,
        ),
        isFalse,
      );
      expect(
        futuresInfoContractTypeIndex(MSXKlineMarketType.rwaFutures),
        0,
      );
    });

    test('旧币本位数据保留原市场标题，不自动改为 U 本位', () {
      expect(
        shouldShowFuturesInfoContractTypeSelector(MSXKlineMarketType.uType),
        isTrue,
      );
      expect(
        futuresInfoContractTypeIndex(MSXKlineMarketType.uType),
        0,
      );
      expect(
        shouldShowFuturesInfoContractTypeSelector(MSXKlineMarketType.cType),
        isTrue,
      );
      expect(
        futuresInfoContractTypeIndex(MSXKlineMarketType.cType),
        1,
      );
    });
    test('普通和模拟合约选项只包含对应的 U 本位，RWA 无切换入口', () {
      for (final market in MSXKlineMarketType.values) {
        final choices = futuresInfoSelectableContractTypes(market);
        expect(choices.any((type) => type.isCoinMode), isFalse);
        expect(choices, market == MSXKlineMarketType.rwaFutures
            ? isEmpty
            : equals([market.isDemoFutures()
                ? MSXKlineMarketType.simUType : MSXKlineMarketType.uType]));
      }
    });
  });
}
