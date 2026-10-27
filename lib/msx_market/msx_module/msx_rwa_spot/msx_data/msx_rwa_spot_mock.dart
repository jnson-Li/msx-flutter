import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

/// RWA 现货二级板块 id。行情页和首页现货榜已改走接口，这里只给合约榜单和空态推荐用。
class MSXRwaSpotPlateId {
  static const all = 'all';
  static const usStock = 'us_stock';
  static const tech = 'tech';
}

/// 一条 mock 行情，以及它所属的板块。
class MSXRwaSpotMockEntry {
  const MSXRwaSpotMockEntry({
    required this.plateIds,
    required this.model,
  });

  final List<String> plateIds;
  final MSXSpotQuotaListModel model;
}

/// 合约首页榜单和空态推荐仍用的本地数据。现货榜单已改走行情接口。
class MSXRwaSpotMock {
  static List<MSXQuotaItemModel> plates() {
    return [
      MSXQuotaItemModel(name: '全部', id: MSXRwaSpotPlateId.all),
      MSXQuotaItemModel(name: '美股', id: MSXRwaSpotPlateId.usStock),
      MSXQuotaItemModel(name: '科技', id: MSXRwaSpotPlateId.tech),
    ];
  }

  static List<MSXRwaSpotMockEntry> entries() {
    return [
      MSXRwaSpotMockEntry(
        plateIds: const [MSXRwaSpotPlateId.usStock, MSXRwaSpotPlateId.tech],
        model: _symbol(
          base: 'aapl',
          displayName: 'AAPL',
          close: '227.18',
          changeRate: '0.52',
          volume: '1823456789',
          weight: 60,
        ),
      ),
      MSXRwaSpotMockEntry(
        plateIds: const [MSXRwaSpotPlateId.usStock, MSXRwaSpotPlateId.tech],
        model: _symbol(
          base: 'google',
          displayName: 'GOOGLE',
          close: '168.42',
          changeRate: '-1.20',
          volume: '956000000',
          weight: 50,
        ),
      ),
      MSXRwaSpotMockEntry(
        plateIds: const [MSXRwaSpotPlateId.usStock, MSXRwaSpotPlateId.tech],
        model: _symbol(
          base: 'msft',
          displayName: 'MSFT',
          close: '428.55',
          changeRate: '0.25',
          volume: '734000000',
          weight: 40,
        ),
      ),
      MSXRwaSpotMockEntry(
        plateIds: const [MSXRwaSpotPlateId.usStock, MSXRwaSpotPlateId.tech],
        model: _symbol(
          base: 'nvda',
          displayName: 'NVDA',
          close: '131.20',
          changeRate: '1.33',
          volume: '2100000000',
          weight: 70,
        ),
      ),
      MSXRwaSpotMockEntry(
        plateIds: const [MSXRwaSpotPlateId.usStock],
        model: _symbol(
          base: 'tsla',
          displayName: 'TSLA',
          close: '248.90',
          changeRate: '-2.83',
          volume: '1500000000',
          weight: 30,
        ),
      ),
      MSXRwaSpotMockEntry(
        plateIds: const [MSXRwaSpotPlateId.usStock],
        model: _symbol(
          base: 'jpm',
          displayName: 'JPM',
          close: '223.15',
          changeRate: '0.33',
          volume: '420000000',
          weight: 20,
        ),
      ),
    ];
  }

  /// 组装成现货列表行使用的字段：名称、USDT 报价、最新价、涨跌幅、成交额、折合价。
  static MSXSpotQuotaListModel _symbol({
    required String base,
    required String displayName,
    required String close,
    required String changeRate,
    required String volume,
    required int weight,
  }) {
    final bool isNegative = changeRate.startsWith('-');
    return MSXSpotQuotaListModel(
      symbol: '${base}_usdt',
      baseCurrency: base,
      quoteCurrency: 'usdt',
      baseCurrencyDisplayName: displayName,
      close: close,
      realClose: close,
      convert: close,
      cr: isNegative ? '$changeRate%' : '+$changeRate%',
      realCr: changeRate,
      vol: volume,
      weight: weight,
      isOnLine: true,
      pricePrecision: 2,
    );
  }
}
