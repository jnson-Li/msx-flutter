import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_title.dart';

void main() {
  test('formats RWA spot titles with a slash and futures titles without one',
      () {
    expect(msxRwaKlineTitle('gld_usdt', showSlash: true), 'GLD.M/USDT');
    expect(msxRwaKlineTitle('nvda_usdt', showSlash: true), 'NVDA.M/USDT');
    expect(msxRwaKlineTitle('1023-001_usdt', showSlash: true), '1023-001/USDT');
    expect(msxRwaKlineTitle('nvda_usdt', showSlash: false), 'NVDAUSDT');
    expect(
      msxRwaKlineTitle('aapl_usdt', showSlash: true, displayName: 'AAPL.M'),
      'AAPL.M',
    );
    expect(
      msxRwaKlineTitle('aapl_usdt', showSlash: true, displayName: '  '),
      'AAPL.M/USDT',
    );
    expect(
      msxRwaKlineTitle(
        'nvda_usdt',
        showSlash: false,
        displayName: 'NVDA.M',
      ),
      'NVDAUSDT',
    );
    expect(msxRwaSpotDepthUnitName('AAPL.M'), 'AAPL.M');
    expect(msxRwaSpotDepthUnitName('AAPL.M/USDT'), 'AAPL.M');
    expect(msxRwaSpotDepthUnitName('  '), isNull);
  });
}
