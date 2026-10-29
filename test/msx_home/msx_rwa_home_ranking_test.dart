import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_ranking_data.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_rank_status.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_min_height.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_quota_product_tab_order.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  test('行情还没到时不把空榜交给界面，到齐后的空列表才是暂无数据', () {
    final kept = msxHomeRankingSnapshot(
      current: null,
      next: const [],
      sourceReady: false,
    );
    final readyEmpty = msxHomeRankingSnapshot(
      current: null,
      next: const [],
      sourceReady: true,
    );
    final filled = msxHomeRankingSnapshot(
      current: null,
      next: [_row('btc')],
      sourceReady: false,
    );
    final previous = [_row('eth')];
    final unchanged = msxHomeRankingSnapshot(
      current: previous,
      next: const [],
      sourceReady: false,
    );

    expect(kept, isNull);
    expect(readyEmpty, isEmpty);
    expect(filled?.map((item) => item.symbol), ['btc']);
    expect(identical(unchanged, previous), isTrue);
  });

  test('断网时不显示查看更多，加载中和空数据仍然显示', () {
    expect(
      msxHomeRankHidesViewMore(
        tab: MSXQuotaProductTab.spot,
        spot: null,
        futures: [_row('btc')],
        rwaSpot: const [],
        rwaFutures: null,
        spotFailed: true,
        futuresFailed: false,
        rwaSpotFailed: false,
        rwaFuturesFailed: true,
      ),
      isTrue,
    );
    expect(
      msxHomeRankHidesViewMore(
        tab: MSXQuotaProductTab.futures,
        spot: null,
        futures: [_row('btc')],
        rwaSpot: const [],
        rwaFutures: null,
        spotFailed: true,
        futuresFailed: true,
        rwaSpotFailed: false,
        rwaFuturesFailed: true,
      ),
      isFalse,
    );
    expect(
      msxHomeRankHidesViewMore(
        tab: MSXQuotaProductTab.rwaSpot,
        spot: null,
        futures: null,
        rwaSpot: const [],
        rwaFutures: null,
        spotFailed: true,
        futuresFailed: true,
        rwaSpotFailed: false,
        rwaFuturesFailed: true,
      ),
      isFalse,
    );
    expect(
      msxHomeRankHidesViewMore(
        tab: MSXQuotaProductTab.rwaFutures,
        spot: null,
        futures: null,
        rwaSpot: const [],
        rwaFutures: null,
        spotFailed: false,
        futuresFailed: false,
        rwaSpotFailed: false,
        rwaFuturesFailed: false,
      ),
      isFalse,
    );
  });

  test('不足 6 条时按 6 行补空白，满 6 条不再补', () {
    expect(msxRankingListGap(0), 360);
    expect(msxRankingListGap(1), 300);
    expect(msxRankingListGap(5), 60);
    expect(msxRankingListGap(6), 0);
    expect(msxRankingListGap(8), 0);
  });

  test('首页二级 Tab 顺序是 RWA 现货、RWA 合约、币币现货、币币合约', () {
    expect(
      buildMSXQuotaProductTabOrder(showFutures: true),
      [
        MSXQuotaProductTab.rwaSpot,
        MSXQuotaProductTab.rwaFutures,
        MSXQuotaProductTab.spot,
        MSXQuotaProductTab.futures,
      ],
    );
    expect(
      buildMSXQuotaProductTabOrder(showFutures: false),
      [
        MSXQuotaProductTab.rwaSpot,
        MSXQuotaProductTab.rwaFutures,
        MSXQuotaProductTab.spot,
      ],
    );
  });

  test('RWA 现货热门按成交额，涨跌幅按涨跌，未完全展示和未上线不进榜', () {
    final ranks = msxRwaHomeRankSpotMarkets(
      rows: [
        _spot('low', vol: '1', change: '0.5'),
        _spot('high', vol: '9', change: '-0.2'),
        _spot('mid', vol: '3', change: '0.1'),
        _spot('hidden', vol: '100', change: '1', displayLevel: 'SEARCH'),
        _spot('offline', vol: '80', change: '1', online: false),
      ],
      maxLength: 2,
      newestMaxLength: 6,
      now: 1000,
    );

    expect(ranks.hot.map((item) => item.symbol), ['high', 'mid']);
    expect(ranks.up.map((item) => item.symbol), ['low', 'mid']);
    expect(ranks.down.map((item) => item.symbol), ['high', 'mid']);
  });

  test('RWA 现货新币顺序是集合竞价、即将上线、已上线', () {
    const now = 10000;
    final ranks = msxRwaHomeRankSpotMarkets(
      rows: [
        _spot('listed-old', stateTime: 100, online: true),
        _spot('listed-new', stateTime: 900, online: true),
        _spot(
          'upcoming',
          online: false,
          nextState: 'ONLINE',
          nextStateTime: now + 500,
        ),
        _spot(
          'listing',
          online: false,
          isListing: true,
          listingEndTime: 3000,
        ),
      ],
      maxLength: 8,
      newestMaxLength: 6,
      now: now,
    );

    expect(
      ranks.newest.map((item) => item.symbol),
      ['listing', 'upcoming', 'listed-new', 'listed-old'],
    );
    expect(ranks.newest[0].isListing, isTrue);
    expect(ranks.newest[1].isUpcoming, isTrue);
  });

  test('RWA 合约热门先取 HOT，涨跌幅只统计非交割且展示中的合约', () {
    final ranks = msxRwaHomeRankFuturesMarkets(
      rows: [
        _future('plain', change: '0.01'),
        _future('hot', change: '-0.2', labels: const ['HOT']),
        _future('hidden', change: '9', isDisplay: false),
        _future('delivery', change: '8', contractType: 'CURRENT_WEEK'),
        _future('rwa', change: '0.4', contractType: 'RWA'),
      ],
      maxLength: 8,
      newestMaxLength: 6,
      now: 1,
    );

    expect(ranks.hot.map((item) => item.symbol), ['hot', 'plain', 'rwa']);
    expect(ranks.up.map((item) => item.symbol), ['rwa', 'plain', 'hot']);
    expect(ranks.down.map((item) => item.symbol), ['hot', 'plain', 'rwa']);
  });

  test('合约新币只保留 30 天内已上线的，按上线时间从新到旧', () {
    const day = 24 * 60 * 60 * 1000;
    const now = 40 * day;
    final ranks = msxRwaHomeRankFuturesMarkets(
      rows: [
        _future('old', change: '0.1', onboardDate: now - 40 * day),
        _future('newer', change: '0.1', onboardDate: now - 2 * day),
        _future('older', change: '0.1', onboardDate: now - 10 * day),
        _future('upcoming', change: '0.1', onboardDate: now + day),
        _future(
          'delivery',
          change: '0.1',
          contractType: 'CURRENT_WEEK',
          onboardDate: now - day,
        ),
      ],
      maxLength: 8,
      newestMaxLength: 6,
      now: now,
    );

    expect(ranks.newest.map((item) => item.symbol), ['newer', 'older']);
  });

  test('自选有收藏时按收藏顺序截断，没有收藏时按默认美股推荐', () {
    final catalog = [
      for (var i = 0; i < 10; i++) _spot('s$i', vol: '$i', change: '0.01'),
    ];

    final favorites = msxRwaHomeFavoriteSlice<MSXSpotQuotaListModel>(
      favoriteSymbols: const ['s8', 's1', 'missing'],
      catalog: catalog,
      symbolOf: (item) => item.symbol ?? '',
      recommendable: msxRwaHomeSpotRecommendable,
      filledLimit: 8,
      emptyLimit: 6,
    );
    expect(favorites.isOptionalEmpty, isFalse);
    expect(favorites.items.map((item) => item.symbol), ['s8', 's1']);

    final recommended = msxRwaHomeFavoriteSlice<MSXSpotQuotaListModel>(
      favoriteSymbols: const [],
      catalog: [
        _spot('jpm_usdt'),
        _spot('tsla_usdt'),
        _spot('aapl_usdt', online: false),
        _spot('nvda_usdt', displayLevel: 'PARTIAL'),
        _spot('meta_usdt'),
        _spot('amzn_usdt'),
      ],
      symbolOf: (item) => item.symbol ?? '',
      recommendable: msxRwaHomeSpotRecommendable,
    );
    expect(recommended.isOptionalEmpty, isTrue);
    expect(
      recommended.items.map((item) => item.symbol),
      ['amzn_usdt', 'meta_usdt', 'tsla_usdt'],
    );
  });

  test('RWA 合约空收藏按默认推荐顺序，交割和未展示不进推荐', () {
    final recommended = msxRwaHomeFavoriteSlice<MSXFuturesQuotaListBean>(
      favoriteSymbols: const [],
      catalog: [
        _future('jpm_usdt', change: '0.1'),
        _future('tsla_usdt', change: '0.1'),
        _future(
          'aapl_usdt',
          change: '0.1',
          contractType: 'CURRENT_WEEK',
        ),
        _future('nvda_usdt', change: '0.1', isDisplay: false),
        _future('googl_usdt', change: '0.1'),
      ],
      symbolOf: (item) => item.symbol ?? '',
      recommendable: msxRwaHomeFuturesRecommendable,
    );

    expect(recommended.isOptionalEmpty, isTrue);
    expect(
      recommended.items.map((item) => item.symbol),
      ['googl_usdt', 'tsla_usdt'],
    );
  });
}

MSXHomeListWidgetModel _row(String symbol) {
  return MSXHomeListWidgetModel(symbol: symbol);
}

MSXSpotQuotaListModel _spot(
  String symbol, {
  String vol = '0',
  String change = '0',
  String displayLevel = 'FULL',
  bool online = true,
  int? stateTime,
  String? nextState,
  int? nextStateTime,
  bool isListing = false,
  int? listingEndTime,
}) {
  return MSXSpotQuotaListModel(
    symbol: symbol,
    displayLevel: displayLevel,
    isOnLine: online,
    state: online ? 'ONLINE' : 'OFFLINE',
    vol: vol,
    realCr: change,
    realClose: '1',
    stateTime: stateTime,
    nextState: nextState,
    nextStateTime: nextStateTime,
    isListing: isListing,
    listingEndTime: listingEndTime,
  );
}

MSXFuturesQuotaListBean _future(
  String symbol, {
  required String change,
  String contractType = 'PERPETUAL',
  bool isDisplay = true,
  List<String> labels = const [],
  int? onboardDate,
}) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    contractType: contractType,
    isDisplay: isDisplay,
    labels: labels,
    realCr: change,
    onboardDate: onboardDate,
    deliveryDate: 0,
  );
}
