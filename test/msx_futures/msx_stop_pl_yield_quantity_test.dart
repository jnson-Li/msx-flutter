import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_type_dialog.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_stop_pl_math.dart';

void main() {
  test('yield from restored trigger price uses the restored position quantity',
      () {
    final beforeQuantityRestore = MSXFuturesStopPLMath(
      type: MSXStopPLType.yield,
      isUBased: true,
      isLong: true,
      orderPrice: 100.decimal,
      zhang: 0.decimal,
      par: 1.decimal,
      lever: 10.decimal,
    );
    final afterQuantityRestore = MSXFuturesStopPLMath(
      type: MSXStopPLType.yield,
      isUBased: true,
      isLong: true,
      orderPrice: 100.decimal,
      zhang: 1.decimal,
      par: 1.decimal,
      lever: 10.decimal,
    );

    expect(
      beforeQuantityRestore.mathTypeValue(triggerPrice: 110.decimal),
      0.decimal,
    );
    expect(
      afterQuantityRestore.mathTypeValue(triggerPrice: 110.decimal),
      100.decimal,
    );
  });
}
