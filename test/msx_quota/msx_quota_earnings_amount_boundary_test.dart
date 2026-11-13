import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });
  test('营收空白、零和无法解析的文案按原规则显示', () {
    expect(msxQuotaEarningsAmountText('   ', chinese: true), '-');
    expect(msxQuotaEarningsAmountText(' 0 ', chinese: true), '-');
    expect(msxQuotaEarningsAmountText('-0', chinese: true), '-');
    expect(msxQuotaEarningsAmountText('-0.0', chinese: false), '-');
    expect(msxQuotaEarningsAmountText('  10000  ', chinese: true), '1万');
    expect(msxQuotaEarningsAmountText('abc', chinese: true), 'abc');
    expect(msxQuotaEarningsAmountText(' 9.87亿 ', chinese: true), '9.87亿');
    expect(msxQuotaEarningsAmountText('null', chinese: true), 'null');
    expect(msxQuotaEarningsAmountText('NaN', chinese: true), '-');
    expect(msxQuotaEarningsAmountText('Infinity', chinese: false), '-');
    expect(msxQuotaEarningsAmountText('-Infinity', chinese: true), '-');
  });

  test('营收按万、亿、万亿和 K、M、B、T 的边界缩写', () {
    expect(msxQuotaEarningsAmountText('9999', chinese: true), '9,999');
    expect(msxQuotaEarningsAmountText('10000', chinese: true), '1万');
    expect(msxQuotaEarningsAmountText('99999999', chinese: true), '9,999.9万');
    expect(msxQuotaEarningsAmountText('100000000', chinese: true), '1亿');
    expect(
      msxQuotaEarningsAmountText('1000000000000', chinese: true),
      '1.00万亿',
    );
    expect(
      msxQuotaEarningsAmountText(
        '10000',
        chinese: true,
        simplifiedChinese: false,
      ),
      '1萬',
    );
    expect(
      msxQuotaEarningsAmountText(
        '100000000',
        chinese: true,
        simplifiedChinese: false,
      ),
      '1億',
    );
    expect(
      msxQuotaEarningsAmountText(
        '-100000000',
        chinese: true,
        simplifiedChinese: false,
      ),
      '-1億',
    );

    expect(msxQuotaEarningsAmountText('999', chinese: false), '999');
    expect(msxQuotaEarningsAmountText('1500', chinese: false), '1.5K');
    expect(msxQuotaEarningsAmountText('1000000', chinese: false), '1M');
    expect(msxQuotaEarningsAmountText('1000000000', chinese: false), '1B');
    expect(
        msxQuotaEarningsAmountText('1000000000000', chinese: false), '1.00T');
    expect(msxQuotaEarningsAmountText('-1500', chinese: false), '-1.5K');
    expect(msxQuotaEarningsAmountText('-10000', chinese: true), '-1万');
  });

  test('营收文案同时带上预测和实际', () async {
    final zh = await Lt.load(const Locale('zh', 'CN'));
    const event = MSXQuotaEarningsEvent(
      displayName: 'AAPL',
      name: '苹果',
      predictedRevenue: '10000',
      actualRevenue: '0',
    );

    expect(
      msxQuotaEarningsRevenueText(zh, event, chinese: true),
      zh.quota_earnings_revenue('1万', '-'),
    );
  });
}
