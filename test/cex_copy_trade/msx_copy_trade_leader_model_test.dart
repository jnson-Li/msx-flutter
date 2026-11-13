import 'package:flutter_test/flutter_test.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';

void main() {
  test('leader rankings normalize counters and preserve chart and amount data',
      () {
    const chart = [
      {'amount': '12.5000', 'time': 1700000000000},
      {'amount': '-3.2500', 'time': 1700000001000},
    ];
    const ranking = {
      'page': 2,
      'ps': 20,
      'total': 21,
      'items': [
        {
          'accountId': 8,
          'nickName': 'Trader',
          'chart': chart,
          'followerCount': '6',
          'maxFollowerSize': 6,
          'tradeDays': '30',
          'income': '0.00000001',
          'label': ['Trend', 5, null],
        },
      ],
    };
    final square = MSXSquareLeaderListModel.fromJson(ranking);
    final watched = MSXAttentionLeaderListModel.fromJson(ranking);
    final leader = square.items!.single;
    expect(leader.accountId, 8);
    expect(leader.currentFollow, '6/6');
    expect(leader.followerCountStr, '6');
    expect(leader.maxFollowerSizeStr, '/6');
    expect(leader.isFull, isTrue);
    expect(leader.tradeDays, 30);
    expect(leader.label, ['Trend']);
    expect(leader.chart!.map((point) => point.toJson()), chart);
    expect(leader.chart!.first.price, 12.5);
    expect(leader.income, '0.00000001');
    expect(square.toJson()['page'], 2);
    expect(square.toJson()['ps'], 20);
    expect(square.toJson()['total'], 21);
    expect(watched.toJson(), square.toJson());

    final hasVacancy = MSXEliteLeaderItemModel.fromJson({'maxFollowerSize': 4});
    expect(hasVacancy.currentFollow, '0/4');
    expect(hasVacancy.isFull, isFalse);
    expect(hasVacancy.chart, isNull);
    expect(MSXSquareLeaderListModel.fromJson({'items': []}).items, isEmpty);
  });

  test('leader details use the visibility and profile fields for their market',
      () {
    const profile = {
      'nickName': 'Trader',
      'label': ['Swing', false],
      'profitRate': '0.15',
      'platformProfitRate': '0.03',
      'totalRights': '2500.0000',
      'displayEquity': false,
      'displayQuantity': true,
      'displayPosition': false,
      'leaderIntro': 'Spot bio',
      'intro': 'Futures bio',
    };
    final spot = MSXLeaderDetailModel.fromMap(profile);
    final futures = MSXLeaderDetailModel.fromFuturesMap(profile);
    for (final detail in [spot, futures]) {
      expect(detail.nickName, 'Trader');
      expect(detail.label, ['Swing']);
      expect(detail.profitRate, '0.15');
      expect(detail.platformProfitRate, '0.03');
      expect(detail.totalRights, '2500.0000');
      expect(detail.displayEquity, isFalse);
    }
    expect(spot.displayPosition, isTrue);
    expect(spot.leaderIntro, 'Spot bio');
    expect(futures.displayPosition, isFalse);
    expect(futures.leaderIntro, 'Futures bio');
  });

  test('futures levels distinguish the next tier from the highest tier', () {
    const payload = {
      'levelUpdatedTime': 1700000000000,
      'levels': [
        {'levelId': 10, 'level': 1, 'profitRate': '0.10'},
        {'levelId': 20, 'level': 2, 'profitRate': '0.15'},
      ],
    };
    final upgrade = MSXLeaderLevelStatsModel.fromFuturesMap(
        {...payload, 'nextLevelId': 20});
    final highest = MSXLeaderLevelStatsModel.fromFuturesMap(payload);
    expect(upgrade.levelInfo?.levelId, 10);
    expect(upgrade.levelUpdatedTime, 1700000000000);
    expect(upgrade.nextLevelInfo?.profitRate, '0.15');
    expect(upgrade.highestLevelInfo, isNull);
    expect(highest.highestLevelInfo?.levelId, 20);
    expect(highest.nextLevelInfo, isNull);
    expect(MSXLeaderLevelStatsModel.fromFuturesMap({'levels': []}).levelInfo,
        isNull);
  });

  test('spot levels decode their nested equity and yield data', () {
    final levels = MSXLeaderLevelStatsModel.fromSpotMap({
      'levelUpdatedTime': '1700000000000',
      'levelInfo': {
        'levelId': 10,
        'profitRate': '0.10',
        'yield': '0.02',
        'equity': '100.01'
      },
      'nextLevelInfo': {
        'levelId': 20,
        'profitRate': '0.15',
        'equity': '500.01'
      },
    });
    expect(levels.levelUpdatedTime, 1700000000000);
    expect(levels.levelInfo?.recentRate, '0.02');
    expect(levels.levelInfo?.totalRights, '100.01');
    expect(levels.levelInfo?.profitRate, '0.10');
    expect(levels.nextLevelInfo?.totalRights, '500.01');
    expect(levels.nextLevelInfo?.levelId, 20);
  });

  test('performance and chart fields retain their distinct meanings', () {
    final stats = MSXLeaderStatsModel.fromMap({
      'followerMargin': '1200.0000',
      'followersEarnings': '23.50',
      'totalEarnings': '-1.00',
      'profitCount': 3,
      'lossCount': 1,
      'winRate': '0.75',
    });
    expect(stats.followerTradeAmount, '1200.0000');
    expect(stats.followersEarnings, '23.50');
    expect(stats.totalEarnings, '-1.00');
    expect(stats.profitCount, 3);
    expect(stats.lossCount, 1);
    expect(stats.winRate, '0.75');

    final chart = MSXLeaderDayIncomeRateModel.fromMap({
      'incomeRate': [
        {'time': 1, 'amount': '-0.02'}
      ],
      'totalIncome': [
        {'time': 2, 'amount': '5.12'}
      ],
      'totalIncomeRate': [
        {'time': 3, 'amount': '0.0140'}
      ],
    });
    expect(chart.incomeRate!.single.amount, '-0.02');
    expect(chart.totalIncome!.single.amount, '5.12');
    expect(chart.totalIncomeRate!.single.amount, '0.0140');
    expect(chart.totalIncomeRate!.single.time, 3);

    final volume = MSXLeaderIncomeModel.fromVolumeMap(
        {'tradingDate': 3, 'volume': '30.00'});
    expect(volume.time, 3);
    expect(volume.amount, '30.00');
  });
}
