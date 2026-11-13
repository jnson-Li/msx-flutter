import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });
  test('派息列表接受裸列表和 records、items、rows，并丢掉非法行', () {
    const row = {
      'symbol': 'aapl_usdt',
      'displayName': 'AAPL',
      'name': '苹果',
    };

    expect(MSXQuotaDividendEvent.parseList([row]).single.symbol, 'AAPL');
    expect(
      MSXQuotaDividendEvent.parseList({
        'records': [row]
      }).single.pair,
      'aapl_usdt',
    );
    expect(
      MSXQuotaDividendEvent.parseList({
        'items': [row]
      }).single.symbol,
      'AAPL',
    );
    expect(
      MSXQuotaDividendEvent.parseList({
        'rows': [row]
      }).single.symbol,
      'AAPL',
    );
    expect(
      MSXQuotaDividendEvent.parseList({
        'list': <dynamic>[],
        'rows': [row],
      }),
      isEmpty,
    );
    expect(MSXQuotaDividendEvent.parseList(null), isEmpty);
    expect(MSXQuotaDividendEvent.parseList({'records': 'bad'}), isEmpty);

    final items = MSXQuotaDividendEvent.parseList([
      1,
      'AAPL',
      {'displayName': ' ', 'name': ' ', 'symbol': ' '},
      {'symbol': ' eog_usdt '},
    ]);
    expect(items.single.symbol, 'eog_usdt');
    expect(items.single.spotSymbol, 'eog_usdt');
    expect(items.single.company, isNull);
    expect(items.single.nameLabel, '-');
  });

  test('每股金额保留整数、十进制字符串和可恢复的浮点', () {
    final item = MSXQuotaDividendEvent.tryParse({
      'displayName': 'AAPL',
      'name': '苹果',
      'regularDividendPerShare': 2,
      'specialDividendPerShare': 0,
      'currency': ' USD ',
      'watched': 1,
      'holding': 'false',
    });

    expect(item?.regularDividendPerShare, '2');
    expect(item?.specialDividendPerShare, '0');
    expect(item?.currencyLabel, 'USD');
    expect(item?.showWatched, isTrue);
    expect(item?.showHolding, isFalse);

    final decimals = MSXQuotaDividendEvent.tryParse({
      'displayName': 'AAPL',
      'name': '苹果',
      'regularDividendPerShare': 0.1,
      'specialDividendPerShare': 1e-7,
    });
    expect(decimals?.regularDividendPerShare, '0.1');
    expect(decimals?.specialDividendPerShare, '0.0000001');

    final exact = MSXQuotaDividendEvent.tryParse({
      'displayName': 'AAPL',
      'name': '苹果',
      'regularDividendPerShare': ' 12345678901234567890.123 ',
      'specialDividendPerShare': '-0.15',
    });
    expect(exact?.regularDividendPerShare, '12345678901234567890.123');
    expect(exact?.specialDividendPerShare, '-0.15');
  });

  test('空白、布尔和列表金额不生成派息行，字符串 null 仍保留币种', () async {
    final zh = await Lt.load(const Locale('zh', 'CN'));
    final item = MSXQuotaDividendEvent.tryParse({
      'displayName': 'AAPL',
      'name': '苹果',
      'regularDividendPerShare': '   ',
      'specialDividendPerShare': true,
      'currency': 'null',
      'watched': 'yes',
      'holding': 0,
    });
    final blocked = MSXQuotaDividendEvent.tryParse({
      'displayName': 'MSFT',
      'name': '微软',
      'regularDividendPerShare': <dynamic>[],
      'specialDividendPerShare': 'not-a-number',
    });

    expect(item?.regularDividendPerShare, isNull);
    expect(item?.specialDividendPerShare, isNull);
    expect(item?.dividendLines(zh), isEmpty);
    expect(item?.currency, 'null');
    expect(item?.currencyLabel, 'null');
    expect(item?.watched, isNull);
    expect(item?.showHolding, isFalse);
    expect(blocked?.regularDividendPerShare, isNull);
    expect(blocked?.specialDividendPerShare, isNull);
    expect(blocked?.dividendLines(zh), isEmpty);
  });

  test('没有代码时主标题退回公司名，再退回交易对', () async {
    final zh = await Lt.load(const Locale('zh', 'CN'));
    final named = MSXQuotaDividendEvent.tryParse({
      'name': ' 苹果 ',
      'regularDividendPerShare': 1,
      'specialDividendPerShare': '0.25',
      'currency': '',
    });
    final paired = MSXQuotaDividendEvent.tryParse({
      'symbol': 'msft_usdt',
    });

    expect(named?.symbol, '苹果');
    expect(named?.company, isNull);
    expect(named?.spotSymbol, isNull);
    expect(named?.currencyLabel, '-');
    expect(named?.dividendLines(zh), [
      zh.quota_dividend_per_share(zh.quota_dividend_ordinary, '1', '-'),
      zh.quota_dividend_per_share(zh.quota_dividend_special, '0.25', '-'),
    ]);
    expect(paired?.symbol, 'msft_usdt');
    expect(paired?.spotSymbol, 'msft_usdt');
    expect(paired?.nameLabel, '-');
  });
}
