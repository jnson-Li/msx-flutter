import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_information_contract_type.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  group('合约信息合约类型筛选', () {
    test('RWA 固定展示币本位且不提供类型切换', () {
      expect(
        shouldShowFuturesInfoContractTypeSelector(
          MSXKlineMarketType.rwaFutures,
        ),
        isFalse,
      );
      expect(
        futuresInfoContractTypeIndex(MSXKlineMarketType.rwaFutures),
        1,
      );
    });

    test('普通 U 本位和币本位仍可切换类型', () {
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
  });
}
