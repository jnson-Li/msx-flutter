import 'dart:convert';
import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

// 普通配置与 RWA 配置（assetType=1）取自测试环境返回，id 和符号互不重叠。
final _spotConfigs = [
  MSXCurrencyConfig(
    id: 3,
    currency: 'usdt',
    displayName: 'USDT',
    fullName: 'TetherUS',
    logo: 'https://fixture.invalid/usdt.svg',
    maxPrecision: 8,
    withdrawStatus: 1,
    isListing: 1,
  ),
  MSXCurrencyConfig(
    id: 212,
    currency: 'nvda2',
    displayName: 'NVDA2',
    maxPrecision: 4,
    isListing: 0,
  ),
];

final _rwaConfigs = [
  MSXCurrencyConfig(
    id: 246,
    currency: 'tsm',
    displayName: 'TSM.M',
    fullName: '台积电',
    logo: 'https://fixture.invalid/tsm.png',
    maxPrecision: 8,
    withdrawStatus: 0,
    isListing: 1,
  ),
  MSXCurrencyConfig(
    id: 228,
    currency: 'wmt',
    displayName: 'WMT.M',
    fullName: '沃尔玛',
    maxPrecision: 6,
    isListing: 1,
  ),
  MSXCurrencyConfig(
    id: 217,
    currency: 'msft',
    displayName: 'MSFT.M',
    fullName: '微软',
    maxPrecision: 8,
    isListing: 0,
  ),
];

MSXFundAccountBalances _fund({String walletBalance = '100'}) {
  return MSXFundAccountBalances.tryParse({
    'totalUsdtAmount': '100',
    'assets': [
      {
        'currency': 'usdt',
        'currencyId': 3,
        'totalAmount': '120',
        'walletBalance': walletBalance,
        'frozen': '20',
      },
    ],
  })!;
}

MSXWalletSpotViewModel _rwa(List<Map<String, dynamic>> assets) {
  return MSXRwaSpotBalanceDisplay.tryParse({
    'totalUsdtAmount': '1000',
    'assets': assets,
  })!;
}

List<String?> _currencies(List<dynamic> models) =>
    models.map((model) => model.coinName as String?).toList();

void main() {
  group('MSXWithdrawBalanceSource 分流', () {
    test('USDT 走资金账户，其他币种走 RWA 现货，忽略大小写和空格', () {
      expect(MSXWithdrawBalanceSource.usesFundAccount('usdt'), isTrue);
      expect(MSXWithdrawBalanceSource.usesFundAccount(' USDT '), isTrue);
      expect(MSXWithdrawBalanceSource.usesFundAccount('tsm'), isFalse);
      expect(MSXWithdrawBalanceSource.usesFundAccount('赎回代币'), isFalse);
      expect(MSXWithdrawBalanceSource.usesFundAccount(null), isFalse);
    });

    test('划转入口只给 USDT，RWA 代币不展示', () {
      expect(MSXWithdrawBalanceSource.showTransferEntry('USDT'), isTrue);
      expect(MSXWithdrawBalanceSource.showTransferEntry('aapl'), isFalse);
      expect(MSXWithdrawBalanceSource.showTransferEntry('赎回代币'), isFalse);
      expect(MSXWithdrawBalanceSource.showTransferEntry(null), isFalse);
    });

    test('配置按币种分流，不在两份配置之间兜底', () {
      final usdt = MSXWithdrawBalanceSource.configOf('USDT',
          spotConfigs: _spotConfigs, rwaConfigs: _rwaConfigs);
      final tsm = MSXWithdrawBalanceSource.configOf('TSM',
          spotConfigs: _spotConfigs, rwaConfigs: _rwaConfigs);
      expect(usdt?.id, 3);
      expect(tsm?.id, 246);

      // nvda2 只在普通配置里，非 USDT 只查 RWA 配置，因此找不到。
      expect(
        MSXWithdrawBalanceSource.configOf('nvda2',
            spotConfigs: _spotConfigs, rwaConfigs: _rwaConfigs),
        isNull,
      );
      // USDT 不会从 RWA 配置里取。
      expect(
        MSXWithdrawBalanceSource.configOf('usdt',
            spotConfigs: null,
            rwaConfigs: [MSXCurrencyConfig(id: 999, currency: 'usdt')]),
        isNull,
      );
      expect(
        MSXWithdrawBalanceSource.configOf('',
            spotConfigs: _spotConfigs, rwaConfigs: _rwaConfigs),
        isNull,
      );
    });

    test('RWA 现货可用额：有持仓取 availableAmount，无持仓或无法解析按 0', () {
      final model = _rwa([
        {'currency': 'tsm', 'availableAmount': '1.5', 'totalAmount': '2'},
        {'currency': 'wmt', 'availableAmount': 'abc', 'totalAmount': '1'},
      ]);
      expect(MSXWithdrawBalanceSource.rwaAvailableOf(model, 'TSM'), '1.5');
      expect(MSXWithdrawBalanceSource.rwaAvailableOf(model, 'wmt'), '0');
      expect(MSXWithdrawBalanceSource.rwaAvailableOf(model, 'aapl'), '0');
    });

    test('提现页路由对中文和带符号币种编码，解析后还原', () {
      for (final currency in ['usdt', '赎回代币', '1022-007', 'a&b=c']) {
        final location = MSXWithdrawBalanceSource.withdrawMainLocation(
          path: '/withdraw-main',
          type: 1,
          currency: currency,
        );
        final uri = Uri.parse(location);
        expect(uri.path, '/withdraw-main');
        expect(uri.queryParameters['type'], '1');
        expect(uri.queryParameters['coin'], currency);
      }
    });
  });

  group('MSXWithdrawBalanceSource.mergeBalances', () {
    final convertCalls = <String>[];
    String? convert(String usdt) {
      convertCalls.add(usdt);
      return usdt;
    }

    setUp(convertCalls.clear);

    test('USDT 取资金账户，RWA 现货排除 USDT，按可用额折 U 从高到低排序', () {
      final list = MSXWithdrawBalanceSource.mergeBalances(
        fund: _fund(walletBalance: '100'),
        rwa: _rwa([
          // RWA 现货里的 USDT 被忽略，以资金账户为准。
          {
            'currency': 'usdt',
            'availableAmount': '999',
            'totalAmount': '999',
            'convertUsdtAmount': '999',
          },
          {
            'currency': 'tsm',
            'currencyId': 246,
            'availableAmount': '1',
            'totalAmount': '2',
            'convertUsdtAmount': '400',
          },
          {
            'currency': 'wmt',
            'availableAmount': '3',
            'totalAmount': '3',
            'convertUsdtAmount': '30',
          },
        ]),
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
        fiatUnit: r'$',
        convertUsdt: convert,
      );

      expect(_currencies(list), ['tsm', 'usdt', 'wmt']);

      final tsm = list[0];
      expect(tsm.coinAvailableAmount, '1');
      // 可用占总量一半，折 U 取一半。
      expect(
          Decimal.parse(tsm.coinAvailableConvertAmount!), Decimal.parse('200'));
      expect(tsm.displayTitle, 'TSM.M');
      expect(tsm.coinFullName, '台积电');
      expect(tsm.coinId, '246');
      expect(tsm.coinPrecision, 8);
      expect(tsm.isOffLine, isFalse);

      final usdt = list[1];
      expect(usdt.coinAvailableAmount, '100');
      expect(usdt.coinTotal, '120');
      expect(usdt.coinAvailableConvertAmount, '100');
      expect(usdt.coinId, '3');
      expect(usdt.coinLogo, 'https://fixture.invalid/usdt.svg');
      expect(usdt.coinConvert, r'$');

      expect(list[2].coinPrecision, 6);
    });

    test('资金账户失败时只展示 RWA 现货', () {
      final list = MSXWithdrawBalanceSource.mergeBalances(
        fund: null,
        rwa: _rwa([
          {
            'currency': 'tsm',
            'availableAmount': '1',
            'totalAmount': '1',
            'convertUsdtAmount': '200',
          },
        ]),
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
        fiatUnit: r'$',
        convertUsdt: convert,
      );
      expect(_currencies(list), ['tsm']);
    });

    test('RWA 现货失败时只展示资金账户 USDT', () {
      final list = MSXWithdrawBalanceSource.mergeBalances(
        fund: _fund(),
        rwa: null,
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
        fiatUnit: r'$',
        convertUsdt: convert,
      );
      expect(_currencies(list), ['usdt']);
    });

    test('两份余额都失败时返回空列表，不用配置伪造 0 余额', () {
      final list = MSXWithdrawBalanceSource.mergeBalances(
        fund: null,
        rwa: null,
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
        fiatUnit: r'$',
        convertUsdt: convert,
      );
      expect(list, isEmpty);
    });

    test('可用额为 0、负数或无法解析的币不展示', () {
      final list = MSXWithdrawBalanceSource.mergeBalances(
        fund: _fund(walletBalance: '0'),
        rwa: _rwa([
          {'currency': 'tsm', 'availableAmount': '0', 'totalAmount': '5'},
          {'currency': 'wmt', 'availableAmount': '-1', 'totalAmount': '1'},
          {'currency': 'msft', 'availableAmount': 'x', 'totalAmount': '1'},
        ]),
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
        fiatUnit: r'$',
        convertUsdt: convert,
      );
      expect(list, isEmpty);
    });

    test('isListing 为 0 的 RWA 币标记为下线；配置缺失按上架展示大写符号', () {
      final list = MSXWithdrawBalanceSource.mergeBalances(
        fund: null,
        rwa: _rwa([
          {
            'currency': 'msft',
            'availableAmount': '2',
            'totalAmount': '2',
            'convertUsdtAmount': '20',
          },
          {
            'currency': '赎回代币',
            'currencyId': 231,
            'availableAmount': '1',
            'totalAmount': '1',
            'convertUsdtAmount': '10',
          },
        ]),
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
        fiatUnit: r'$',
        convertUsdt: convert,
      );

      expect(_currencies(list), ['msft', '赎回代币']);
      expect(list[0].isOffLine, isTrue);
      expect(list[1].isOffLine, isFalse);
      expect(list[1].displayTitle, '赎回代币');
      expect(list[1].coinLogo, isNull);
      expect(list[1].coinId, '231');
    });

    test('RWA 折 U 无法计算时折合为 null（页面显示 --），且不影响可用额', () {
      final list = MSXWithdrawBalanceSource.mergeBalances(
        fund: null,
        rwa: _rwa([
          {'currency': 'tsm', 'availableAmount': '1', 'totalAmount': '0'},
          {'currency': 'wmt', 'availableAmount': '1', 'totalAmount': '1'},
        ]),
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
        fiatUnit: r'$',
        convertUsdt: convert,
      );

      expect(list.map((e) => e.coinAvailableConvertAmount), [null, null]);
      expect(list.map((e) => e.coinAvailableAmount), ['1', '1']);
      expect(convertCalls, isEmpty);
    });

    test('法币换算失败时折合为 null', () {
      final list = MSXWithdrawBalanceSource.mergeBalances(
        fund: _fund(),
        rwa: null,
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
        fiatUnit: r'$',
        convertUsdt: (_) => null,
      );
      expect(list.single.coinAvailableConvertAmount, isNull);
    });
  });

  group('MSXWalletRepository 提现可用额', () {
    late _PathAdapter adapter;
    late MSXWalletRepository wallet;

    setUp(() {
      adapter = _PathAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(() => dio.close());
      wallet = MSXWalletRepository(
        balanceRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
      );
    });

    test('USDT 只请求资金账户，取 walletBalance', () async {
      expect(await wallet.getWithdrawAvailableOf('USDT'), '95.5');
      expect(adapter.paths, ['/ex/spot/balance/fundAccount/balances']);
    });

    test('非 USDT 查询全部现货余额，取 availableAmount', () async {
      expect(await wallet.getWithdrawAvailableOf('tsm'), '1.25');
      expect(adapter.paths, ['/ex/spot/balance/balances']);
      expect(adapter.queries.single.containsKey('assetType'), isFalse);
    });

    test('RWA 现货没有该币按 0；资金账户里的同名币不会被使用', () async {
      expect(await wallet.getWithdrawAvailableOf('btc'), '0');
      expect(adapter.paths, ['/ex/spot/balance/balances']);
    });

    test('RWA 现货响应无法解析时返回 null，提现校验按不足拦截', () async {
      adapter.rwaData = {'assets': []};
      final available = await wallet.getWithdrawAvailableOf('tsm');
      expect(available, isNull);
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: available, amount: '1'),
        isTrue,
      );
    });

    test('全部现货余额可读取普通币种', () async {
      adapter.rwaData = {
        'totalUsdtAmount': '100',
        'assets': [
          {'currency': 'btc', 'availableAmount': '0.5', 'totalAmount': '0.5'},
        ],
      };
      expect(await wallet.getWithdrawAvailableOf('btc'), '0.5');
      expect(adapter.queries.single.containsKey('assetType'), isFalse);
    });

    test('提现配置获取完整币种，传 assetType=3 且不传旧版本', () async {
      var calls = 0;
      String? requestedVersion = 'unset';
      int? requestedAssetType;
      bool? requestedHidden;
      final wallet = MSXWalletRepository(allWithdrawCurrenciesFetch:
          ({String? version, int? assetType, bool includeHidden = false}) async {
        calls++;
        requestedVersion = version;
        requestedAssetType = assetType;
        requestedHidden = includeHidden;
        return {'currencies': [
          {'id': 1, 'currency': 'btc', 'withdrawStatus': 1},
          {'id': 2, 'currency': 'aapl', 'withdrawStatus': 0},
        ]};
      });
      final configs = await wallet.getAllWithdrawCurrencies();
      expect(configs.map((item) => item.currency), ['btc', 'aapl']);
      expect(calls, 1);
      expect(requestedVersion, isNull);
      expect(requestedAssetType, 3);
      expect(requestedHidden, isTrue);
      expect((await wallet.getAllWithdrawCurrencyConfig('AAPL'))?.withdrawStatus, 0);
      expect(await wallet.getAllWithdrawCurrencyConfig('missing'), isNull);
    });
  });

  group('提现主页暂停判断', () {
    test('配置返回前显示加载，不提前初始化提现表单', () {
      expect(
        MSXWithdrawBalanceSource.withdrawMainBody(
            configLoaded: false, config: _rwaConfigs.first),
        MSXWithdrawMainBody.loading,
      );
    });

    test('RWA 代币 withdrawStatus 为 0 显示暂停页', () {
      final suspended = MSXCurrencyConfig(
          id: 240, currency: '2026-1027', withdrawStatus: 0, isListing: 1);
      expect(
        MSXWithdrawBalanceSource.withdrawMainBody(
            configLoaded: true, config: suspended),
        MSXWithdrawMainBody.suspended,
      );
    });

    test('可提现或配置查询失败时显示表单', () {
      expect(
        MSXWithdrawBalanceSource.withdrawMainBody(
            configLoaded: true, config: _spotConfigs.first),
        MSXWithdrawMainBody.form,
      );
      expect(
        MSXWithdrawBalanceSource.withdrawMainBody(
            configLoaded: true, config: null),
        MSXWithdrawMainBody.form,
      );
    });

    test('标题优先用展示名，缺失时用大写符号', () {
      expect(
        MSXWithdrawBalanceSource.withdrawTitleCoin(
            'aapl', MSXCurrencyConfig(currency: 'aapl', displayName: 'AAPL.M')),
        'AAPL.M',
      );
      expect(
        MSXWithdrawBalanceSource.withdrawTitleCoin('usdt', _spotConfigs.first),
        'USDT',
      );
      expect(
        MSXWithdrawBalanceSource.withdrawTitleCoin(
            '2026-1027', MSXCurrencyConfig(displayName: ' ')),
        '2026-1027',
      );
      expect(MSXWithdrawBalanceSource.withdrawTitleCoin('aapl', null), 'AAPL');
    });
  });

  group('充值选币列表与到账账户', () {
    List<String?> currencies(List<MSXCurrencyConfig> list) =>
        list.map((config) => config.currency).toList();

    test('RWA 配置没有 USDT 时从普通配置补 USDT，且放在最前', () {
      final list = MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
      );
      expect(currencies(list), ['usdt', 'tsm', 'wmt', 'msft']);
      expect(list.first.id, 3);
    });

    test('RWA 配置已有 USDT 时直接使用 RWA 列表，不重复补', () {
      final rwaUsdt = MSXCurrencyConfig(id: 900, currency: 'USDT');
      final list = MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
        spotConfigs: _spotConfigs,
        rwaConfigs: [..._rwaConfigs, rwaUsdt],
      );
      expect(currencies(list), ['tsm', 'wmt', 'msft', 'USDT']);
      expect(list.where((c) => c.id == 3), isEmpty);
    });

    test('普通币种（如 nvda2）不进入充值列表；下线的 RWA 代币保留', () {
      final list = MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
        spotConfigs: _spotConfigs,
        rwaConfigs: _rwaConfigs,
      );
      expect(currencies(list), isNot(contains('nvda2')));
      expect(list.firstWhere((c) => c.currency == 'msft').isListing, 0);
    });

    test('RWA 配置失败或为空时只剩 USDT；普通配置也没有 USDT 时为空', () {
      expect(
        currencies(MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
            spotConfigs: _spotConfigs, rwaConfigs: null)),
        ['usdt'],
      );
      expect(
        MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
            spotConfigs: null, rwaConfigs: const []),
        isEmpty,
      );
      expect(
        currencies(MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
            spotConfigs: null, rwaConfigs: _rwaConfigs)),
        ['tsm', 'wmt', 'msft'],
      );
    });

    test('暂停状态取自各自配置：RWA 代币读 RWA 配置的 depositStatus', () {
      final list = MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
        spotConfigs: [
          MSXCurrencyConfig(id: 3, currency: 'usdt', depositStatus: 1),
        ],
        rwaConfigs: [
          MSXCurrencyConfig(id: 246, currency: 'tsm', depositStatus: 0),
          MSXCurrencyConfig(id: 214, currency: 'aapl', depositStatus: 1),
        ],
      );
      final paused = {
        for (final c in list) c.currency: c.depositStatus == 0,
      };
      expect(paused, {'usdt': false, 'tsm': true, 'aapl': false});
    });

    test('到账账户：USDT 为资金账户，其他币种为 RWA 现货', () {
      expect(MSXWithdrawBalanceSource.depositAccountIsFund('USDT'), isTrue);
      expect(MSXWithdrawBalanceSource.depositAccountIsFund('usdt'), isTrue);
      for (final coin in ['aapl', 'TSM', '赎回代币', '1022-007', '']) {
        expect(MSXWithdrawBalanceSource.depositAccountIsFund(coin), isFalse,
            reason: coin);
      }
    });

    test('到账账户名称：充值页与充值详情页共用，USDT 显示资金账户，其他显示现货账户', () async {
      await Lokalise.initMock();
      final zh = await Lt.load(const Locale('zh', 'CN'));
      expect(MSXWithdrawBalanceSource.depositAccountName('USDT', zh), '资金账户');
      expect(MSXWithdrawBalanceSource.depositAccountName('usdt', zh), '资金账户');
      for (final coin in ['aapl', 'TSM', '', null]) {
        expect(MSXWithdrawBalanceSource.depositAccountName(coin, zh), zh.spot_account,
            reason: '$coin');
      }

      final en = await Lt.load(const Locale('en'));
      expect(MSXWithdrawBalanceSource.depositAccountName('usdt', en),
          en.wallet_new_funding_account);
      expect(
          MSXWithdrawBalanceSource.depositAccountName('aapl', en), en.spot_account);
    });
  });

  group('充值/提现热门', () {
    MSXCurrencyConfig cfg(
      String currency,
      int weight, {
      int isListing = 1,
      int depositStatus = 1,
      int withdrawStatus = 1,
      String? displayName,
    }) =>
        MSXCurrencyConfig(
          currency: currency,
          weight: weight,
          isListing: isListing,
          depositStatus: depositStatus,
          withdrawStatus: withdrawStatus,
          displayName: displayName,
        );

    List<String?> currencies(List<MSXCurrencyConfig> list) =>
        list.map((c) => c.currency).toList();

    // 测试环境权重：TSM 999、MSFT 652（下线）、WMT 200、GLD 99、OPPO 51、LKM 12、USDT 11。
    final pool = MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
      spotConfigs: [cfg('usdt', 11, displayName: 'USDT')],
      rwaConfigs: [
        cfg('tsm', 999, depositStatus: 0, withdrawStatus: 0),
        cfg('msft', 652, isListing: 0),
        cfg('wmt', 200),
        cfg('gld', 99),
        cfg('oppo', 51),
        cfg('lkm', 12),
        cfg('1022-007', 10),
        cfg('aapl', 8),
      ],
    );

    test('排除下线，按权重取前 6，USDT 不置顶，暂停币保留', () {
      final hot = MSXWithdrawBalanceSource.hotCurrencies(pool);
      expect(currencies(hot), ['tsm', 'wmt', 'gld', 'oppo', 'lkm', 'usdt']);
      expect(hot.first.withdrawStatus, 0);
      expect(currencies(hot), isNot(contains('msft')));
    });

    test('同权重按符号排序；不足 6 个全部返回；空池返回空', () {
      final hot = MSXWithdrawBalanceSource.hotCurrencies([
        cfg('zzz', 5),
        cfg('aaa', 5),
        cfg('mmm', 9),
      ]);
      expect(currencies(hot), ['mmm', 'aaa', 'zzz']);
      expect(MSXWithdrawBalanceSource.hotCurrencies(const []), isEmpty);
    });

    test('RWA 配置未返回时热门只有 USDT', () {
      final hot = MSXWithdrawBalanceSource.hotCurrencies(
        MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
          spotConfigs: [cfg('usdt', 11), cfg('btc', 99)],
          rwaConfigs: const [],
        ),
      );
      expect(currencies(hot), ['usdt']);
    });

    test('按钮展示名可唯一映射回 currency', () {
      final hot = MSXWithdrawBalanceSource.hotCurrencies([
        cfg('tsm', 9, displayName: 'TSM.M'),
        cfg('usdt', 8, displayName: 'USDT'),
        cfg('赎回代币', 7),
      ]);
      final titles = {
        for (final c in hot)
          MSXWithdrawBalanceSource.withdrawTitleCoin(c.currency!, c):
              c.currency,
      };
      expect(titles, {'TSM.M': 'tsm', 'USDT': 'usdt', '赎回代币': '赎回代币'});
    });
  });

  group('选币列表分组排序', () {
    test('字母开头取小写首字母，数字、中文和空值归入 #', () {
      expect(MSXWithdrawBalanceSource.currencySectionKey('AAPL'), 'a');
      expect(MSXWithdrawBalanceSource.currencySectionKey('tsm'), 't');
      for (final coin in ['1022-007', '2026-1027', '赎回代币', '', null]) {
        expect(MSXWithdrawBalanceSource.currencySectionKey(coin), '#',
            reason: '$coin');
      }
    });

    test('分组按 A–Z 排序，# 固定在最后', () {
      final currencies = [
        '1022-007',
        'tsm',
        '赎回代币',
        'aapl',
        '2026-1027',
        'usdt',
        'gld',
      ];
      final keys = currencies
          .map(MSXWithdrawBalanceSource.currencySectionKey)
          .toSet()
          .toList()
        ..sort(MSXWithdrawBalanceSource.compareCurrencySectionKeys);
      expect(keys, ['a', 'g', 't', 'u', '#']);
    });
  });

  group('MSXWalletRepository 提现币种配置', () {
    late int rwaFetchCount;
    late int spotLoadCount;

    MSXWalletRepository repository({Object? rwaResponse}) {
      rwaFetchCount = 0;
      spotLoadCount = 0;
      return MSXWalletRepository(
        rwaCurrenciesFetch: (version) async {
          rwaFetchCount++;
          final response = rwaResponse ??
              {
                'version': 'v1',
                'currencies': [
                  {
                    'id': 240,
                    'currency': '2026-1027',
                    'displayName': '2026-1027',
                    'withdrawStatus': 0,
                    'isListing': 1,
                  },
                  {
                    'id': 214,
                    'currency': 'aapl',
                    'displayName': 'AAPL.M',
                    'withdrawStatus': 1,
                    'isListing': 1,
                  },
                ],
              };
          if (response is Exception) {
            throw response;
          }
          return response;
        },
        spotCurrenciesLoad: () async {
          spotLoadCount++;
          return _spotConfigs;
        },
      );
    }

    test('RWA 代币从 RWA 配置取到暂停状态，提现主页显示暂停页', () async {
      final wallet = repository();
      final config = await wallet.getWithdrawCurrencyConfig('2026-1027');

      expect(config?.id, 240);
      expect(rwaFetchCount, 1);
      expect(spotLoadCount, 0);
      expect(
        MSXWithdrawBalanceSource.withdrawMainBody(
            configLoaded: true, config: config),
        MSXWithdrawMainBody.suspended,
      );
    });

    test('可提现的 RWA 代币显示表单，标题用展示名', () async {
      final config = await repository().getWithdrawCurrencyConfig('AAPL');

      expect(config?.withdrawStatus, 1);
      expect(
          MSXWithdrawBalanceSource.withdrawTitleCoin('AAPL', config), 'AAPL.M');
    });

    test('USDT 只查普通配置，不请求 RWA 配置', () async {
      final wallet = repository();
      final config = await wallet.getWithdrawCurrencyConfig('USDT');

      expect(config?.id, 3);
      expect(spotLoadCount, 1);
      expect(rwaFetchCount, 0);
    });

    test('RWA 配置请求失败时向外抛出，由提现主页按非暂停处理', () async {
      final wallet = repository(rwaResponse: Exception('network'));
      await expectLater(
        wallet.getWithdrawCurrencyConfig('2026-1027'),
        throwsException,
      );
    });
  });
}

// 按路径返回资金账户或 RWA 现货余额，隔离网络与登录插件。
class _PathAdapter implements HttpClientAdapter {
  final paths = <String>[];
  final queries = <Map<String, dynamic>>[];

  Object? fundData = {
    'totalUsdtAmount': '100',
    'assets': [
      {'currency': 'usdt', 'totalAmount': '100', 'walletBalance': '95.5'},
      {'currency': 'btc', 'totalAmount': '1', 'walletBalance': '1'},
    ],
  };

  Object? rwaData = {
    'totalUsdtAmount': '500',
    'assets': [
      {
        'currency': 'usdt',
        'availableAmount': '7',
        'totalAmount': '7',
        'convertUsdtAmount': '7',
      },
      {
        'currency': 'tsm',
        'availableAmount': '1.25',
        'totalAmount': '2',
        'convertUsdtAmount': '493',
      },
    ],
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);
    queries.add(options.queryParameters);
    final data =
        options.uri.path.endsWith('/fundAccount/balances') ? fundData : rwaData;
    return ResponseBody.fromString(
      jsonEncode({'code': 0, 'data': data}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
