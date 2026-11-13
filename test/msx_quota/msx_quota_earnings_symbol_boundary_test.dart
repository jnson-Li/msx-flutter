import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

void main() {
  test('带分隔符的 .M 不剥离，首尾斜杠和非法字符不生成交易对', () {
    expect(msxQuotaEarningsRwaSpotSymbol(' AAPL '), 'aapl_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('BRK.B'), 'brk.b_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('BRK.B.M'), 'brk.b_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('a.m'), 'a_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL.M.M'), 'aapl.m_usdt');

    expect(msxQuotaEarningsRwaSpotSymbol('AAPL_USDT.M'), 'aapl_usdt.m');
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL/USDT.M'), 'aapl_usdt.m');
    expect(msxQuotaEarningsRwaSpotSymbol('BRK-B-USDT'), 'brk-b_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL-'), 'aapl-_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL//USDT'), 'aapl/_usdt');

    expect(msxQuotaEarningsRwaSpotSymbol('.M'), isNull);
    expect(msxQuotaEarningsRwaSpotSymbol('/USDT'), isNull);
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL/'), isNull);
    expect(msxQuotaEarningsRwaSpotSymbol('/AAPL'), isNull);
    expect(msxQuotaEarningsRwaSpotSymbol('-USDT'), isNull);
    expect(msxQuotaEarningsRwaSpotSymbol('AAP L'), isNull);
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL苹果'), isNull);
    expect(msxQuotaEarningsRwaSpotSymbol('   '), isNull);
  });
}
