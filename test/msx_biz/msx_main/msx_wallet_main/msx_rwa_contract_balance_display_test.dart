import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';

MSXRwaContractBalance _balance(
  String coin, {
  String? wallet,
  String? available,
  String? transfer,
  String? notProfit,
}) {
  return MSXRwaContractBalance(
    coin: coin,
    walletBalance: wallet,
    availableBalance: available,
    transferBalance: transfer,
    bonus: null,
    coupon: null,
    notProfit: notProfit,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('RWA 余额接口保留数字字面量的实际划转精度', () async {
    const body = '{"code":200,"data":[{"coin":"USDT",'
        '"availableBalance":"1.100","transferBalance":9007199254740993.01,'
        '"bonus":0.000000000000000000123456789123456789}]}';
    final dio = Dio();
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      expect(options.uri.path, '/ex/future-u/user/rwa/balance/list');
      expect(options.responseType, ResponseType.plain);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: body,
      ));
    }));
    final repository = MSXWalletRepository(
      balanceRequest: MSXRequest.forTesting(dio, host: 'example.invalid'),
    );

    final amounts = await repository.getRwaContractTransferAmounts();
    expect(amounts?.available, '9007199254740993.01');
    expect(amounts?.bonus, '0.000000000000000000123456789123456789');
  });

  group('RWA 合约余额列表解析', () {
    test('data 为 null 或不是数组时返回 null，不用空列表冒充', () {
      expect(MSXRwaContractBalanceDisplay.tryParseList(null), isNull);
      expect(
          MSXRwaContractBalanceDisplay.tryParseList({'coin': 'usdt'}), isNull);
      expect(MSXRwaContractBalanceDisplay.tryParseList('invalid'), isNull);
    });

    test('空数组是成功的空列表', () {
      expect(MSXRwaContractBalanceDisplay.tryParseList([]), isEmpty);
    });

    test('数字金额转成字符串，币种去首尾空格，无效项被跳过', () {
      final balances = MSXRwaContractBalanceDisplay.tryParseList([
        {
          'coin': ' USDT ',
          'walletBalance': 100.5,
          'availableBalance': '99.12345678',
          'bonus': '1',
          'coupon': 0,
          'notProfit': '-3.2',
          'amount': '97.3',
        },
        {'coin': '  ', 'walletBalance': '1'},
        {'walletBalance': '1'},
        'bad',
      ])!;
      expect(balances, hasLength(1));
      final usdt = balances.single;
      expect(usdt.coin, 'USDT');
      expect(usdt.walletBalance, '100.5');
      expect(usdt.availableBalance, '99.12345678');
      expect(usdt.bonus, '1');
      expect(usdt.coupon, '0');
      expect(usdt.notProfit, '-3.2');
      expect(usdt.amount, '97.3');
    });

    test('金额缺失或不是数字时置为 null，页面显示 --', () {
      final balance = MSXRwaContractBalanceDisplay.tryParseList([
        {
          'coin': 'usdt',
          'walletBalance': 'abc',
          'availableBalance': '',
          'notProfit': null,
        },
      ])!
          .single;
      expect(balance.walletBalance, isNull);
      expect(balance.availableBalance, isNull);
      expect(balance.bonus, isNull);
      expect(balance.coupon, isNull);
      expect(balance.notProfit, isNull);
      expect(balance.amount, isNull);
    });
  });

  group('RWA 合约头部钱包余额', () {
    test('不区分大小写取 USDT 钱包余额，保留原始精度', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtWalletBalance([
          _balance('aapl.m', wallet: '5'),
          _balance('USDT', wallet: '12.34567890'),
        ]),
        '12.34567890',
      );
    });

    test('没有 USDT 或钱包余额不是数字时按 0', () {
      expect(MSXRwaContractBalanceDisplay.usdtWalletBalance([]), '0');
      expect(
        MSXRwaContractBalanceDisplay.usdtWalletBalance([
          _balance('aapl.m', wallet: '5'),
        ]),
        '0',
      );
      expect(
        MSXRwaContractBalanceDisplay.usdtWalletBalance([_balance('usdt')]),
        '0',
      );
    });
  });

  group('RWA 合约未实现盈亏', () {
    test('取 USDT 的 notProfit，负数原样返回', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtNotProfit([
          _balance('usdt', notProfit: '-1.5'),
        ]),
        '-1.5',
      );
    });

    test('没有 USDT 记录时按 0，与钱包余额一致', () {
      expect(MSXRwaContractBalanceDisplay.usdtNotProfit([]), '0');
      expect(
        MSXRwaContractBalanceDisplay.usdtNotProfit([_balance('btc')]),
        '0',
      );
    });

    test('有 USDT 记录但字段缺失或不是数字时返回 null，不用 0 代替', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtNotProfit([_balance('usdt')]),
        isNull,
      );
      expect(
        MSXRwaContractBalanceDisplay.usdtNotProfit([
          _balance('usdt', notProfit: 'abc'),
        ]),
        isNull,
      );
    });
  });

  group('RWA 合约 USDT 可用额', () {
    test('币种忽略大小写和首尾空格，保留原始精度', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtAvailableAmount([
          _balance(' USDT ', available: '0.12345678'),
        ]),
        '0.12345678',
      );
    });

    test('没有 USDT 或可用额不是数字时按 0', () {
      expect(MSXRwaContractBalanceDisplay.usdtAvailableAmount([]), '0');
      expect(
        MSXRwaContractBalanceDisplay.usdtAvailableAmount([_balance('usdt')]),
        '0',
      );
    });

    test('优先取 transferBalance，与 availableBalance 不同时以 transferBalance 为准', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtAvailableAmount([
          _balance('usdt', available: '100', transfer: '80.12345678'),
        ]),
        '80.12345678',
      );
    });

    test('transferBalance 为 0 时按 0，不被 availableBalance 覆盖', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtAvailableAmount([
          _balance('usdt', available: '100', transfer: '0'),
        ]),
        '0',
      );
    });

    test('transferBalance 缺失时退回 availableBalance', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtAvailableAmount([
          _balance('usdt', available: '99.5'),
        ]),
        '99.5',
      );
    });

    test('transferBalance 和 availableBalance 都不可用时按 0', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtAvailableAmount([
          _balance('usdt', wallet: '10'),
        ]),
        '0',
      );
    });

    test('只取 USDT 的 transferBalance，其他币种不参与', () {
      expect(
        MSXRwaContractBalanceDisplay.usdtAvailableAmount([
          _balance('btc', available: '1', transfer: '1'),
          _balance('usdt', available: '5', transfer: '4'),
        ]),
        '4',
      );
    });

    test('解析 transferBalance：数字转字符串，非法值置为 null', () {
      final balances = MSXRwaContractBalanceDisplay.tryParseList([
        {'coin': 'usdt', 'availableBalance': '9', 'transferBalance': 7.5},
        {'coin': 'eth', 'availableBalance': '9', 'transferBalance': 'abc'},
        {'coin': 'btc', 'availableBalance': '9'},
      ])!;
      expect(balances[0].transferBalance, '7.5');
      expect(balances[1].transferBalance, isNull);
      expect(balances[2].transferBalance, isNull);
    });
  });

  group('RWA 合约资产列表', () {
    final balances = [
      _balance('usdt', wallet: '1'),
      _balance('aapl.m', wallet: '0.000'),
      _balance('tsm.m'),
    ];

    test('钱包余额为 0 或无法解析都算 0 余额', () {
      expect(_balance('a', wallet: '0').isZeroWallet, isTrue);
      expect(_balance('a', wallet: '0.000').isZeroWallet, isTrue);
      expect(_balance('a').isZeroWallet, isTrue);
      expect(_balance('a', wallet: '0.01').isZeroWallet, isFalse);
    });

    test('未开通、失败或清空时列表为空', () {
      for (final kind in [
        MSXRwaContractViewKind.notOpened,
        MSXRwaContractViewKind.failed,
        MSXRwaContractViewKind.cleared,
      ]) {
        expect(
          MSXRwaContractBalanceDisplay.visibleBalances(
            kind: kind,
            balances: balances,
            hideZeroBalance: false,
            searchKeyword: '',
          ),
          isEmpty,
        );
      }
    });

    test('成功时按原顺序展示全部资产', () {
      expect(
        MSXRwaContractBalanceDisplay.visibleBalances(
          kind: MSXRwaContractViewKind.success,
          balances: balances,
          hideZeroBalance: false,
          searchKeyword: '',
        ).map((balance) => balance.coin),
        ['usdt', 'aapl.m', 'tsm.m'],
      );
    });

    test('隐藏 0 余额时只保留钱包余额大于 0 的资产', () {
      expect(
        MSXRwaContractBalanceDisplay.visibleBalances(
          kind: MSXRwaContractViewKind.success,
          balances: balances,
          hideZeroBalance: true,
          searchKeyword: '',
        ).map((balance) => balance.coin),
        ['usdt'],
      );
    });

    test('搜索币种忽略大小写和首尾空格', () {
      expect(
        MSXRwaContractBalanceDisplay.visibleBalances(
          kind: MSXRwaContractViewKind.success,
          balances: balances,
          hideZeroBalance: false,
          searchKeyword: ' AAPL ',
        ).map((balance) => balance.coin),
        ['aapl.m'],
      );
    });
  });

  test('开通接口只有 data 为 true 才算成功', () {
    expect(MSXRwaContractBalanceDisplay.isOpened(true), isTrue);
    for (final data in <Object?>[false, 'true', 1, null, {}]) {
      expect(MSXRwaContractBalanceDisplay.isOpened(data), isFalse);
    }
  });

  test('USDT 体验金保留十进制原文，缺失或非法时按 0', () {
    MSXRwaContractBalance balance(String coin, String? bonus) =>
        MSXRwaContractBalance(
            coin: coin,
            walletBalance: '1',
            availableBalance: '1',
            bonus: bonus,
            coupon: null);
    expect(
        MSXRwaContractBalanceDisplay.usdtBonus(
            [balance('BTC', '9'), balance('USDT', '12.50000001')]),
        '12.50000001');
    expect(MSXRwaContractBalanceDisplay.usdtBonus([balance('usdt', null)]), '0');
    expect(MSXRwaContractBalanceDisplay.usdtBonus([balance('BTC', '9')]), '0');
    expect(MSXRwaContractBalanceDisplay.usdtBonus(const []), '0');
  });
}
