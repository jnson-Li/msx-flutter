import 'package:flutter_test/flutter_test.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';

void main() {
  test('futures settings decode comma-separated symbols and risk instructions',
      () {
    final settings = MSXFollowLeaderConfigFuturesModel.fromJson({
      'cancel': false,
      'autoFollowSymbol': true,
      'symbols': 'btcusdt,ethusdt',
      'followDirection': 'REVERSE',
      'followType': 'MARGIN_RATE',
      'followVal': '1.25',
      'followLoss': 15,
      'followLossOperate': 'LEADER_CLOSE',
      'triggerProfitRate': '0.18',
      'triggerStopRate': '0.07',
    });
    expect(settings.symbols, ['btcusdt', 'ethusdt']);
    expect(settings.cancel, isFalse);
    expect(settings.autoFollowSymbol, isTrue);
    expect(settings.followDirection, MSXFollowDirection.reverse);
    expect(settings.followType, MSXFollowType.marginRate);
    expect(settings.followVal, '1.25');
    expect(settings.followLoss, 15);
    expect(settings.followLossOperate, MSXStopLossOperate.leaderClose);
    expect(settings.triggerProfitRate, '0.18');
    expect(settings.triggerStopRate, '0.07');

    final unsupported = MSXFollowLeaderConfigFuturesModel.fromJson({
      'followDirection': 'UNKNOWN',
      'followType': 'UNKNOWN',
      'followLossOperate': 'UNKNOWN',
    });
    expect(unsupported.symbols, isNull);
    expect(unsupported.followDirection, isNull);
    expect(unsupported.followType, isNull);
    expect(unsupported.followLossOperate, isNull);
  });

  test(
      'spot settings preserve selected symbols separately from available symbols',
      () {
    final settings = MSXFollowLeaderConfigSpotModel.fromJson({
      'autoFollowSymbol': false,
      'followSymbols': ['btc_usdt'],
      'leaderSymbols': ['btc_usdt', 'eth_usdt'],
      'followType': 'FUND',
      'followVal': '100.00',
      'followLoss': '12.50',
      'followLossOperate': 'MARKET_SELL',
      'profitRate': '0.15',
      'triggerProfitRate': '0.20',
      'triggerStopRate': '0.08',
    });
    expect(settings.followSymbols, ['btc_usdt']);
    expect(settings.leaderSymbols, ['btc_usdt', 'eth_usdt']);
    expect(settings.autoFollowSymbol, isFalse);
    expect(settings.followType, MSXFollowType.fund);
    expect(settings.followLossOperate, MSXStopLossOperate.marketSell);
    expect(settings.followVal, '100.00');
    expect(settings.followLoss, '12.50');
    expect(settings.profitRate, '0.15');
    expect(settings.triggerProfitRate, '0.20');
    expect(settings.triggerStopRate, '0.08');
    expect(
        MSXFollowLeaderConfigSpotModel.fromJson({'followSymbols': []})
            .followSymbols,
        isEmpty);
    expect(MSXFollowLeaderConfigSpotModel.fromJson({}).leaderSymbols, isNull);
  });

  test(
      'shared follow limits decode for both markets and futures adds profit sharing',
      () {
    const payload = <String, dynamic>{
      'followCapitalMin': '10.00',
      'followCapitalMax': '1000.00',
      'followRatioMin': '0.05',
      'followRatioMax': '2.00',
      'profitRate': '0.10',
      'platformProfitRate': '0.03',
      'symbols': ['btcusdt'],
    };
    final spot = MSXLeaderRelConfigModel.fromJson(payload,
        copyTradeType: MSXCopyTradeType.spot);
    final futures = MSXLeaderRelConfigModel.fromJson(payload,
        copyTradeType: MSXCopyTradeType.futures);
    for (final settings in [spot, futures]) {
      expect(settings.followCapitalMin, '10.00');
      expect(settings.followCapitalMax, '1000.00');
      expect(settings.followRatioMin, '0.05');
      expect(settings.followRatioMax, '2.00');
    }
    expect(spot.symbols, isNull);
    expect(spot.profitRate, isNull);
    expect(spot.platformProfitRate, isNull);
    expect(futures.symbols, ['btcusdt']);
    expect(futures.profitRate, '0.10');
    expect(futures.platformProfitRate, '0.03');
  });

  test('spot and futures profiles decode their own visibility and tag fields',
      () {
    const tags = [
      {'id': 3, 'label': 'Trend'}
    ];
    final spot = MSXCopyTradeUserSettingsModel.fromSpotMap({
      'displayEquity': true,
      'displayQuantity': false,
      'leaderIntro': 'Spot profile',
      'tagsConfig': tags,
      'openLeader': true,
      'leaderSymbol': ['btc_usdt', null, 42],
      'symbolConfig': ['btc_usdt', 'eth_usdt', false],
    });
    final futures = MSXCopyTradeUserSettingsModel.fromFuturesMap({
      'displayEquity': false,
      'displayPosition': true,
      'intro': 'Futures profile',
      'labels': tags,
      'followCapitalMin': '25.00',
      'openLeader': false,
    });
    expect(spot.displayEquity, isTrue);
    expect(spot.displayPosition, isFalse);
    expect(spot.intro, 'Spot profile');
    expect(spot.openLeader, isTrue);
    expect(spot.leaderSymbol, ['btc_usdt']);
    expect(spot.symbolConfig, ['btc_usdt', 'eth_usdt']);
    expect(futures.displayEquity, isFalse);
    expect(futures.displayPosition, isTrue);
    expect(futures.intro, 'Futures profile');
    expect(futures.followCapitalMin, '25.00');
    expect(futures.openLeader, isFalse);
    for (final profile in [spot, futures]) {
      expect(profile.labels!.single.id, 3);
      expect(profile.labels!.single.label, 'Trend');
    }
    expect(
        MSXCopyTradeUserSettingsModel.fromSpotMap({'tagsConfig': false}).labels,
        isNull);
  });

  test('system avatar configuration exposes tag IDs and ordered avatar choices',
      () {
    final config = MSXCopyTradeSysAvatarTagsConfig.fromMap({
      'followCapitalMin': '10',
      'followCapitalMax': '500',
      'tags': [
        {'id': 1, 'label': 'Trend'},
        {'id': 2, 'label': 'Swing'}
      ],
      'avatar': ['avatar-a', 'avatar-b'],
    });
    expect(config.followCapitalMin, '10');
    expect(config.followCapitalMax, '500');
    expect(config.tags!.map((tag) => tag.id), [1, 2]);
    expect(config.tags!.map((tag) => tag.label), ['Trend', 'Swing']);
    expect(config.avatarList, ['avatar-a', 'avatar-b']);
    final empty =
        MSXCopyTradeSysAvatarTagsConfig.fromMap({'tags': [], 'avatar': []});
    expect(empty.tags, isEmpty);
    expect(empty.avatarList, isEmpty);
    expect(MSXCopyTradeSysAvatarTagsConfig.fromMap({}).avatarList, isNull);
  });

  test('application requirements retain the exact equity thresholds', () {
    const singleAudit = {'authLevel': 1, 'equityThreshold': '100.0001'};
    const leaderAudit = {
      'leaderAuthLevel': 0,
      'leaderEquityThreshold': '250.0001'
    };
    const review = {'state': 0, 'reason': 'review pending'};
    expect(MSXApplySingleAuditConfigModel.fromJson(singleAudit).toJson(),
        singleAudit);
    expect(
        MSXApplyLeaderConfigModel.fromJson(leaderAudit).toJson(), leaderAudit);
    expect(MSXApplySingleAuditStatusModel.fromJson(review).toJson(), review);
  });
}
