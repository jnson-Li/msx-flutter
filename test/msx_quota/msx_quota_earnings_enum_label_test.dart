import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  test('中文范围和发布时间的文案、胶囊和请求值', () async {
    final zh = await Lt.load(const Locale('zh', 'CN'));

    expect(MSXQuotaEarningsScope.all.requestValue, 'ALL');
    expect(MSXQuotaEarningsScope.favorite.requestValue, 'WATCH');
    expect(MSXQuotaEarningsScope.holding.requestValue, 'POSITION');

    expect(MSXQuotaEarningsScope.all.label(zh), '全部');
    expect(MSXQuotaEarningsScope.favorite.label(zh), '自选');
    expect(MSXQuotaEarningsScope.holding.label(zh), '持仓');
    expect(MSXQuotaEarningsScope.all.chipLabel(zh), '范围');
    expect(MSXQuotaEarningsScope.favorite.chipLabel(zh), '自选');
    expect(MSXQuotaEarningsScope.holding.chipLabel(zh), '持仓');

    expect(MSXQuotaEarningsRelease.all.label(zh), '全部');
    expect(MSXQuotaEarningsRelease.preMarket.label(zh), '盘前');
    expect(MSXQuotaEarningsRelease.regular.label(zh), '盘中');
    expect(MSXQuotaEarningsRelease.afterHours.label(zh), '盘后');
    expect(MSXQuotaEarningsRelease.all.chipLabel(zh), '发布时间');
    expect(MSXQuotaEarningsRelease.preMarket.chipLabel(zh), '盘前');
    expect(MSXQuotaEarningsRelease.regular.chipLabel(zh), '盘中');
    expect(MSXQuotaEarningsRelease.afterHours.chipLabel(zh), '盘后');

    expect(MSXQuotaEarningsSession.preMarket.label(zh), '盘前');
    expect(MSXQuotaEarningsSession.regular.label(zh), '盘中');
    expect(MSXQuotaEarningsSession.afterHours.label(zh), '盘后');
    expect(MSXQuotaEarningsSession.pending.label(zh), '时间待定');
  });

  test('英文范围和发布时间胶囊使用 Scope 和 Release Time', () async {
    final en = await Lt.load(const Locale('en'));

    expect(MSXQuotaEarningsScope.all.label(en), 'All');
    expect(MSXQuotaEarningsScope.favorite.label(en), 'Favorites');
    expect(MSXQuotaEarningsScope.holding.label(en), 'Positions');
    expect(MSXQuotaEarningsScope.all.chipLabel(en), 'Scope');
    expect(MSXQuotaEarningsScope.favorite.chipLabel(en), 'Favorites');
    expect(MSXQuotaEarningsRelease.all.label(en), 'All');
    expect(MSXQuotaEarningsRelease.all.chipLabel(en), 'Release Time');
    expect(MSXQuotaEarningsRelease.preMarket.label(en), 'Pre-Market');
    expect(MSXQuotaEarningsRelease.regular.label(en), 'Regular Hours');
    expect(MSXQuotaEarningsRelease.afterHours.label(en), 'After-Hours');
    expect(MSXQuotaEarningsSession.pending.label(en), 'Time TBD');
    expect(MSXQuotaEarningsRelease.all.requestValue, 'ALL');
    expect(MSXQuotaEarningsRelease.preMarket.requestValue, 'PRE_MARKET');
    expect(MSXQuotaEarningsRelease.regular.requestValue, 'REGULAR');
    expect(MSXQuotaEarningsRelease.afterHours.requestValue, 'AFTER_HOURS');
  });
}
