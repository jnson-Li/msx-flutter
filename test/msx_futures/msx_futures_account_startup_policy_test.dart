import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_services/msx_futures_account_startup_policy.dart';
import 'package:msx/msx_futures/msx_services/msx_rwa_futures_account_access.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

const rwa = MSXKlineMarketType.rwaFutures;
const ordinary = MSXKlineMarketType.uType;

void main() {
  test('a pending ordinary query does not lose the RWA opening prompt',
      () async {
    final gate = MSXFuturesAccountValidationGate();
    final ordinaryResponse = Completer<void>();
    final pending = gate.run(
      market: ordinary,
      account: 'session-a',
      isActive: () => true,
      validate: () => ordinaryResponse.future,
    );
    var opened = false;
    var dialogs = 0;
    var privateLoads = 0;
    // 用真实开户流程驱动状态变化；余额/持仓等仅在开户成功后恢复一次。
    final access = MSXRwaFuturesAccountAccess(
      currentAccount: () => 'session-a',
      isActive: () => true,
      requestLogin: () => fail('already logged in'),
      loadIsOpen: () async => false,
      showOpening: () async {
        dialogs++;
        expect(privateLoads, 0);
        return true;
      },
      updateOpenState: (value) {
        opened = value;
        if (canLoadFuturesAccountData(
            market: rwa, loggedIn: true, opened: opened)) {
          privateLoads++;
        }
      },
      onError: (error) => fail('unexpected error: ${error.runtimeType}'),
    );
    try {
      await gate.run(
        market: rwa,
        account: 'session-a',
        isActive: () => true,
        validate: () async => expect(await access.ensure(), isTrue),
      );
      expect(dialogs, 1);
      expect(opened, isTrue);
      expect(privateLoads, 1);
      expect(ordinaryResponse.isCompleted, isFalse);
    } finally {
      ordinaryResponse.complete();
      await pending;
    }
  });

  test('same-market duplicate callbacks do not open a second form', () async {
    final gate = MSXFuturesAccountValidationGate();
    final response = Completer<void>();
    var validations = 0;
    Future<void> check() => gate.run(
          market: rwa,
          account: 'session-a',
          isActive: () => true,
          validate: () {
            validations++;
            return response.future;
          },
        );
    final first = check();
    await check();
    expect(validations, 1);
    response.complete();
    await first;
    await check();
    expect(validations, 2);
  });

  test('inactive and anonymous entries do not perform account validation',
      () async {
    final gate = MSXFuturesAccountValidationGate();
    var requests = 0;
    for (final account in <String?>[null, 'session-a']) {
      await gate.run(
        market: rwa,
        account: account,
        isActive: () => account == null,
        validate: () async => requests++,
      );
    }
    expect(requests, 0);
  });

  test('a failed query releases the gate for a later page refresh', () async {
    final gate = MSXFuturesAccountValidationGate();
    Future<void> check(Future<void> Function() validate) => gate.run(
          market: rwa,
          account: 'session-a',
          isActive: () => true,
          validate: validate,
        );
    await expectLater(
        check(() async => throw StateError('offline')), throwsStateError);
    var retried = false;
    await check(() async => retried = true);
    expect(retried, isTrue);
  });

  test('a new account is not blocked by the previous account pending query',
      () async {
    final gate = MSXFuturesAccountValidationGate();
    final previous = Completer<void>();
    final pending = gate.run(
      market: rwa,
      account: 'session-a',
      isActive: () => true,
      validate: () => previous.future,
    );
    var checkedNewAccount = false;
    await gate.run(
      market: rwa,
      account: 'session-b',
      isActive: () => true,
      validate: () async => checkedNewAccount = true,
    );
    expect(checkedNewAccount, isTrue);
    previous.complete();
    await pending;
  });

  test('RWA private refreshes wait for opening and stop after logout', () {
    for (final opened in <bool?>[null, false, true]) {
      expect(
          canLoadFuturesAccountData(
              market: rwa, loggedIn: false, opened: opened),
          isFalse);
      expect(
          canLoadFuturesAccountData(
              market: rwa, loggedIn: true, opened: opened),
          opened == true);
    }
    // 取消开户后的定时刷新仍不发私有请求；确认开户后的首次刷新无需重新进页。
    var opened = false;
    var privateRequests = 0;
    void refresh() {
      if (canLoadFuturesAccountData(
          market: rwa, loggedIn: true, opened: opened)) {
        privateRequests++;
      }
    }

    refresh();
    refresh();
    expect(privateRequests, 0);
    opened = true;
    refresh();
    expect(privateRequests, 1);
  });

  test('ordinary and demo account loading retain their existing login rule',
      () {
    for (final market in [ordinary, MSXKlineMarketType.simUType]) {
      for (final opened in <bool?>[null, false, true]) {
        expect(
            canLoadFuturesAccountData(
                market: market, loggedIn: true, opened: opened),
            isTrue);
        expect(
            canLoadFuturesAccountData(
                market: market, loggedIn: false, opened: opened),
            isFalse);
      }
    }
  });

  test('trade balance, position, entrust and subscription use the account gate',
      () {
    // 补充页面接线检查，防止修复只停留在策略层；实际并发和开户行为由上面的测试覆盖。
    final source = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    for (final method in [
      'void _startAllFollow(',
      'Future<void> _fetchAllPositionList(',
      'Future<void> _fetchAllEntrustList(',
      'void _fetchPositionAdlList(',
      'void _fetchStepRate(',
      'void _fetchUserValidCoupon(',
    ]) {
      final start = source.indexOf(method);
      expect(start, greaterThanOrEqualTo(0), reason: method);
      final end = source.indexOf('\n  }\n', start);
      expect(source.substring(start, end), contains('_canLoadAccountData'),
          reason: method);
    }

    // 余额门禁由 msx_futures_balance_refresh_test.dart 挂载真实 State 验证：
    // 未登录/未开通 RWA 不发请求，门禁变化后旧响应不能覆盖余额。
    // 不再用源码格式断言代替实际余额入口行为。

  });
}
