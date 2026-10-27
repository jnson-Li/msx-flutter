import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_overview_mock.dart';

void main() {
  test('signed percent keeps the sign and two decimals', () {
    expect(msxQuotaSignedPercent(-0.07), '-0.07%');
    expect(msxQuotaSignedPercent(1.11), '+1.11%');
    expect(msxQuotaSignedPercent(0), '0.00%');
  });

  test('overview mock covers indices, holdings and four macro series', () {
    expect(msxQuotaIndexMocks, hasLength(3));
    expect(msxQuotaIndexMocks.first.changePercent, isNegative);
    expect(msxQuotaHoldingMocks, hasLength(2));
    expect(msxQuotaMacroMocks.map((item) => item.kind), [
      MSXQuotaMacroKind.retail,
      MSXQuotaMacroKind.cpi,
      MSXQuotaMacroKind.nonfarm,
      MSXQuotaMacroKind.pce,
    ]);
    for (final item in msxQuotaMacroMocks) {
      expect(item.leftSeries.length, item.rightSeries.length);
      expect(item.leftSeries.length, greaterThan(1));
      expect(item.leftTicks.length, item.rightTicks.length);
      expect(item.years, isNotEmpty);
    }
  });
}
