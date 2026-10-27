import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';

void main() {
  group('shouldEnableCancelAllEntrust', () {
    test('keeps the action enabled with orders when other symbols are hidden',
        () {
      expect(
        shouldEnableCancelAllEntrust(
          hasOrders: true,
          hideOtherSymbols: true,
        ),
        isTrue,
      );
    });

    test('keeps the action enabled with orders when all symbols are visible',
        () {
      expect(
        shouldEnableCancelAllEntrust(
          hasOrders: true,
          hideOtherSymbols: false,
        ),
        isTrue,
      );
    });

    test('hides the action when there are no orders', () {
      expect(
        shouldEnableCancelAllEntrust(
          hasOrders: false,
          hideOtherSymbols: true,
        ),
        isFalse,
      );
    });
  });
}
