import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_api.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_display.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';

void main() {
  final previousConfig = Global.channelConfigModel;

  tearDown(() {
    Global.channelConfigModel = previousConfig;
  });

  test('preIpo sits after new funding and matches pre_ipo', () {
    Global.channelConfigModel = null;
    final tabs = MSXWalletTabHelper.visibleTabs;
    expect(tabs[tabs.length - 2], MSXWalletMainTab.newFunding);
    expect(tabs.last, MSXWalletMainTab.preIpo);
    expect(
      MSXWalletTabHelper.fromFinanceEventType('pre_ipo'),
      MSXWalletMainTab.preIpo,
    );
    expect(
      MSXWalletTabHelper.walletTypeToIndex(WALLET_PRE_IPO),
      MSXWalletTabHelper.indexOf(MSXWalletMainTab.preIpo),
    );
  });

  test('preIpo stays last when the other asset tabs are visible', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(
        hideFutures: false,
        hideStock: false,
        hideWealthManagement: false,
        hideOnChain: false,
        hideFunds: false,
      ),
    );
    final tabs = MSXWalletTabHelper.visibleTabs;
    final fundingIndex = tabs.indexOf(MSXWalletMainTab.newFunding);
    expect(tabs[fundingIndex + 1], MSXWalletMainTab.preIpo);
    expect(tabs.last, MSXWalletMainTab.preIpo);
  });

  test('missing amounts stay as dashes instead of zero', () {
    expect(MSXPreIpoDisplay.headerAmount, '--');
    expect(MSXPreIpoDisplay.fiatAmount, '--');
    expect(MSXPreIpoDisplay.headerAmount, isNot('0'));
    expect(MSXPreIpoDisplay.fiatAmount, isNot('0.00'));
  });

  test('valuation keeps the server usdt and btc amounts, including zero', () {
    final priced = MSXPreIpoValuation.tryParse({
      'currency': 'USDT',
      'totalValuation': '123.45',
      'totalUsdtAmount': '123.45',
      'totalBtcAmount': '0.002',
      'unpricedAssetCount': 0,
    });
    expect(priced, isNotNull);
    expect(priced!.totalValuation, '123.45');
    expect(priced.totalUsdtAmount, '123.45');
    expect(priced.totalBtcAmount, '0.002');
    expect(priced.unpricedAssetCount, 0);

    final empty = MSXPreIpoValuation.tryParse({
      'currency': 'USDT',
      'totalValuation': '0',
      'unpricedAssetCount': 0,
      'totalUsdtAmount': '0',
      'totalBtcAmount': '0',
    });
    expect(empty!.totalUsdtAmount, '0');
    expect(empty.totalBtcAmount, '0');
    expect(empty.unpricedAssetCount, 0);

    final partial = MSXPreIpoValuation.tryParse({
      'currency': 'usdt',
      'totalValuation': '2737650',
      'totalUsdtAmount': '2737650',
      'totalBtcAmount': '12.5',
      'unpricedAssetCount': '3',
    });
    expect(partial!.totalUsdtAmount, '2737650');
    expect(partial.totalBtcAmount, '12.5');
    expect(partial.unpricedAssetCount, 3);
  });

  test('valuation rejects amounts that must not be shown as zero', () {
    expect(MSXPreIpoValuation.tryParse(null), isNull);
    expect(
      MSXPreIpoValuation.tryParse({
        'currency': 'USDT',
        'totalValuation': '1',
        'totalBtcAmount': '1',
        'unpricedAssetCount': 0,
      }),
      isNull,
    );
    expect(
      MSXPreIpoValuation.tryParse({
        'currency': 'USDT',
        'totalValuation': '1',
        'totalUsdtAmount': 'abc',
        'totalBtcAmount': '1',
        'unpricedAssetCount': 0,
      }),
      isNull,
    );
    expect(
      MSXPreIpoValuation.tryParse({
        'currency': 'USDT',
        'totalValuation': '1',
        'totalUsdtAmount': '1',
        'totalBtcAmount': '',
        'unpricedAssetCount': 0,
      }),
      isNull,
    );
    expect(
      MSXPreIpoValuation.tryParse({
        'currency': 'BTC',
        'totalValuation': '1',
        'totalUsdtAmount': '1',
        'totalBtcAmount': '1',
        'unpricedAssetCount': 0,
      }),
      isNull,
    );
    expect(
      MSXPreIpoValuation.tryParse({
        'currency': 'USDT',
        'totalValuation': '1',
        'totalUsdtAmount': '1',
        'totalBtcAmount': '1',
        'unpricedAssetCount': -1,
      }),
      isNull,
    );
  });

  test('empty lists stay empty', () {
    expect(
      MSXPreIpoDisplay.visibleHoldings(
        items: const [],
        hideZeroBalance: true,
        searchKeyword: 'sol',
      ),
      isEmpty,
    );
    expect(
      MSXPreIpoDisplay.visibleSubscribes(
        items: const [],
        hideZeroBalance: false,
        searchKeyword: '',
      ),
      isEmpty,
    );
    expect(
      MSXPreIpoDisplay.visibleRedeems(
        items: const [],
        hideZeroBalance: false,
        searchKeyword: '',
      ),
      isEmpty,
    );
  });

  test('hides zero balances and searches symbol or order id', () {
    final holdings = MSXPreIpoDisplay.visibleHoldings(
      items: const [
        MSXPreIpoHolding(
          symbol: 'SOL0005',
          status: MSXPreIpoAssetStatus.redeemable,
          latestPrice: '0',
          quantity: '200',
          valuation: '0',
          floatingPnl: '0',
          floatingPnlRate: '0%',
          balance: '200',
          costPrice: '1',
        ),
        MSXPreIpoHolding(
          symbol: 'SOL0002',
          status: MSXPreIpoAssetStatus.redeemable,
          latestPrice: '20',
          quantity: '200',
          valuation: '4000',
          floatingPnl: '3800',
          floatingPnlRate: '1900%',
          balance: '0',
          costPrice: '1',
        ),
      ],
      hideZeroBalance: true,
      searchKeyword: 'sol0005',
    );
    expect(holdings.map((item) => item.symbol), ['SOL0005']);

    final subscribes = MSXPreIpoDisplay.visibleSubscribes(
      items: const [
        MSXPreIpoSubscribeOrder(
          symbol: 'SOL0005',
          amount: '1000.00',
          price: '1.00',
          confirmedShares: '200',
          unallocatedAmount: '800.00',
          orderId: 'IPO-2026092005401835',
          time: '2026/09/20 13:40:18',
        ),
        MSXPreIpoSubscribeOrder(
          symbol: 'SOL0004',
          amount: '0',
          price: '1.00',
          confirmedShares: '0',
          unallocatedAmount: '0',
          orderId: 'IPO-ZERO',
          time: '2026/09/20 13:40:18',
        ),
      ],
      hideZeroBalance: true,
      searchKeyword: 'IPO-2026092005401835',
    );
    expect(subscribes.map((item) => item.orderId), ['IPO-2026092005401835']);

    final redeems = MSXPreIpoDisplay.visibleRedeems(
      items: const [
        MSXPreIpoRedeemOrder(
          symbol: 'SOL0004',
          amount: '1942.36',
          price: '10.00',
          fee: '21.64',
          orderId: 'IPO-2026092304365497',
          time: '2026/09/23 12:36:54',
        ),
        MSXPreIpoRedeemOrder(
          symbol: 'SOL0003',
          amount: '0.00',
          price: '10.00',
          fee: '0',
          orderId: 'IPO-EMPTY',
          time: '2026/09/23 12:36:54',
        ),
      ],
      hideZeroBalance: false,
      searchKeyword: 'sol0003',
    );
    expect(redeems.map((item) => item.symbol), ['SOL0003']);
  });

  test('unparsed amounts are not treated as zero', () {
    final holdings = MSXPreIpoDisplay.visibleHoldings(
      items: const [
        MSXPreIpoHolding(
          symbol: 'SOL0001',
          status: MSXPreIpoAssetStatus.unknown,
          latestPrice: '',
          quantity: '',
          valuation: '',
          floatingPnl: '',
          floatingPnlRate: '',
          balance: '',
          costPrice: '',
        ),
      ],
      hideZeroBalance: true,
      searchKeyword: '',
    );
    expect(holdings, hasLength(1));
  });

  test('positive pnl is distinct from zero and loss', () {
    expect(MSXPreIpoDisplay.pnlTone('3800'), MSXPreIpoPnlTone.positive);
    expect(MSXPreIpoDisplay.pnlTone('-12.5'), MSXPreIpoPnlTone.negative);
    expect(MSXPreIpoDisplay.pnlTone('0'), MSXPreIpoPnlTone.flat);
    expect(MSXPreIpoDisplay.pnlTone(null), MSXPreIpoPnlTone.flat);
  });

  test('parses the documented asset, subscription and redemption samples', () {
    expect(MSXPreIpoQuery.parameters(), {
      'status': 0,
      'pageIndex': 1,
      'pageSize': 10,
    });

    final assets = MSXPreIpoAssetPage.tryParse({
      'list': [
        {
          'id': 10001,
          'symbol': '',
          'name': '示例产品',
          'price': '100',
          'nowPrice': '100',
          'buyAmtTotal': '0',
          'buyVolTotal': '0',
          'nowValuation': '0',
          'pnl': '12.5',
          'pnlRate': '0.12',
          'status': 4,
          'icon': 'https://cdn/holding.png',
          'icons': {'light': 'https://cdn/light.png', 'dark': ''},
          'ctime': 1792540800000,
        }
      ],
    });
    expect(assets, isNotNull);
    expect(assets!.items.single.symbol, '示例产品');
    expect(assets.items.single.status, MSXPreIpoAssetStatus.redeemable);
    expect(assets.items.single.latestPrice, '100');
    expect(assets.items.single.floatingPnlRate, '0.12');
    expect(assets.items.single.balance, '0');
    expect(assets.items.single.iconUrl, 'https://cdn/holding.png');

    final subscriptions = MSXPreIpoSubscriptionPage.tryParse({
      'list': [
        {
          'name': '示例产品',
          'ctime': 1792540800000,
          'orderNo': 'IPO-DEMO-0001',
          'price': '100',
          'amount': '0',
          'ballot_vol': '0',
        }
      ],
    });
    expect(subscriptions!.items.single.symbol, '示例产品');
    expect(subscriptions.items.single.confirmedShares, '0');
    expect(subscriptions.items.single.unallocatedAmount, '0');
    expect(subscriptions.items.single.iconUrl, isNull);
    expect(subscriptions.items.single.orderId, 'IPO-DEMO-0001');
    expect(
      subscriptions.items.single.time,
      matches(RegExp(r'^\d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2}$')),
    );

    final redemptions = MSXPreIpoRedemptionPage.tryParse({
      'list': [
        {
          'name': '示例产品',
          'redemptionTime': 0,
          'orderNo': 'IPO-DEMO-0001',
          'amount': '0',
          'price': '0',
          'relatedFees': '0',
          'currentStatus': 5,
        }
      ],
    });
    expect(redemptions!.items.single.time, '--');
    expect(redemptions.items.single.fee, '0');
  });

  test('asset status 5 maps to ended from both list and raw values', () {
    expect(MSXPreIpoDisplay.assetStatus(5), MSXPreIpoAssetStatus.ended);
    expect(MSXPreIpoDisplay.assetStatus('5'), MSXPreIpoAssetStatus.ended);
    expect(MSXPreIpoDisplay.assetStatus(6), MSXPreIpoAssetStatus.unknown);

    final assets = MSXPreIpoAssetPage.tryParse({
      'list': [
        {
          'id': 10002,
          'symbol': '',
          'name': '示例产品',
          'price': '1',
          'nowPrice': '0',
          'buyAmtTotal': '200',
          'buyVolTotal': '200',
          'nowValuation': '0',
          'pnl': '0',
          'pnlRate': '0',
          'status': 5,
          'icon': '',
          'ctime': 1792540800000,
        }
      ],
    });
    expect(assets!.items.single.status, MSXPreIpoAssetStatus.ended);
  });

  test('a bad list stays failed instead of becoming empty', () {
    expect(MSXPreIpoAssetPage.tryParse({'list': 'bad'}), isNull);
    expect(
      MSXPreIpoSubscriptionPage.tryParse({
        'list': [
          {'name': '示例产品', 'amount': 'nope', 'price': '1', 'ballot_vol': '1'}
        ],
      }),
      isNull,
    );
    expect(MSXPreIpoRedemptionPage.tryParse({'list': []})!.items, isEmpty);
    expect(MSXPreIpoDisplay.assetStatus(9), MSXPreIpoAssetStatus.unknown);
    expect(MSXPreIpoDisplay.assetStatus(1), MSXPreIpoAssetStatus.pendingOpen);
    expect(MSXPreIpoDisplay.headerAmount, '--');
  });

  test('icon falls back from logo to theme icons', () {
    expect(
      MSXPreIpoDisplay.iconUrl(
        logo: ' https://cdn/logo.png ',
        icons: {
          'light': 'https://cdn/light.png',
          'dark': 'https://cdn/dark.png'
        },
      ),
      'https://cdn/logo.png',
    );
    expect(
      MSXPreIpoDisplay.iconUrl(
        logo: '',
        icons: {
          'light': 'https://cdn/light.png',
          'dark': 'https://cdn/dark.png'
        },
      ),
      'https://cdn/light.png',
    );
    expect(
      MSXPreIpoDisplay.iconUrl(
        logo: null,
        icons: {'light': ' ', 'dark': 'https://cdn/dark.png'},
      ),
      'https://cdn/dark.png',
    );
    expect(
      MSXPreIpoDisplay.iconUrl(logo: '', icons: {'light': '', 'dark': ''}),
      isNull,
    );
  });

  test('unallocated amount is subscription minus confirmed shares', () {
    expect(MSXPreIpoDisplay.unallocatedAmount('100', '0'), '100');
    expect(MSXPreIpoDisplay.unallocatedAmount('1000', '100'), '900');
    expect(MSXPreIpoDisplay.unallocatedAmount('1.2345', '0'), '1.2345');
    expect(MSXPreIpoDisplay.unallocatedAmount('100', 'bad'), '--');

    final page = MSXPreIpoSubscriptionPage.tryParse({
      'count': 25,
      'pageIndex': 1,
      'pageSize': 10,
      'list': [
        {
          'name': '1021-006',
          'logo': '',
          'icons': {'light': '', 'dark': ''},
          'amount': '100',
          'price': '1',
          'ballot_vol': '0',
          'orderNo': 'IPO-20261021152100ad5b04',
          'ctime': 1792567260469,
        }
      ],
    });
    expect(page!.count, 25);
    expect(page.items.single.unallocatedAmount, '100');
    expect(page.items.single.iconUrl, isNull);
    expect(
      MSXPreIpoDisplay.hasNextPage(
        count: page.count,
        pageIndex: 1,
        pageSize: 10,
        itemCount: 10,
      ),
      isTrue,
    );
    expect(
      MSXPreIpoDisplay.hasNextPage(
        count: 25,
        pageIndex: 3,
        pageSize: 10,
        itemCount: 5,
      ),
      isFalse,
    );
    expect(
      MSXPreIpoQuery.parameters(pageIndex: 2),
      {'status': 0, 'pageIndex': 2, 'pageSize': 10},
    );

    final redemption = MSXPreIpoRedemptionPage.tryParse({
      'count': 11,
      'list': [
        {
          'name': '1021-005',
          'amount': '971.18',
          'price': '10',
          'relatedFees': '10.82',
          'orderNo': 'IPO-20261021150128581e43',
          'redemptionTime': 1792566088000,
        }
      ],
    });
    expect(
      redemption!.items.single.time,
      matches(RegExp(r'^\d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2}$')),
    );
    expect(
      MSXPreIpoDisplay.hasNextPage(
        count: redemption.count,
        pageIndex: 1,
        pageSize: 10,
        itemCount: redemption.items.length,
      ),
      isTrue,
    );
  });
}
