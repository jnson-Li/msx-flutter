import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_market_follow.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_ranking_data.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  test('现货行情和推送先到时不刷新自选，收藏返回后直接展示收藏', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final stars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: quotes,
      spotStars: stars,
    );
    addTearDown(follow.stop);

    follow.start();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'btc_usdt', close: '1'),
    ]);
    quotes.complete([
      _spot('aapl_usdt'),
      _spot('jpm_usdt'),
    ]);
    await _pump();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'other_usdt', close: '2'),
    ]);
    await _pump();

    expect(listener.spotFavorites, isEmpty);

    stars.complete(['jpm_usdt']);
    await _pump();

    expect(listener.spotFavorites, hasLength(1));
    expect(listener.spotFavorites.single.symbols, ['jpm_usdt']);
    expect(listener.spotFavorites.single.isOptionalEmpty, isFalse);

    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'zzz_usdt', close: '3'),
    ]);
    expect(listener.spotFavorites, hasLength(2));
  });

  test('合约行情和推送先到时不刷新自选，收藏返回后直接展示收藏', () async {
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final stars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresQuotes: quotes,
      futuresStars: stars,
    );
    addTearDown(follow.stop);

    follow.start();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'btc_usdt', close: '1')],
      MSXKlineMarketType.uType,
    );
    quotes.complete([
      _future('aapl_usdt'),
      _future('jpm_usdt'),
    ]);
    await _pump();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'other_usdt', close: '2')],
      MSXKlineMarketType.uType,
    );
    await _pump();

    expect(listener.futuresFavorites, isEmpty);

    stars.complete(['jpm_usdt']);
    await _pump();

    expect(listener.futuresFavorites, hasLength(1));
    expect(listener.futuresFavorites.single.symbols, ['jpm_usdt']);
    expect(listener.futuresFavorites.single.isOptionalEmpty, isFalse);
  });

  test('收藏请求失败时不把空列表交给自选', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final stars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: quotes,
      spotStars: stars,
    );
    addTearDown(follow.stop);

    follow.start();
    quotes.complete([_spot('aapl_usdt')]);
    stars.completeError(StateError('star failed'));
    await _pump();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'other_usdt', close: '1'),
    ]);

    expect(listener.spotFavorites, isEmpty);
    expect(listener.spotFavoriteFailures, 1);
  });

  test('现货自选先返回、目录后完成时展示该次自选', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final stars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: quotes,
      spotStars: stars,
    );
    addTearDown(follow.stop);

    follow.start();
    stars.complete(['jpm_usdt']);
    await _pump();
    expect(listener.spotFavorites, isEmpty);

    quotes.complete([
      _spot('aapl_usdt'),
      _spot('jpm_usdt'),
    ]);
    await _pump();

    expect(listener.spotFavorites, isNotEmpty);
    expect(listener.spotFavorites.last.symbols, ['jpm_usdt']);
    expect(listener.spotFavorites.last.isOptionalEmpty, isFalse);
  });

  test('合约自选先返回、目录后完成时展示该次自选', () async {
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final stars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresQuotes: quotes,
      futuresStars: stars,
    );
    addTearDown(follow.stop);

    follow.start();
    stars.complete(['jpm_usdt']);
    await _pump();
    expect(listener.futuresFavorites, isEmpty);

    quotes.complete([
      _future('aapl_usdt'),
      _future('jpm_usdt'),
    ]);
    await _pump();

    expect(listener.futuresFavorites, isNotEmpty);
    expect(listener.futuresFavorites.last.symbols, ['jpm_usdt']);
    expect(listener.futuresFavorites.last.isOptionalEmpty, isFalse);
  });

  test('被顶掉的现货自选失败后，目录完成也不发布旧名单', () async {
    // 第一次自选已写入，但目录还没到，界面仍是骨架屏。后一次请求失败时不能补发这份旧名单。
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: quotes,
      spotStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    first.complete(['jpm_usdt']);
    await _pump();
    expect(listener.spotFavorites, isEmpty);

    follow.reloadSpotFavorites();
    second.completeError(StateError('replaced failed'));
    await _pump();
    quotes.complete([
      _spot('aapl_usdt'),
      _spot('jpm_usdt'),
    ]);
    await _pump();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'other_usdt', close: '1'),
    ]);

    expect(listener.spotFavorites, isEmpty);
  });

  test('被顶掉的合约自选失败后，目录完成也不发布旧名单', () async {
    // 和现货同一竞态：后一次合约自选失败后，不能把被顶掉的名单当成已就绪发给界面。
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresQuotes: quotes,
      futuresStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    first.complete(['jpm_usdt']);
    await _pump();
    expect(listener.futuresFavorites, isEmpty);

    follow.reloadFuturesFavorites();
    second.completeError(StateError('replaced failed'));
    await _pump();
    quotes.complete([
      _future('aapl_usdt'),
      _future('jpm_usdt'),
    ]);
    await _pump();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'other_usdt', close: '1')],
      MSXKlineMarketType.uType,
    );

    expect(listener.futuresFavorites, isEmpty);
  });

  test('已展示的现货自选在刷新失败后保持原列表', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: quotes,
      spotStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    quotes.complete([
      _spot('aapl_usdt'),
      _spot('jpm_usdt'),
    ]);
    first.complete(['jpm_usdt']);
    await _pump();
    expect(listener.spotFavorites.single.symbols, ['jpm_usdt']);

    follow.reloadSpotFavorites();
    second.completeError(StateError('refresh failed'));
    await _pump();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'other_usdt', close: '2'),
    ]);

    expect(listener.spotFavorites, hasLength(2));
    expect(listener.spotFavorites.last.symbols, ['jpm_usdt']);
    expect(listener.spotFavorites.last.isOptionalEmpty, isFalse);
  });

  test('现货推送先于目录时不发空榜，目录返回后直接带上交易对', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final listener = _FavoriteListener();
    final follow = _follow(listener: listener, spotQuotes: quotes);
    addTearDown(follow.stop);

    follow.start();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'btc_usdt', close: '1'),
    ]);
    await _pump();
    expect(listener.spotRanks, isEmpty);

    quotes.complete([_spot('aapl_usdt')]);
    await _pump();

    expect(listener.spotRanks, isNotEmpty);
    expect(
      listener.spotRanks.every((ranks) => ranks.hot.contains('aapl_usdt')),
      isTrue,
    );
  });

  test('合约推送先于目录时不发空榜，目录返回后直接带上交易对', () async {
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final listener = _FavoriteListener();
    final follow = _follow(listener: listener, futuresQuotes: quotes);
    addTearDown(follow.stop);

    follow.start();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'btc_usdt', close: '1')],
      MSXKlineMarketType.uType,
    );
    await _pump();
    expect(listener.futuresRanks, isEmpty);

    quotes.complete([_future('aapl_usdt')]);
    await _pump();

    expect(listener.futuresRanks, isNotEmpty);
    expect(
      listener.futuresRanks.every((ranks) => ranks.hot.contains('aapl_usdt')),
      isTrue,
    );
  });

  test('现货目录失败时不发空榜，已展示的榜单在刷新失败后保持', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final spotRepository = _FailNextSpotQuotes(quotes);
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotRepository: spotRepository,
    );
    addTearDown(follow.stop);

    follow.start();
    quotes.completeError(StateError('quotes failed'));
    await _pump();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'btc_usdt', close: '1'),
    ]);
    expect(listener.spotRanks, isEmpty);
    expect(listener.spotRankFailures, 1);

    final retry = Completer<List<MSXSpotQuotaListModel>>();
    spotRepository.pending = retry;
    follow.reloadSpotQuotes();
    retry.complete([_spot('aapl_usdt')]);
    await _pump();
    expect(listener.spotRanks, isNotEmpty);
    final published = listener.spotRanks.length;

    spotRepository.fail = true;
    follow.reloadSpotQuotes();
    await _pump();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'other_usdt', close: '2'),
    ]);

    expect(listener.spotRanks.length, greaterThan(published));
    expect(
      listener.spotRanks.every((ranks) => ranks.hot.contains('aapl_usdt')),
      isTrue,
    );
    expect(listener.spotRankFailures, 1);
  });

  test('合约目录失败时不发空榜，已展示的榜单在刷新失败后保持', () async {
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final futuresRepository = _FailNextFuturesQuotes(quotes);
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresRepository: futuresRepository,
    );
    addTearDown(follow.stop);

    follow.start();
    quotes.completeError(StateError('quotes failed'));
    await _pump();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'btc_usdt', close: '1')],
      MSXKlineMarketType.uType,
    );
    expect(listener.futuresRanks, isEmpty);
    expect(listener.futuresRankFailures, 1);

    final retry = Completer<List<MSXFuturesQuotaListBean>>();
    futuresRepository.pending = retry;
    follow.reloadFuturesQuotes();
    retry.complete([_future('aapl_usdt')]);
    await _pump();
    expect(listener.futuresRanks, isNotEmpty);
    final published = listener.futuresRanks.length;

    futuresRepository.fail = true;
    follow.reloadFuturesQuotes();
    await _pump();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'other_usdt', close: '2')],
      MSXKlineMarketType.uType,
    );

    expect(listener.futuresRanks.length, greaterThan(published));
    expect(
      listener.futuresRanks.every((ranks) => ranks.hot.contains('aapl_usdt')),
      isTrue,
    );
    expect(listener.futuresRankFailures, 1);
  });

  test('已展示的合约自选在刷新失败后保持原列表', () async {
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresQuotes: quotes,
      futuresStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    quotes.complete([
      _future('aapl_usdt'),
      _future('jpm_usdt'),
    ]);
    first.complete(['jpm_usdt']);
    await _pump();
    expect(listener.futuresFavorites.single.symbols, ['jpm_usdt']);

    follow.reloadFuturesFavorites();
    second.completeError(StateError('refresh failed'));
    await _pump();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'other_usdt', close: '2')],
      MSXKlineMarketType.uType,
    );

    expect(listener.futuresFavorites, hasLength(2));
    expect(listener.futuresFavorites.last.symbols, ['jpm_usdt']);
    expect(listener.futuresFavorites.last.isOptionalEmpty, isFalse);
  });

  test('现货收藏名单已返回但目录失败时通知自选失败，重试后展示自选', () async {
    // 回归：首次安装网络未就绪，收藏名单（未登录走本地）先成功、目录接口失败，
    // 旧逻辑因名单已就绪不通知失败，自选一直停在骨架屏且没有重试入口。
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final spotRepository = _FailNextSpotQuotes(quotes)..fail = true;
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotRepository: spotRepository,
      spotStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    first.complete(['jpm_usdt']);
    await _pump();

    expect(listener.spotFavorites, isEmpty);
    expect(listener.spotFavoriteFailures, 1);
    expect(listener.spotRankFailures, 1);

    // 用户点重试：网络恢复后重新拉收藏和目录，自选正常展示。
    spotRepository.fail = false;
    quotes.complete([_spot('aapl_usdt'), _spot('jpm_usdt')]);
    follow.reloadSpotFavorites();
    second.complete(['jpm_usdt']);
    await _pump();

    expect(listener.spotFavorites, isNotEmpty);
    expect(listener.spotFavorites.last.symbols, ['jpm_usdt']);
    expect(listener.spotFavorites.last.isOptionalEmpty, isFalse);
  });

  test('合约收藏名单已返回但目录失败时通知自选失败，重试后展示自选', () async {
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final futuresRepository = _FailNextFuturesQuotes(quotes)..fail = true;
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresRepository: futuresRepository,
      futuresStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    first.complete(['jpm_usdt']);
    await _pump();

    expect(listener.futuresFavorites, isEmpty);
    expect(listener.futuresFavoriteFailures, 1);
    expect(listener.futuresRankFailures, 1);

    futuresRepository.fail = false;
    quotes.complete([_future('aapl_usdt'), _future('jpm_usdt')]);
    follow.reloadFuturesFavorites();
    second.complete(['jpm_usdt']);
    await _pump();

    expect(listener.futuresFavorites, isNotEmpty);
    expect(listener.futuresFavorites.last.symbols, ['jpm_usdt']);
  });

  test('被顶掉的现货自选目录失败时不通知失败，由最新一次请求决定状态', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: quotes,
      spotStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    first.complete(['jpm_usdt']);
    await _pump();
    // 第一次请求正在等目录时被新请求顶掉。
    follow.reloadSpotFavorites();
    quotes.completeError(StateError('catalog failed'));
    await _pump();

    expect(listener.spotFavoriteFailures, 0);
  });

  test('被顶掉的合约自选目录失败时不通知失败', () async {
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresQuotes: quotes,
      futuresStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    first.complete(['jpm_usdt']);
    await _pump();
    follow.reloadFuturesFavorites();
    quotes.completeError(StateError('catalog failed'));
    await _pump();

    expect(listener.futuresFavoriteFailures, 0);
  });

  test('现货自选重试后目录仍失败时再次通知失败，不发布空列表', () async {
    // 用户点重试但网络仍不可用：界面要继续停在失败态并保留重试入口，不能回到骨架屏。
    final spotRepository = _FailNextSpotQuotes(Completer())..fail = true;
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotRepository: spotRepository,
      spotStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    first.complete(['jpm_usdt']);
    await _pump();
    expect(listener.spotFavoriteFailures, 1);

    follow.reloadSpotFavorites();
    second.complete(['jpm_usdt']);
    await _pump();

    expect(listener.spotFavoriteFailures, 2);
    expect(listener.spotFavorites, isEmpty);
  });

  test('合约自选重试后目录仍失败时再次通知失败，不发布空列表', () async {
    final futuresRepository = _FailNextFuturesQuotes(Completer())..fail = true;
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresRepository: futuresRepository,
      futuresStarSteps: [first, second],
    );
    addTearDown(follow.stop);

    follow.start();
    first.complete(['jpm_usdt']);
    await _pump();
    expect(listener.futuresFavoriteFailures, 1);

    follow.reloadFuturesFavorites();
    second.complete(['jpm_usdt']);
    await _pump();

    expect(listener.futuresFavoriteFailures, 2);
    expect(listener.futuresFavorites, isEmpty);
  });

  test('首页停止跟随后才到达的目录失败不通知界面', () async {
    // 离开首页后旧请求失败，不能把已经销毁或不可见的界面切到失败态。
    final spotQuotes = Completer<List<MSXSpotQuotaListModel>>();
    final futuresQuotes = Completer<List<MSXFuturesQuotaListBean>>();
    final spotStars = Completer<List<String>>();
    final futuresStars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: spotQuotes,
      futuresQuotes: futuresQuotes,
      spotStars: spotStars,
      futuresStars: futuresStars,
    );

    follow.start();
    spotStars.complete(['jpm_usdt']);
    futuresStars.complete(['jpm_usdt']);
    await _pump();
    follow.stop();
    spotQuotes.completeError(StateError('catalog failed'));
    futuresQuotes.completeError(StateError('catalog failed'));
    await _pump();

    expect(listener.spotFavoriteFailures, 0);
    expect(listener.futuresFavoriteFailures, 0);
    expect(listener.spotFavorites, isEmpty);
    expect(listener.futuresFavorites, isEmpty);
  });
}

MSXRwaHomeMarketFollow _follow({
  required _FavoriteListener listener,
  Completer<List<MSXSpotQuotaListModel>>? spotQuotes,
  MSXRwaSpotQuotaRepository? spotRepository,
  Completer<List<String>>? spotStars,
  List<Completer<List<String>>>? spotStarSteps,
  Completer<List<MSXFuturesQuotaListBean>>? futuresQuotes,
  MSXRwaFuturesQuotaRepository? futuresRepository,
  Completer<List<String>>? futuresStars,
  List<Completer<List<String>>>? futuresStarSteps,
}) {
  return MSXRwaHomeMarketFollow(
    listener: listener,
    spotRepository:
        spotRepository ?? _DelayedSpotQuotes(spotQuotes ?? Completer()),
    futuresRepository: futuresRepository ??
        _DelayedFuturesQuotes(futuresQuotes ?? Completer()),
    spotStars: MSXRwaSpotStarRepository(
      client: spotStarSteps == null
          ? _SpotStarClient(spotStars ?? Completer())
          : _SequenceSpotStarClient(spotStarSteps),
      local: MSXRwaOptionalRepository(
        market: MSXRwaOptionalMarket.spot,
        storage: _MemoryOptionalStorage(),
      ),
      isLoggedIn: () => true,
    ),
    futuresStars: MSXRwaFuturesStarRepository(
      client: futuresStarSteps == null
          ? _FuturesStarClient(futuresStars ?? Completer())
          : _SequenceFuturesStarClient(futuresStarSteps),
      local: MSXRwaOptionalRepository(
        market: MSXRwaOptionalMarket.futures,
        storage: _MemoryOptionalStorage(),
      ),
      isLoggedIn: () => true,
    ),
    spotTickers: _FakeTickers(),
    futuresTickers: _FakeTickers(),
  );
}

Future<void> _pump() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

MSXSpotQuotaListModel _spot(String symbol) {
  return MSXSpotQuotaListModel(
    symbol: symbol,
    displayLevel: 'FULL',
    isOnLine: true,
    state: 'ONLINE',
    realClose: '1',
    realCr: '0.01',
  );
}

MSXFuturesQuotaListBean _future(String symbol) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    isDisplay: true,
    contractType: 'PERPETUAL',
    deliveryDate: 0,
    labels: const [],
  );
}

class _FavoriteSnapshot {
  const _FavoriteSnapshot({
    required this.symbols,
    required this.isOptionalEmpty,
  });

  final List<String> symbols;
  final bool isOptionalEmpty;
}

class _RankSnapshot {
  const _RankSnapshot({required this.hot});

  final List<String> hot;
}

class _FavoriteListener implements MSXRwaHomeMarketListener {
  final List<_FavoriteSnapshot> spotFavorites = [];
  final List<_FavoriteSnapshot> futuresFavorites = [];
  final List<_RankSnapshot> spotRanks = [];
  final List<_RankSnapshot> futuresRanks = [];
  var spotRankFailures = 0;
  var futuresRankFailures = 0;
  var spotFavoriteFailures = 0;
  var futuresFavoriteFailures = 0;

  @override
  void didReceiveRwaSpotRankings(MSXRwaHomeSpotRanks ranks) {
    spotRanks.add(_RankSnapshot(
      hot: [for (final item in ranks.hot) item.symbol ?? ''],
    ));
  }

  @override
  void didReceiveRwaFuturesRankings(MSXRwaHomeFuturesRanks ranks) {
    futuresRanks.add(_RankSnapshot(
      hot: [for (final item in ranks.hot) item.symbol ?? ''],
    ));
  }

  @override
  void didReceiveRwaSpotFavorites(
    List<MSXSpotQuotaListModel> list,
    bool isOptionalEmpty,
  ) {
    spotFavorites.add(_FavoriteSnapshot(
      symbols: [for (final item in list) item.symbol ?? ''],
      isOptionalEmpty: isOptionalEmpty,
    ));
  }

  @override
  void didReceiveRwaFuturesFavorites(
    List<MSXFuturesQuotaListBean> list,
    bool isOptionalEmpty,
  ) {
    futuresFavorites.add(_FavoriteSnapshot(
      symbols: [for (final item in list) item.symbol ?? ''],
      isOptionalEmpty: isOptionalEmpty,
    ));
  }

  @override
  void didFailRwaSpotRanks() {
    spotRankFailures++;
  }

  @override
  void didFailRwaFuturesRanks() {
    futuresRankFailures++;
  }

  @override
  void didFailRwaSpotFavorites() {
    spotFavoriteFailures++;
  }

  @override
  void didFailRwaFuturesFavorites() {
    futuresFavoriteFailures++;
  }
}

class _FailNextSpotQuotes extends MSXRwaSpotQuotaRepository {
  _FailNextSpotQuotes(this.pending);

  Completer<List<MSXSpotQuotaListModel>> pending;
  var fail = false;

  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    if (fail) {
      return Future<List<MSXSpotQuotaListModel>>.error(
        StateError('reload failed'),
      );
    }
    return pending.future;
  }
}

class _FailNextFuturesQuotes extends MSXRwaFuturesQuotaRepository {
  _FailNextFuturesQuotes(this.pending);

  Completer<List<MSXFuturesQuotaListBean>> pending;
  var fail = false;

  @override
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    if (fail) {
      return Future<List<MSXFuturesQuotaListBean>>.error(
        StateError('reload failed'),
      );
    }
    return pending.future;
  }
}

class _DelayedSpotQuotes extends MSXRwaSpotQuotaRepository {
  _DelayedSpotQuotes(this.pending);

  final Completer<List<MSXSpotQuotaListModel>> pending;

  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    return pending.future;
  }
}

class _DelayedFuturesQuotes extends MSXRwaFuturesQuotaRepository {
  _DelayedFuturesQuotes(this.pending);

  final Completer<List<MSXFuturesQuotaListBean>> pending;

  @override
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    return pending.future;
  }
}

class _FakeTickers implements MSXTickersRepo {
  @override
  MSXTickersListener? delegate;

  @override
  void startTickerFollow() {}

  @override
  void stopTickerFollow() {}
}

class _SpotStarClient implements MSXRwaSpotStarClient {
  _SpotStarClient(this.pending);

  final Completer<List<String>> pending;

  @override
  Future<List<String>> list() => pending.future;

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async {}
}

class _FuturesStarClient implements MSXRwaFuturesStarClient {
  _FuturesStarClient(this.pending);

  final Completer<List<String>> pending;

  @override
  Future<List<String>> list() => pending.future;

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async {}
}

/// 按调用顺序返回不同的自选结果，用来模拟后一次请求顶掉前一次。
class _SequenceSpotStarClient implements MSXRwaSpotStarClient {
  _SequenceSpotStarClient(this.steps);

  final List<Completer<List<String>>> steps;
  var _index = 0;

  @override
  Future<List<String>> list() {
    if (_index >= steps.length) {
      throw StateError('unexpected spot star request');
    }
    return steps[_index++].future;
  }

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async {}
}

class _SequenceFuturesStarClient implements MSXRwaFuturesStarClient {
  _SequenceFuturesStarClient(this.steps);

  final List<Completer<List<String>>> steps;
  var _index = 0;

  @override
  Future<List<String>> list() {
    if (_index >= steps.length) {
      throw StateError('unexpected futures star request');
    }
    return steps[_index++].future;
  }

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async {}
}

class _MemoryOptionalStorage implements MSXRwaOptionalStorage {
  final Map<MSXRwaOptionalMarket, List<String>> _values = {};

  @override
  List<String> read(MSXRwaOptionalMarket market) {
    return List<String>.from(_values[market] ?? const []);
  }

  @override
  void write(MSXRwaOptionalMarket market, List<String> symbols) {
    _values[market] = List<String>.from(symbols);
  }
}
