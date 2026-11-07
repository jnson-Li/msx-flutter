import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_futures/msx_services/msx_futures_account_startup_policy.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  const ordinary = MSXKlineMarketType.uType;
  const rwa = MSXKlineMarketType.rwaFutures;

  MSXFuturesAccountRepository repository(dynamic data,
          {MSXKlineMarketType market = ordinary}) =>
      MSXFuturesAccountRepository(market,
          account: () => 'fixture-session',
          request: (method, path, domain, params) async => data);

  test('ordinary account data distinguishes empty, explicit and unknown states', () async {
    expect(await repository({}).isOpen(), isFalse);
    for (final data in <dynamic>[null, {'open': null}, {'open': 'false'}, {'accountId': 'fixture'}]) {
      expect(await repository(data).isOpen(), isNull);
    }
    expect(await repository({'open': false}).isOpen(), isFalse);
    expect(await repository({'open': true}).isOpen(), isTrue);
  });

  test('ordinary empty region does not require invitation input', () async {
    expect(await repository(null).checkRegion(), isFalse);
    expect(await repository(false).checkRegion(), isFalse);
    expect(await repository(true).checkRegion(), isTrue);
  });

  test('RWA opening does not suppress the subsequent ordinary opening prompt',
      () async {
    final gate = MSXFuturesAccountValidationGate();
    var selected = rwa;
    final prompts = <MSXKlineMarketType>[];
    // 模拟先关闭 RWA 开户、再切普通合约；RWA 明确未开户，普通合约兼容空记录。
    // 使用生产仓库和去重器，既覆盖返回值兼容，也覆盖两个市场的校验释放。
    Future<void> enter(MSXKlineMarketType market) => gate.run(
          market: market,
          account: 'fixture-session',
          isActive: () => selected == market,
          validate: () async {
            final account = MSXFuturesAccountRepository(market,
                account: () => 'fixture-session',
                request: (method, path, domain, params) async =>
                    path.endsWith('/region')
                        ? false
                        : market == rwa ? {'open': false} : <String, dynamic>{});
            if (await account.isOpen() != false) return;
            expect(await account.checkRegion(), isFalse);
            prompts.add(market);
          },
        );

    await enter(rwa);
    selected = ordinary;
    await enter(ordinary);
    expect(prompts, [rwa, ordinary]);
  });

  for (final market in [ordinary, rwa]) {
    for (final region in <bool?>[null, false, true]) {
      test(
          'region $region permits ${market.name} opening with correct invitation',
          () async {
        final calls = <String>[];
        final account = MSXFuturesAccountRepository(market,
            account: () => 'fixture-session',
            request: (method, path, domain, params) async {
              calls.add('$method $path');
              if (path.endsWith('/info')) return {'open': false};
              if (path.endsWith('/region')) return region;
              expect(
                  params, region == true ? {'recommendCode': 'fixture'} : null);
              return true;
            });
        // 地区只决定邀请码参数：空值和 false 均可继续开户，true 要携带邀请码。
        // 通过真实仓库调用提交边界，确认最终权限判断仍由开户接口负责。
        expect(await account.isOpen(), isFalse);
        final needAuthCode = await account.checkRegion();
        expect(needAuthCode, region == true);
        expect(
            await account.open(
                recommendCode: needAuthCode == true ? 'fixture' : null),
            isTrue);
        expect(calls, hasLength(3));
        expect(
            calls.last,
            endsWith(market == rwa
                ? '/user/rwa/account/open'
                : '/user/account/open'));
      });
    }
  }

  test('ordinary status transport errors remain errors instead of unopened',
      () async {
    final account = MSXFuturesAccountRepository(ordinary,
        account: () => 'fixture-session',
        request: (method, path, domain, params) async =>
            throw TimeoutException('fixture timeout'));
    await expectLater(account.isOpen(), throwsA(isA<TimeoutException>()));
  });

  test('ordinary login, refresh and logout preserve account request boundaries',
      () async {
    String? identity;
    var calls = 0;
    dynamic data = <String, dynamic>{};
    MSXFuturesAccountRepository currentAccount() => MSXFuturesAccountRepository(
          ordinary,
          account: () => identity,
          request: (method, path, domain, params) async {
            calls++;
            return data;
          },
        );

    // 未登录不能请求账户；登录后的空记录触发开户，刷新应读取新的已开通状态。
    // 退出后复用旧仓库仍被会话边界拦截，不发出带旧身份的请求。
    await expectLater(currentAccount().isOpen(), throwsStateError);
    expect(calls, 0);
    identity = 'fixture-session';
    final account = currentAccount();
    expect(await account.isOpen(), isFalse);
    data = {'open': true};
    expect(await account.isOpen(), isTrue);
    expect(calls, 2);
    identity = null;
    await expectLater(account.isOpen(), throwsStateError);
    expect(calls, 2);
  });

  for (final nextAccount in <String?>[null, 'another-fixture-session']) {
    for (final region in [false, true]) {
      test(
          'ordinary discards empty response after session change: '
          'logout=${nextAccount == null}, region=$region', () async {
        String? identity = 'fixture-session';
        final response = Completer<dynamic>();
        final account = MSXFuturesAccountRepository(ordinary,
            account: () => identity,
            request: (method, path, domain, params) => response.future);
        final pending = region ? account.checkRegion() : account.isOpen();
        final assertion = expectLater(pending, throwsStateError);
        identity = nextAccount;
        response.complete(null);
        await assertion;
      });
    }
  }
}
