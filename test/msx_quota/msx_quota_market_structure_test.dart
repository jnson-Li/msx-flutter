import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_quota_tabs.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_quota/msx_quota_open_target.dart';

void main() {
  final plates = [
    CexFuturesPlate(
      id: 1,
      parentId: 0,
      level: 1,
      plate: 'U本位',
      plateCode: 'U_BASED',
      subPlates: [
        CexFuturesPlate(
          id: 11,
          parentId: 1,
          level: 2,
          plate: '热门',
          plateCode: 'HOT',
        ),
      ],
    ),
    CexFuturesPlate(
      id: 2,
      parentId: 0,
      level: 1,
      plate: '币本位',
      plateCode: 'C_BASED',
    ),
  ];

  MSXQuotaItemModel allTab() {
    return MSXQuotaItemModel(name: '全部', id: MSXQuotaItemIdEnum.all.value);
  }

  MSXQuotaItemModel optionalTab() {
    return MSXQuotaItemModel(
      name: '自选',
      id: MSXQuotaItemIdEnum.optional.value,
    );
  }

  test('market futures puts all before api plates and keeps child plates', () {
    final tabs = buildMSXFuturesQuotaTabs(
      plates: plates,
      isPopup: false,
      allTab: allTab(),
    );

    expect(tabs.map((tab) => tab.name), ['全部', 'U本位', '币本位']);
    expect(tabs.first.id, MSXQuotaItemIdEnum.all.value);
    expect(tabs[1].subplates?.map((tab) => tab.name), ['热门']);
    expect(
      tabs[1].subplates?.any((tab) => tab.id == MSXQuotaItemIdEnum.all.value),
      isFalse,
    );
  });

  test('futures popup puts favorites and all before first-level plates', () {
    final tabs = buildMSXFuturesQuotaTabs(
      plates: plates,
      isPopup: true,
      allTab: allTab(),
      optionalTab: optionalTab(),
    );

    expect(tabs.map((tab) => tab.name), ['自选', '全部', 'U本位', '币本位']);
    expect(tabs[2].subplates?.map((tab) => tab.name), ['热门']);
    expect(
      tabs[2].subplates?.any((tab) => tab.id == MSXQuotaItemIdEnum.all.value),
      isFalse,
    );
  });

  test('empty futures plates still expose all on the market page', () {
    final tabs = buildMSXFuturesQuotaTabs(
      plates: const [],
      isPopup: false,
      allTab: allTab(),
    );

    expect(tabs.map((tab) => tab.id), [MSXQuotaItemIdEnum.all.value]);
  });

  test('empty futures popup still exposes favorites and all', () {
    final tabs = buildMSXFuturesQuotaTabs(
      plates: const [],
      isPopup: true,
      allTab: allTab(),
      optionalTab: optionalTab(),
    );

    expect(tabs.map((tab) => tab.name), ['自选', '全部']);
  });

  test('futures all jump lands on the all tab for market and popup', () {
    final market = buildMSXFuturesQuotaTabs(
      plates: plates,
      isPopup: false,
      allTab: allTab(),
    );
    final popup = buildMSXFuturesQuotaTabs(
      plates: plates,
      isPopup: true,
      allTab: allTab(),
      optionalTab: optionalTab(),
    );

    expect(
      msxFuturesQuotaTabIndex(
        tabs: market,
        secondTab: 'U_BASED',
        thirdTab: 'all',
      ),
      0,
    );
    expect(
      msxFuturesQuotaTabIndex(
        tabs: market,
        secondTab: 'usd-m',
        thirdTab: null,
      ),
      1,
    );
    expect(
      msxFuturesQuotaTabIndex(
        tabs: popup,
        secondTab: 'U_BASED',
        thirdTab: 'all',
      ),
      1,
    );
    expect(
      msxFuturesQuotaTabIndex(
        tabs: popup,
        secondTab: 'U_BASED',
        thirdTab: null,
      ),
      2,
    );
  });

  test('rwa futures popup matches spot order: favorites, all, plates', () {
    final source = [
      MSXQuotaItemModel(name: '美股', id: '1', plateCode: 'US'),
      MSXQuotaItemModel(name: '热门', id: '2', plateCode: 'HOT'),
    ];

    final market = msxRwaFuturesQuotaTabs(
      plates: source,
      allTabName: '全部',
      isPopup: false,
    );
    final popup = msxRwaFuturesQuotaTabs(
      plates: source,
      allTabName: '全部',
      isPopup: true,
    );
    final onlyAll = msxRwaFuturesQuotaTabs(
      plates: [
        MSXQuotaItemModel(name: '全部', id: msxRwaFuturesAllPlateId),
      ],
      allTabName: '全部',
      isPopup: false,
    );

    expect(market.map((tab) => tab.name), ['全部', '美股', '热门']);
    expect(market.first.id, msxRwaFuturesAllPlateId);
    expect(popup.map((tab) => tab.id), [
      MSXQuotaItemIdEnum.optional.value,
      msxRwaFuturesAllPlateId,
      '1',
      '2',
    ]);
    expect(popup[1].name, '全部');
    expect(onlyAll.map((tab) => tab.name), ['全部']);
  });

  test('market open targets follow the new us and crypto hierarchy', () {
    final spot = resolveMSXQuotaOpenTarget(firstTab: 'spot', secondTab: 'all');
    final futures = resolveMSXQuotaOpenTarget(
      firstTab: 'futures',
      secondTab: 'U_BASED',
    );
    final favorite = resolveMSXQuotaOpenTarget(
      firstTab: 'quota',
      secondTab: 'futures',
    );
    final rwaSpot = resolveMSXQuotaOpenTarget(
      firstTab: 'rwaSpot',
      secondTab: null,
    );
    final rwaFavorite = resolveMSXQuotaOpenTarget(
      firstTab: 'quota',
      secondTab: 'rwaFutures',
    );

    expect(spot?.market, MSXQuotaRootMarket.crypto);
    expect(spot?.cryptoTab, 1);
    expect(futures?.cryptoTab, 2);
    expect(favorite?.cryptoTab, 0);
    expect(favorite?.favoriteId, 'futures');
    expect(rwaSpot?.market, MSXQuotaRootMarket.usStock);
    expect(rwaSpot?.usSection, 0);
    expect(rwaSpot?.hotRank, 1);
    expect(rwaFavorite?.hotRank, 0);
    expect(rwaFavorite?.favoriteId, 'rwaFutures');
    // 美股总览：只切到美股的总览，不带热门榜单，也不是加密货币。
    final usStock = resolveMSXQuotaOpenTarget(
      firstTab: 'usStock',
      secondTab: null,
    );
    expect(usStock?.market, MSXQuotaRootMarket.usStock);
    expect(usStock?.rootIndex, 0);
    expect(usStock?.usSection, 0);
    expect(usStock?.hotRank, isNull);
    expect(usStock?.cryptoTab, isNull);
    expect(usStock?.favoriteId, isNull);
    // 原有自选入口仍落到加密货币自选，互不影响。
    expect(
      resolveMSXQuotaOpenTarget(firstTab: 'quota', secondTab: 'spot')?.market,
      MSXQuotaRootMarket.crypto,
    );
    expect(
      resolveMSXQuotaOpenTarget(firstTab: 'stocks', secondTab: null),
      isNull,
    );
    expect(
      resolveMSXQuotaOpenTarget(firstTab: 'quota', secondTab: 'onChain'),
      isNull,
    );
  });
}
