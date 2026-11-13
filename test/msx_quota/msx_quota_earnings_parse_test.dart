import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

void main() {
  test('财报列表接受裸列表和 records、items、rows', () {
    const row = {
      'displayName': 'AAPL',
      'name': '苹果',
    };

    expect(
      MSXQuotaEarningsEvent.parseList([row]).single.symbol,
      'AAPL',
    );
    expect(
      MSXQuotaEarningsEvent.parseList({
        'records': [row]
      }).single.symbol,
      'AAPL',
    );
    expect(
      MSXQuotaEarningsEvent.parseList({
        'items': [row]
      }).single.symbol,
      'AAPL',
    );
    expect(
      MSXQuotaEarningsEvent.parseList({
        'rows': [row]
      }).single.symbol,
      'AAPL',
    );
    expect(
      MSXQuotaEarningsEvent.parseList({
        'list': <dynamic>[],
        'records': [row],
      }),
      isEmpty,
    );
    expect(MSXQuotaEarningsEvent.parseList(null), isEmpty);
    expect(MSXQuotaEarningsEvent.parseList('bad'), isEmpty);
    expect(MSXQuotaEarningsEvent.parseList(1), isEmpty);
    expect(
        MSXQuotaEarningsEvent.parseList({'list': null, 'items': 1}), isEmpty);
  });

  test('非法行被丢掉，缺主标题时退回公司名', () {
    final items = MSXQuotaEarningsEvent.parseList([
      1,
      'AAPL',
      <dynamic>[],
      {'displayName': ' ', 'name': ' '},
      {'name': '  只有公司名  '},
      {
        'displayName': 'WAL',
        'name': 'WAL',
      },
    ]);

    expect(items.map((item) => item.symbol), ['只有公司名', 'WAL']);
    expect(items.first.company, isNull);
    expect(items.last.company, isNull);
    expect(items.last.symbol, 'WAL');
  });

  test('时段识别盘中、盘后、待定和大小写，未知值不展示', () {
    final cases = <String, MSXQuotaEarningsSession?>{
      'REGULAR': MSXQuotaEarningsSession.regular,
      'regular': MSXQuotaEarningsSession.regular,
      ' AFTER_HOURS ': MSXQuotaEarningsSession.afterHours,
      'PENDING': MSXQuotaEarningsSession.pending,
      'UNSCHEDULED': MSXQuotaEarningsSession.pending,
      'tbd': MSXQuotaEarningsSession.pending,
      'UNKNOWN': null,
      '': null,
    };

    for (final entry in cases.entries) {
      final item = MSXQuotaEarningsEvent.tryParse({
        'displayName': 'AAPL',
        'name': '苹果',
        'session': entry.key,
      });
      expect(item?.session, entry.value, reason: entry.key);
    }

    expect(
      MSXQuotaEarningsEvent.tryParse({
        'displayName': 'AAPL',
        'name': '苹果',
        'session': null,
      })?.session,
      isNull,
    );
  });

  test('自选和持仓识别数字、字符串，非法值保持为空', () {
    final cases = <dynamic, bool?>{
      true: true,
      false: false,
      1: true,
      0: false,
      2: true,
      -1: true,
      'true': true,
      'TRUE': true,
      'false': false,
      '0': false,
      '1': true,
      'yes': null,
      ' ': null,
      null: null,
    };

    for (final entry in cases.entries) {
      final item = MSXQuotaEarningsEvent.tryParse({
        'displayName': 'AAPL',
        'name': '苹果',
        'watched': entry.key,
        'holding': entry.key,
      });
      expect(item?.watched, entry.value, reason: '${entry.key}');
      expect(item?.holding, entry.value, reason: '${entry.key}');
      expect(item?.showWatched, entry.value == true, reason: '${entry.key}');
      expect(item?.showHolding, entry.value == true, reason: '${entry.key}');
    }
  });

  test('营收字符串 null 视为空，数字保留原始十进制文本', () {
    final item = MSXQuotaEarningsEvent.tryParse(<dynamic, dynamic>{
      'displayName': ' AAPL ',
      'name': ' 苹果 ',
      'predictedRevenue': 9.87,
      'actualRevenue': ' null ',
    });

    expect(item?.symbol, 'AAPL');
    expect(item?.company, '苹果');
    expect(item?.predictedRevenue, '9.87');
    expect(item?.actualRevenue, isNull);

    final missing = MSXQuotaEarningsEvent.tryParse({
      'displayName': 'AAPL',
      'name': '苹果',
      'predictedRevenue': 'NULL',
      'actualRevenue': '',
    });
    expect(missing?.predictedRevenue, isNull);
    expect(missing?.actualRevenue, isNull);
  });
}
