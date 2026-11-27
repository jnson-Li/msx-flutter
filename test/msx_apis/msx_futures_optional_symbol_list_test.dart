import 'package:dartx/dartx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 合约自选列表组装。目录和自选直接传入，不读取缓存，也不访问网络。

MSXFuturesSymbolModel _config(
  String symbol, {
  bool display = true,
  String base = 'btc',
}) {
  return MSXFuturesSymbolModel.fromMap({
    'symbol': symbol,
    'isDisplay': display,
    'baseCoin': base,
    'quoteCoin': 'usdt',
    'contractType': 'PERPETUAL',
  });
}

Future<Pair<bool?, List<MSXFuturesQuotaListBean>>> _load(
  MSXFuturesQuotaRepo repo, {
  required List<MSXFuturesSymbolModel> configs,
  required List<MSXSpotSymbolStar>? optionals,
  required bool useProvidedOptionals,
}) {
  return repo.obtainTypeSymbolList(
    quotaBean: MSXQuotaItemModel(id: MSXQuotaItemIdEnum.optional.value),
    uFutures: true,
    isOptional: true,
    currentIndex: 0,
    configs: configs,
    optionals: optionals,
    useProvidedOptionals: useProvidedOptionals,
    logoOf: (currency) => currency == 'btc' ? 'btc-logo' : null,
  );
}

void main() {
  final repo = MSXFuturesQuotaRepo();

  test('已选自选按收藏顺序保留可展示合约，跳过隐藏和没有配置的交易对', () async {
    final result = await _load(
      repo,
      configs: [
        _config('btc_usdt'),
        _config('eth_usdt', base: 'eth'),
        _config('sol_usdt', base: 'sol'),
      ],
      optionals: [
        MSXSpotSymbolStar(symbol: 'eth_usdt'),
        MSXSpotSymbolStar(symbol: 'gone_usdt'),
        MSXSpotSymbolStar(symbol: 'btc_usdt'),
        MSXSpotSymbolStar(symbol: 'sol_usdt'),
      ],
      useProvidedOptionals: true,
    );

    // 不可展示的合约不进入自选结果。
    final configs = [
      _config('btc_usdt', display: false),
      _config('eth_usdt', base: 'eth'),
      _config('sol_usdt', base: 'sol'),
    ];
    final hidden = await _load(
      repo,
      configs: configs,
      optionals: [
        MSXSpotSymbolStar(symbol: 'eth_usdt'),
        MSXSpotSymbolStar(symbol: 'gone_usdt'),
        MSXSpotSymbolStar(symbol: 'btc_usdt'),
        MSXSpotSymbolStar(symbol: 'sol_usdt'),
      ],
      useProvidedOptionals: true,
    );

    expect(result.first, isNull);
    expect(result.second.map((item) => item.symbol), [
      'eth_usdt',
      'btc_usdt',
      'sol_usdt',
    ]);
    expect(result.second.map((item) => item.index), [0, 2, 3]);
    expect(result.second.every((item) => item.isOptional == true), isTrue);
    expect(result.second[1].logo, 'btc-logo');
    expect(result.second[0].logo, isNull);

    expect(hidden.first, isNull);
    expect(hidden.second.map((item) => item.symbol), ['eth_usdt', 'sol_usdt']);
  });

  test('自选为空或没有自选记录时，按默认币对顺序推荐目录里存在的合约', () async {
    final configs = [
      _config('sol_usdt', base: 'sol'),
      _config('doge_usdt', base: 'doge'),
      _config('btc_usdt'),
    ];

    final empty = await _load(
      repo,
      configs: configs,
      optionals: const [],
      useProvidedOptionals: true,
    );
    final missing = await _load(
      repo,
      configs: configs,
      optionals: null,
      useProvidedOptionals: true,
    );

    expect(empty.first, isTrue);
    expect(missing.first, isTrue);
    expect(empty.second.map((item) => item.symbol), ['btc_usdt', 'sol_usdt']);
    expect(missing.second.map((item) => item.symbol), ['btc_usdt', 'sol_usdt']);
    expect(empty.second.map((item) => item.index), [2, 0]);
    expect(empty.second.every((item) => item.isOptional == false), isTrue);
    expect(empty.second.first.logo, 'btc-logo');
  });
}
