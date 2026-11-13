import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_mxc_copy_trade_enum.dart';
import 'package:msx/l10n/generated/l10n.dart';

void main() {
  test('application states distinguish applicants from existing leaders', () {
    final states = {
      -1: MSXLeaderApplyState.notOpen,
      0: MSXLeaderApplyState.apply,
      1: MSXLeaderApplyState.audit,
      2: MSXLeaderApplyState.logging,
    };
    for (final entry in states.entries) {
      final state = MSXLeaderApplyState.fromInt(entry.key);
      expect(state, entry.value);
      expect(state!.isLeader, entry.key >= 1);
    }
    expect(MSXLeaderApplyState.fromInt(3), isNull);
    expect(MSXLeaderApplyState.fromInt('1'), isNull);
    expect(MSXCopyTradeType.fromString('SPOT'), MSXCopyTradeType.spot);
    expect(MSXCopyTradeType.fromString('FUTURES'), MSXCopyTradeType.futures);
    expect(MSXCopyTradeType.fromString('RWA'), isNull);
  });

  test('follow mode and stop-loss codes map to the correct options', () {
    const modes = ['FUND', 'RATE', 'MARGIN_RATE'];
    const operations = ['MARKET_SELL', 'LEADER_CLOSE', 'MANUAL_PROCESS'];
    for (var i = 0; i < modes.length; i++) {
      final mode = MSXFollowType.values[i];
      final operation = MSXStopLossOperate.values[i];
      expect(MSXFollowType.fromString(modes[i]), mode);
      expect(MSXFollowType.fromInt(i + 1), mode);
      expect(MSXStopLossOperate.fromString(operations[i]), operation);
      expect(MSXStopLossOperate.fromInt(i + 1), operation);
      expect(MSXStopLossOperate.getIndexType(index: i), operation);
    }
    expect(MSXFollowType.fromInt(0), isNull);
    expect(MSXStopLossOperate.fromInt(null), isNull);
    expect(MSXStopLossOperate.getIndexType(index: -1), isNull);
    expect(
        MSXCopyTradeMarginMode.fromInt(3), MSXCopyTradeMarginMode.followLeader);
    expect(MSXCopyTradeMarginMode.fromInt(4), isNull);
    expect(MSXPositionType.fromString('CROSSED')?.positionType, 1);
    expect(MSXPositionType.fromString('ISOLATED')?.positionType, 2);
    expect(MSXPositionType.none.positionType, isNull);
  });

  test('sorting options round-trip between UI indexes and request values', () {
    const fields = [
      'INCOME_RATE',
      'INCOME',
      'WIN_RATE',
      'FOLLOWER_PROFIT',
      'FOLLOWER_MARGIN'
    ];
    for (var i = 0; i < fields.length; i++) {
      final type = MSXSortType.fromString(fields[i]);
      expect(type, MSXSortType.values[i]);
      const directions = ['DESC', 'ASC'];
      for (var j = 0; j < directions.length; j++) {
        final direction = MSXSortDirection.fromString(directions[j])!;
        final index = 2 * i + j;
        final option = eType(index: index);
        expect(option.first, type);
        expect(option.second, direction);
        expect(type!.eIndex(sortDirection: direction), index);
      }
    }
    expect(eType(index: 10).first, MSXSortType.incomeRate);
    expect(MSXSortType.fromString('FOLLOWER_TRADE'), isNull);
    expect(MSXSortDirection.fromString(null), isNull);
  });

  test('ranking categories select the requested period and tab', () {
    const categories = {
      'RECOMMEND': [0, 30],
      'INCOME_RATE': [1, 7],
      'STEADY': [2, 90],
      'NEW_FOLLOWER_NUMBER': [3, 30],
      'RECENTLY_FOLLOWER_NUMBER': [3, 30],
    };
    for (final entry in categories.entries) {
      final category = MSXCopyTradeSotType.fromString(entry.key)!;
      expect([category.fromIndex(), category.fromDays()], entry.value);
    }
    expect(MSXCopyTradeSotType.fromString('UNKNOWN'), isNull);
    expect(MSXRecentDays.fromString('180'), MSXRecentDays.last180Day);
    expect(MSXRecentDays.fromString('all'), MSXRecentDays.all);
    expect(MSXRecentDays.fromString(180), isNull);
    expect(MSXCopyTradingSortType.fromString('MAX_RETRACTION'),
        MSXCopyTradingSortType.maxDrawdown);
    expect(MSXCopyTradingSortType.fromString('MANAGE_ASSETS'),
        MSXCopyTradingSortType.followerMargin);
    expect(MSXCopyTradingSortType.fromString('UNKNOWN'), isNull);
  });

  testWidgets('sorting and risk settings use the matching localized labels',
      (tester) async {
    await Lokalise.initMock();
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (value) {
        context = value;
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();
    final strings = Lt.of(context);
    final labels = [
      [
        strings.copytrade_yield_high_to_low,
        strings.copytrade_yield_low_to_high
      ],
      [
        strings.copytrade_income_high_to_low,
        strings.copytrade_income_low_to_high
      ],
      [
        strings.copytrade_win_rate_high_to_low,
        strings.copytrade_win_rate_low_to_high
      ],
      [
        strings.copytrade_total_income_high_to_low,
        strings.copytrade_total_income_low_to_high
      ],
      [
        strings.copytrade_scale_high_to_low,
        strings.copytrade_scale_low_to_high
      ],
    ];
    for (var i = 0; i < labels.length; i++) {
      final sort = MSXSortType.values[i];
      expect(sort.name(context, sortDirection: MSXSortDirection.desc),
          labels[i][0]);
      expect(sort.name(context, sortDirection: MSXSortDirection.asc),
          labels[i][1]);
    }
    expect(MSXFollowType.values.map((mode) => mode.l10nTitleStr(context)), [
      strings.ct_fixed_amount,
      strings.ct_fixed_ratio,
      strings.ct_same_ratio,
    ]);
    expect(MSXFollowType.values.map((mode) => mode.l10nContent1Str(context)), [
      strings.ct_fixed_amount_content1,
      strings.ct_fixed_ratio_content1,
      strings.ct_same_ratio_content1,
    ]);
    expect(
        MSXStopLossOperate.values
            .map((action) => action.getCopyWriting(context)),
        [
          strings.limit_market_price_close,
          strings.follow_trader_close,
          strings.manual_processing,
        ]);
    expect(MSXRecentDays.values.map((period) => period.name(context)), [
      strings.last_seven_day,
      strings.last_month,
      strings.last_three_month,
      strings.copytrade_last_180_day,
      strings.all,
    ]);
    expect(MSXPositionType.values.map((type) => type.title(context)), [
      strings.wallet_filte_all,
      strings.full_warehouse,
      strings.futures_isolated,
    ]);
    expect(
        MSXCopyTradeMarginMode.values.map((mode) => mode.l10Title(context)), [
      strings.full_warehouse,
      strings.futures_isolated,
      strings.ct_margin_mode_follow_leader,
    ]);
    expect(
        MSXCopyTradeSotType.values
            .map((type) => type.getTabIndexHeadText(context)),
        [
          strings.intelligent_recommendation_content_new,
          strings.copytrade_recent_7_rate_high,
          strings.copytrade_rate_high_90,
          strings.add_most_follower_30,
          strings.add_most_follower_30,
        ]);
    expect(MSXCopyTradingSortType.maxDrawdown.name(context),
        strings.copytrade_max_fallback);
  });
}
