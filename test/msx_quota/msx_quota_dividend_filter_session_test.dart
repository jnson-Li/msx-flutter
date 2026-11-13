import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('派息范围关闭不改选择，连点只开一个面板，清除回到全部', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final changes = <MSXQuotaEarningsScope>[];
    var scope = MSXQuotaEarningsScope.all;
    Future<void> pumpBar() {
      return tester.pumpWidget(
        earningsTestHost(
          MSXQuotaDividendFilterBar(
            scope: scope,
            onChanged: (next) {
              changes.add(next);
              scope = next;
            },
          ),
        ),
      );
    }

    await pumpBar();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey));
    await tester.tap(
      find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(find.byType(MSXModal), findsOneWidget);

    await tester.tap(find.byKey(MSXModal.closeButtonKey));
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
    expect(find.text('范围'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    await tester.tap(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('holding')));
    await tester.pumpAndSettle();
    expect(changes, [MSXQuotaEarningsScope.holding]);
    await pumpBar();
    expect(find.text('持仓'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);

    await tester.tap(find.byKey(MSXQuotaEarningsClearButton.buttonKey));
    await tester.pump();
    expect(changes.last, MSXQuotaEarningsScope.all);
  });

  testWidgets('盘中标签有时段图标，时间待定没有图标', (tester) async {
    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsDayList(
          day: DateTime(2026, 11, 2),
          scope: MSXQuotaEarningsScope.all,
          release: MSXQuotaEarningsRelease.all,
          events: const [
            MSXQuotaEarningsEvent(
              displayName: 'AAPL',
              name: '苹果',
              session: MSXQuotaEarningsSession.regular,
            ),
            MSXQuotaEarningsEvent(
              displayName: 'MSFT',
              name: '微软',
              session: MSXQuotaEarningsSession.pending,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final regularIcon = tester.widget<SvgPicture>(
      find.descendant(of: _tagOf('盘中'), matching: find.byType(SvgPicture)),
    );
    expect(
      (regularIcon.bytesLoader as SvgAssetLoader).assetName,
      ImagesIconAsset.assetSvgMarketSessionRegular,
    );
    expect(
      find.descendant(of: _tagOf('时间待定'), matching: find.byType(SvgPicture)),
      findsNothing,
    );
  });

  testWidgets('派息行空全名回退公司名，两行派息按普通到特别排列', (tester) async {
    addTearDown(() {
      MSXQuotaRwaCurrencyDirectory.instance = MSXQuotaRwaCurrencyDirectory(
        fetch: () async => const {},
        sharedCurrencies: () => null,
      );
    });
    MSXQuotaRwaCurrencyDirectory.instance = MSXQuotaRwaCurrencyDirectory(
      fetch: () async => {
        'aapl': MSXCurrencyConfig(currency: 'AAPL', fullName: '  '),
      },
      sharedCurrencies: () => null,
    );
    const event = MSXQuotaDividendEvent(
      displayName: 'AAPL',
      name: '苹果',
      pair: 'aapl_usdt',
      regularDividendPerShare: '1.02',
      specialDividendPerShare: '0.15',
    );

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDayList(
          day: DateTime(2026, 11, 2),
          scope: MSXQuotaEarningsScope.all,
          events: const [event],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = Lt.of(tester.element(find.text('AAPL')));
    final lines = event.dividendLines(l10n);
    expect(find.text('苹果'), findsOneWidget);
    expect(lines, hasLength(2));
    expect(lines[0], contains('1.02'));
    expect(lines[1], contains('0.15'));
    expect(lines[0], contains('-'));
    expect(lines[1], contains('-'));
    expect(
      tester.getTopLeft(find.text(lines[0])).dy,
      lessThan(tester.getTopLeft(find.text(lines[1])).dy),
    );
  });
}

Finder _tagOf(String label) {
  return find
      .ancestor(
        of: find.text(label),
        matching: find.byType(Container),
      )
      .first;
}
