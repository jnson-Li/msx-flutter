import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// RWA 合约板块 id。用来过滤交易对的 plates。
class MSXRwaFuturesPlateId {
  static const usStock = '1';
  static const tech = '11';
  static const hot = '2';
}

/// RWA 合约行情 mock。板块名直接使用中文。
class MSXRwaFuturesMock {
  static List<MSXQuotaItemModel> plates() {
    return [
      MSXQuotaItemModel(
        name: '美股',
        id: MSXRwaFuturesPlateId.usStock,
        plateCode: 'US_STOCK',
        subplates: [
          MSXQuotaItemModel(
            name: '科技',
            id: MSXRwaFuturesPlateId.tech,
            plateCode: 'TECH',
          ),
        ],
      ),
      MSXQuotaItemModel(
        name: '热门',
        id: MSXRwaFuturesPlateId.hot,
        plateCode: 'HOT',
      ),
    ];
  }

  static List<MSXFuturesQuotaListBean> symbols() {
    return [
      _symbol(
        base: 'nvda',
        close: '131.20',
        changeRate: '1.33',
        volume: '2100000000',
        index: 0,
        plateIds: const [
          MSXRwaFuturesPlateId.usStock,
          MSXRwaFuturesPlateId.tech,
          MSXRwaFuturesPlateId.hot,
        ],
        labels: const ['HOT'],
      ),
      _symbol(
        base: 'aapl',
        close: '227.18',
        changeRate: '0.52',
        volume: '1823456789',
        index: 1,
        plateIds: const [
          MSXRwaFuturesPlateId.usStock,
          MSXRwaFuturesPlateId.tech,
        ],
      ),
      _symbol(
        base: 'google',
        close: '168.42',
        changeRate: '-1.20',
        volume: '956000000',
        index: 2,
        plateIds: const [
          MSXRwaFuturesPlateId.usStock,
          MSXRwaFuturesPlateId.tech,
        ],
      ),
      _symbol(
        base: 'msft',
        close: '428.55',
        changeRate: '0.25',
        volume: '734000000',
        index: 3,
        plateIds: const [
          MSXRwaFuturesPlateId.usStock,
          MSXRwaFuturesPlateId.tech,
        ],
      ),
      _symbol(
        base: 'tsla',
        close: '248.90',
        changeRate: '-2.83',
        volume: '1500000000',
        index: 4,
        plateIds: const [
          MSXRwaFuturesPlateId.usStock,
          MSXRwaFuturesPlateId.hot,
        ],
      ),
      _symbol(
        base: 'jpm',
        close: '223.15',
        changeRate: '0.33',
        volume: '420000000',
        index: 5,
        plateIds: const [MSXRwaFuturesPlateId.usStock],
      ),
    ];
  }

  /// 字段对齐合约行情列表：永续交易对、最新价、涨跌幅、成交额、折合价、板块归属。
  static MSXFuturesQuotaListBean _symbol({
    required String base,
    required String close,
    required String changeRate,
    required String volume,
    required int index,
    required List<String> plateIds,
    List<String> labels = const [],
  }) {
    final bool isNegative = changeRate.startsWith('-');
    return MSXFuturesQuotaListBean(
      symbol: '${base}_usdt',
      baseCurrency: base,
      quoteCurrency: 'usdt',
      cnName: base.toUpperCase(),
      enName: base.toUpperCase(),
      contractType: 'PERPETUAL',
      isUcontract: true,
      isDisplay: true,
      close: close,
      realClose: close,
      convert: close,
      cr: isNegative ? '$changeRate%' : '+$changeRate%',
      realCr: changeRate,
      vol: volume,
      index: index,
      plates: plateIds,
      pricePrecision: 2,
      deliveryDate: 0,
      labels: labels,
    );
  }
}
