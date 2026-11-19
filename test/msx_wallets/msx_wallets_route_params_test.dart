import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_wallets/msx_index.dart';

/// 充值相关路由地址的参数往返：生成的地址被解析后，各字段必须与传入值一致。
/// 币种名可能是中文或带符号（如 RWA 币「赎回代币」「1022-007」），不能截断后续参数。
const _coins = ['usdt', '赎回代币', '1022-007', 'a&b=c', 'x y', '100%'];

void main() {
  group('充值路由参数编码', () {
    test('充值主页：币种解析后与传入值一致，fromAccount 不被截断', () {
      for (final coin in _coins) {
        final location = MSXWalletsRouters.rechargeMain(
          coin,
          MSXRechargeFromAccountType.futures,
        );
        final uri = Uri.parse(location);

        expect(uri.path, MSXWalletsRouters.rechargeMainPath, reason: location);
        expect(uri.queryParameters['coin'], coin, reason: location);
        expect(uri.queryParameters['fromAccount'], 'FUTURES', reason: location);
      }
    });

    test('申请加速：币种和链 ID 解析后与传入值一致', () {
      for (final coin in _coins) {
        final location = MSXWalletsRouters.rechargeApplyFast(coin, '12&3');
        final uri = Uri.parse(location);

        expect(uri.path, MSXWalletsRouters.rechargeApplyFastPath,
            reason: location);
        expect(uri.queryParameters, {'coin': coin, 'chainID': '12&3'},
            reason: location);
      }
    });

    test('申请加速问题列表：币种和链 ID 解析后与传入值一致', () {
      for (final coin in _coins) {
        final location = MSXWalletsRouters.rechargeQuestion(coin, '7');
        final uri = Uri.parse(location);

        expect(uri.path, MSXWalletsRouters.rechargeQuestionPath,
            reason: location);
        expect(uri.queryParameters, {'coin': coin, 'chainID': '7'},
            reason: location);
      }
    });

    test('多地址页：地址含特殊字符时解析后一致，hiddenAdd 不被截断', () {
      for (final address in ['0xAbC123', 'a&b=c', 'memo 1#2', '']) {
        for (final hiddenAdd in [false, true]) {
          final location = MSXWalletsRouters.rechagreShowMoreAddress(
            '3',
            '9',
            hiddenAdd,
            address,
          );
          final uri = Uri.parse(location);

          expect(uri.path, MSXWalletsRouters.walletShowMoreAddress,
              reason: location);
          expect(
              uri.queryParameters,
              {
                'chainID': '3',
                'id': '9',
                'hiddenAdd': hiddenAdd ? '1' : '0',
                'address': address,
              },
              reason: location);
        }
      }
    });

    // 使用项目锁定的 go_router 6.5.9 真实解析：页面通过 state.queryParams 拿到的
    // 必须是编码前的原值，而不是百分号转义后的字符串。
    testWidgets('经 GoRouter 解析后页面收到原始币种和地址', (tester) async {
      Map<String, String>? received;
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, __) => const SizedBox()),
          GoRoute(
            path: MSXWalletsRouters.rechargeMainPath,
            builder: (_, state) {
              received = state.queryParams;
              return const SizedBox();
            },
          ),
          GoRoute(
            path: MSXWalletsRouters.walletShowMoreAddress,
            builder: (_, state) {
              received = state.queryParams;
              return const SizedBox();
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      for (final coin in ['赎回代币', 'a&b=c']) {
        router.go(MSXWalletsRouters.rechargeMain(
            coin, MSXRechargeFromAccountType.futures));
        await tester.pumpAndSettle();
        expect(received, {'coin': coin, 'fromAccount': 'FUTURES'});
      }

      router.go(
          MSXWalletsRouters.rechagreShowMoreAddress('3', '9', true, 'a&b=c'));
      await tester.pumpAndSettle();
      expect(received,
          {'chainID': '3', 'id': '9', 'hiddenAdd': '1', 'address': 'a&b=c'});
    });

    test('普通币种生成的地址保持原样，不引入额外转义', () {
      expect(
        MSXWalletsRouters.rechargeMain('usdt', MSXRechargeFromAccountType.spot),
        '/recharge-main?coin=usdt&fromAccount=SPOT',
      );
      expect(
        MSXWalletsRouters.rechargeApplyFast('usdt', '5'),
        '/recharge-apply-fast?coin=usdt&chainID=5',
      );
      expect(
        MSXWalletsRouters.rechargeQuestion('usdt', '5'),
        '/recharge-question-list?coin=usdt&chainID=5',
      );
    });
  });
}
