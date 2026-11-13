import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

void main() {
  late Lt zh;

  setUpAll(() async {
    await Lokalise.initMock();
    zh = await Lt.load(const Locale('zh', 'CN'));
  });

  test('没有时段和待定都是本地全天，夏令时仍按北京时间换算', () {
    final missing = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 11, 2, 15, 30),
      event: const MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
    );
    expect(missing.title, 'AAPL 财报');
    expect(missing.description, isNull);
    expect(missing.allDay, isTrue);
    expect(missing.start, DateTime(2026, 11, 2));
    expect(missing.end, DateTime(2026, 11, 3));

    final summerPreMarket = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 7, 15),
      event: const MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.preMarket,
      ),
    );
    expect(summerPreMarket.allDay, isFalse);
    expect(summerPreMarket.description, isNull);
    expect(
      summerPreMarket.start.isAtSameMomentAs(DateTime.utc(2026, 7, 15, 9)),
      isTrue,
    );
    expect(
      summerPreMarket.end.isAtSameMomentAs(DateTime.utc(2026, 7, 15, 10)),
      isTrue,
    );

    final summerRegular = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 7, 15),
      event: const MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.regular,
      ),
    );
    expect(
      summerRegular.start.isAtSameMomentAs(DateTime.utc(2026, 7, 15, 15)),
      isTrue,
    );
    expect(
      summerRegular.end.isAtSameMomentAs(DateTime.utc(2026, 7, 15, 21)),
      isTrue,
    );

    final yearAfterHours = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 1, 1),
      event: const MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.afterHours,
      ),
    );
    expect(
      yearAfterHours.start.isAtSameMomentAs(DateTime.utc(2025, 12, 31, 21)),
      isTrue,
    );
    expect(
      yearAfterHours.end.isAtSameMomentAs(DateTime.utc(2025, 12, 31, 22)),
      isTrue,
    );

    final yearRegular = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 12, 31),
      event: const MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.regular,
      ),
    );
    expect(
      yearRegular.start.isAtSameMomentAs(DateTime.utc(2026, 12, 31, 15)),
      isTrue,
    );
    expect(
      yearRegular.end.isAtSameMomentAs(DateTime.utc(2026, 12, 31, 21)),
      isTrue,
    );
  });

  test('派息草稿始终是本地全天，不写备注', () {
    final draft = msxQuotaDividendCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 11, 2, 15, 30),
      event: const MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
    );

    expect(draft.title, 'AAPL 派息');
    expect(draft.description, isNull);
    expect(draft.allDay, isTrue);
    expect(draft.start, DateTime(2026, 11, 2));
    expect(draft.end, DateTime(2026, 11, 3));

    final named = msxQuotaDividendCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 1, 1, 8),
      event: const MSXQuotaDividendEvent(displayName: '', name: '苹果'),
    );
    expect(named.title, '苹果 派息');
    expect(named.start, DateTime(2026, 1, 1));
    expect(named.end, DateTime(2026, 1, 2));
    expect(named.allDay, isTrue);
    expect(named.description, isNull);
  });
}
