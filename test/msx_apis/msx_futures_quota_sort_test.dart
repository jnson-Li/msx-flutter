import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 合约行情列表排序。自选顺序由测试替身返回，不读取收藏缓存。

class _Repo extends MSXFuturesQuotaRepo {
  List<MSXSpotSymbolStar>? optionals;

  @override
  Future<List<MSXSpotSymbolStar>?> getOptionalList({
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
  }) async {
    return optionals;
  }
}

MSXFuturesQuotaListBean _row(
  String? symbol, {
  String? vol,
  String? realClose,
  String? realCr,
  int? index,
  bool? display = true,
}) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    vol: vol,
    realClose: realClose,
    realCr: realCr,
    index: index,
    isDisplay: display,
    deliveryDate: 0,
    labels: const [],
  );
}

void main() {
  final repo = _Repo();

  List<String?> names(List<MSXFuturesQuotaListBean> rows) =>
      rows.map((row) => row.symbol).toList();

  test('名称按字符串升降序，空名称排在最后', () async {
    final rows = [
      _row('eth_usdt'),
      _row(null),
      _row('btc_usdt'),
    ];

    expect(
      names(await repo.sortFuturesQuotaList(
          List.of(rows), MSXQuotaSortTypeEnum.nameUp, false)),
      ['btc_usdt', 'eth_usdt', null],
    );
    expect(
      names(await repo.sortFuturesQuotaList(
          List.of(rows), MSXQuotaSortTypeEnum.nameDown, false)),
      ['eth_usdt', 'btc_usdt', null],
    );
  });

  test('成交额、最新价和涨跌幅的空值排在最后，原始字符串不变', () async {
    final rows = [
      _row('mid', vol: '20', realClose: '20', realCr: '0.2'),
      _row('missing'),
      _row('low', vol: '10', realClose: '10', realCr: '0.1'),
    ];

    for (final type in [
      MSXQuotaSortTypeEnum.volUp,
      MSXQuotaSortTypeEnum.lastUp,
      MSXQuotaSortTypeEnum.crUp,
    ]) {
      final sorted =
          await repo.sortFuturesQuotaList(List.of(rows), type, false);
      expect(names(sorted), ['low', 'mid', 'missing']);
    }
    for (final type in [
      MSXQuotaSortTypeEnum.volDown,
      MSXQuotaSortTypeEnum.lastDown,
      MSXQuotaSortTypeEnum.crDown,
    ]) {
      final sorted =
          await repo.sortFuturesQuotaList(List.of(rows), type, false);
      expect(names(sorted), ['mid', 'low', 'missing']);
    }

    final missing = rows.firstWhere((row) => row.symbol == 'missing');
    expect(missing.vol, isNull);
    expect(missing.realClose, isNull);
    expect(missing.realCr, isNull);
  });

  test('取消排序时按序号升序，空序号排在最后；关闭默认排序时保持原顺序', () async {
    final rows = [
      _row('third', index: 3),
      _row('missing'),
      _row('first', index: 1),
    ];

    expect(
      names(await repo.sortFuturesQuotaList(
          List.of(rows), MSXQuotaSortTypeEnum.none, false)),
      ['first', 'third', 'missing'],
    );
    expect(
      names(await repo.sortFuturesQuotaList(
          List.of(rows), MSXQuotaSortTypeEnum.none, false,
          sortDefault: false)),
      ['third', 'missing', 'first'],
    );
  });

  test('自选取消排序时按收藏顺序保留可展示合约，空收藏返回原列表', () async {
    final rows = [
      _row('btc_usdt', display: true),
      _row('eth_usdt', display: false),
      _row('sol_usdt', display: true),
    ];
    repo.optionals = [
      MSXSpotSymbolStar(symbol: 'sol_usdt'),
      MSXSpotSymbolStar(symbol: 'gone_usdt'),
      MSXSpotSymbolStar(symbol: 'eth_usdt'),
      MSXSpotSymbolStar(symbol: 'btc_usdt'),
    ];

    expect(
      names(await repo.sortFuturesQuotaList(
          List.of(rows), MSXQuotaSortTypeEnum.none, true)),
      ['sol_usdt', 'btc_usdt'],
    );

    repo.optionals = const [];
    expect(
      names(await repo.sortFuturesQuotaList(
          List.of(rows), MSXQuotaSortTypeEnum.none, true)),
      ['btc_usdt', 'eth_usdt', 'sol_usdt'],
    );

    repo.optionals = null;
    expect(
      names(await repo.sortFuturesQuotaList(
          List.of(rows), MSXQuotaSortTypeEnum.none, true)),
      ['btc_usdt', 'eth_usdt', 'sol_usdt'],
    );
  });
}
