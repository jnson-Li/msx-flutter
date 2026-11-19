import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_wallets/msx_index.dart';

/// 选币页路由解析（见 MSXWalletsRouters.routersList）只把 '0' 当作 false，
/// 其余任何值都会被当成 true，因此生成地址时布尔参数必须是 '0' / '1'。
bool _parseFlag(String? value) => (value ?? '0') != '0';

void main() {
  group('MSXWalletsRouters.rechargeCoinList', () {
    test('未传 fromAccount 时布尔参数输出 0/1', () {
      final query = Uri.parse(MSXWalletsRouters.rechargeCoinList(pop: true))
          .queryParameters;

      expect(query['pop'], '1');
      expect(query['type'], MSXWalletAddressFunc.recharge.value);
      expect(query['hideHotCoin'], '0');
      expect(query['onlySoftnoteCoin'], '0');
      expect(query.containsKey('fromAccount'), isFalse);
    });

    test('传入 fromAccount 时 onlySoftnoteCoin 同样输出 0/1，不能是 false/true', () {
      for (final onlySoftnoteCoin in [false, true]) {
        final location = MSXWalletsRouters.rechargeCoinList(
          pop: false,
          fromAccount: MSXRechargeFromAccountType.futures,
          onlySoftnoteCoin: onlySoftnoteCoin,
        );
        final query = Uri.parse(location).queryParameters;

        expect(query['fromAccount'], 'FUTURES');
        expect(query['onlySoftnoteCoin'], onlySoftnoteCoin ? '1' : '0',
            reason: location);
        // 与路由解析规则一致：关闭时必须被解析成 false。
        expect(_parseFlag(query['onlySoftnoteCoin']), onlySoftnoteCoin,
            reason: location);
      }
    });

    test('有无 fromAccount 的各参数组合解析结果一致', () {
      for (final fromAccount in [null, MSXRechargeFromAccountType.spot]) {
        for (final pop in [false, true]) {
          for (final hideHotCoin in [false, true]) {
            for (final onlySoftnoteCoin in [false, true]) {
              final location = MSXWalletsRouters.rechargeCoinList(
                pop: pop,
                fromAccount: fromAccount,
                type: MSXWalletAddressFunc.withdraw,
                hideHotCoin: hideHotCoin,
                onlySoftnoteCoin: onlySoftnoteCoin,
              );
              final query = Uri.parse(location).queryParameters;

              expect(_parseFlag(query['pop']), pop, reason: location);
              expect(_parseFlag(query['hideHotCoin']), hideHotCoin,
                  reason: location);
              expect(_parseFlag(query['onlySoftnoteCoin']), onlySoftnoteCoin,
                  reason: location);
              expect(query['type'], MSXWalletAddressFunc.withdraw.value,
                  reason: location);
              expect(query['fromAccount'], fromAccount?.value,
                  reason: location);
            }
          }
        }
      }
    });
  });
}
