// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1250.567', () {
    final res = MSXNumberUtils.formatPriceAmount('1250.567');
    expect(res, "1,250.56");
  });
  test('85.1234', () {
    final res = MSXNumberUtils.formatPriceAmount('85.1234');
    expect(res, "85.12");
  });
  test('6.78901', () {
    final res = MSXNumberUtils.formatPriceAmount('6.78901');
    expect(res, "6.78");
  });

  test('0.56789', () {
    final res = MSXNumberUtils.formatPriceAmount('0.56789');
    expect(res, "0.5678");
  });
  test('0.087654', () {
    final res = MSXNumberUtils.formatPriceAmount('0.087654');
    expect(res, "0.08765");
  });
  test('0.0054321', () {
    final res = MSXNumberUtils.formatPriceAmount('0.0054321');
    expect(res, "0.005432");
  });

  test('0.0000051356', () {
    final res = MSXNumberUtils.formatPriceAmount('0.0000051356');
    expect(res, "0.0₅51");
  });
  test('0.0000000114', () {
    final res = MSXNumberUtils.formatPriceAmount('0.0000000114');
    expect(res, "0.0₇11");
  });

  test('0.0000000000000000001234', () {
    final res = MSXNumberUtils.formatPriceAmount('0.0000000000000000001234');
    expect(res, "0.0₁₈12");
  });

  test('0', () {
    final res = MSXNumberUtils.formatPriceAmount('0');
    expect(res, "0.00");
  });

  test('0.999999', () {
    final res = MSXNumberUtils.formatPriceAmount('0.999999');
    expect(res, "0.9999");
  });
  test('0.0000999', () {
    final res = MSXNumberUtils.formatPriceAmount('0.0000999');
    expect(res, "0.0₄99");
  });
  test('12.30', () {
    final res = MSXNumberUtils.formatPriceAmount('12.30');
    expect(res, "12.30");
  });
}
