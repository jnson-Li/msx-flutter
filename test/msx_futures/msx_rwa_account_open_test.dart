import 'dart:async';
import 'dart:io';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_open_provider.dart';

const rwa = MSXKlineMarketType.rwaFutures;
const ordinary = MSXKlineMarketType.uType;

void main() {
  test('RWA account info, region, opening and acknowledgement use RWA paths',
      () async {
    final calls = <String>[];
    final repo = MSXFuturesAccountRepository(rwa,
        account: () => 'session-a',
        request: (method, path, domain, params) async {
          calls.add('$method $path');
          expect(domain, 'app');
          if (path.endsWith('/info')) {
            return {'open': false};
          }
          if (path.endsWith('/open')) {
            expect(params, {'recommendCode': 'test-code'});
          }
          return true;
        });
    expect(await repo.isOpen(), isFalse);
    expect(await repo.checkRegion(), isTrue);
    expect(await repo.open(recommendCode: 'test-code'), isTrue);
    expect(await repo.readRiskBook(), isTrue);
    expect(calls, [
      'GET /ex/future-u/user/rwa/account/info',
      'GET /ex/future-u/user/account/region',
      'POST /ex/future-u/user/rwa/account/open',
      'POST /ex/future-u/user/notice/view-notice/INNOVATION_PLATE',
    ]);
  });

  test('ordinary and demo preserve existing shared account markets', () {
    expect(futuresAccountMarket(ordinary), ordinary);
    expect(futuresAccountMarket(MSXKlineMarketType.cType), ordinary);
    expect(futuresAccountMarket(MSXKlineMarketType.simCType),
        MSXKlineMarketType.simUType);
    expect(futuresAccountMarket(rwa), rwa);
  });

  test('ordinary account transport retains U endpoint', () async {
    final repo = MSXFuturesAccountRepository(MSXKlineMarketType.cType,
        account: () => 'session-a',
        request: (method, path, domain, params) async {
          expect(path, '/ex/future-u/user/account/open');
          return true;
        });
    expect(await repo.open(), isTrue);
  });

  test('anonymous requests and submissions do not reach transport', () async {
    var calls = 0;
    final repo = MSXFuturesAccountRepository(rwa,
        account: () => null,
        request: (method, path, domain, params) async {
          calls++;
          return true;
        });
    await expectLater(repo.isOpen(), throwsStateError);
    await expectLater(repo.checkRegion(), throwsStateError);
    await expectLater(repo.open(), throwsStateError);
    expect(calls, 0);
  });

  for (final next in <String?>[null, 'session-b']) {
    test('logout or account switch discards pending opening: $next', () async {
      String? account = 'session-a';
      final response = Completer<dynamic>();
      final repo = MSXFuturesAccountRepository(rwa,
          account: () => account,
          request: (method, path, domain, params) => response.future);
      final pending = repo.open();
      final assertion = expectLater(pending, throwsStateError);
      account = next;
      response.complete(true);
      await assertion;
      await expectLater(repo.readRiskBook(), throwsStateError);
      expect(repo.isCurrentSession, isFalse);
    });
  }

  test('opening failure stays false and errors propagate', () async {
    var fail = false;
    final repo = MSXFuturesAccountRepository(rwa,
        account: () => 'session-a',
        request: (method, path, domain, params) async {
          if (fail) throw StateError('offline');
          return false;
        });
    expect(await repo.open(), isFalse);
    fail = true;
    await expectLater(repo.open(), throwsStateError);
  });

  test('login and subsequent refresh read the RWA account status', () async {
    String? account;
    var opened = false;
    var calls = 0;
    Future<dynamic> request(String method, String path, String domain,
        Map<String, dynamic>? params) async {
      calls++;
      return {'open': opened};
    }

    final anonymous = MSXFuturesAccountRepository(rwa,
        account: () => account, request: request);
    await expectLater(anonymous.isOpen(), throwsStateError);
    account = 'session-a';
    final loggedIn = MSXFuturesAccountRepository(rwa,
        account: () => account, request: request);
    expect(await loggedIn.isOpen(), isFalse);
    opened = true;
    expect(await loggedIn.isOpen(), isTrue);
    expect(calls, 2);
    account = null;
    await expectLater(loggedIn.isOpen(), throwsStateError);
    expect(calls, 2);
  });

  test('empty account data stays unopened for RWA and ordinary markets',
      () async {
    for (final data in <dynamic>[{}]) {
      final repo = MSXFuturesAccountRepository(rwa,
          account: () => 'session-a',
          request: (method, path, domain, params) async => data);
      expect(await repo.isOpen(), isFalse);
    }
    for (final market in [ordinary, MSXKlineMarketType.simUType]) {
      final repo = MSXFuturesAccountRepository(market,
          account: () => 'session-a',
          request: (method, path, domain, params) async => path.endsWith('/info') ? {} : null);
      expect(await repo.isOpen(), isFalse);
      expect(await repo.checkRegion(), isFalse);
    }
    final rwaRegion = MSXFuturesAccountRepository(rwa,
        account: () => 'session-a',
        request: (method, path, domain, params) async => null);
    expect(await rwaRegion.checkRegion(), isFalse);
  });

  test(
      'invalid or missing open flags preserve an unknown account status',
      () async {
    for (final data in <dynamic>[
      {'open': null},
      {'open': 'false'},
      false
    ]) {
      final repo = MSXFuturesAccountRepository(rwa,
          account: () => 'session-a',
          request: (method, path, domain, params) async => data);
      expect(await repo.isOpen(), isNull);
    }
    final ordinaryRepo = MSXFuturesAccountRepository(ordinary,
        account: () => 'session-a',
        request: (method, path, domain, params) async => {'open': 'false'});
    expect(await ordinaryRepo.isOpen(), isNull);
    final repo = MSXFuturesAccountRepository(rwa,
        account: () => 'session-a',
        request: (method, path, domain, params) async => null);
    expect(await repo.checkRegion(), isFalse);
  });

  test(
      'RWA region preserves valid invitation requirements and ignores invalid responses',
      () async {
    for (final response in <dynamic>[true, false, null, {}, '', 0]) {
      final repo = MSXFuturesAccountRepository(rwa,
          account: () => 'session-a',
          request: (method, path, domain, params) async => response);
      expect(await repo.checkRegion(), response == true);
    }
  });

  test(
      'RWA region request errors do not block opening; ordinary errors propagate',
      () async {
    for (final market in [rwa, ordinary, MSXKlineMarketType.simUType]) {
      final repo = MSXFuturesAccountRepository(market,
          account: () => 'session-a',
          request: (method, path, domain, params) async {
            throw TimeoutException('region unavailable');
          });
      if (market == rwa) {
        expect(await repo.checkRegion(), isFalse);
      } else {
        await expectLater(repo.checkRegion(), throwsA(isA<TimeoutException>()));
      }
    }
  });

  for (final next in <String?>[null, 'session-b']) {
    test(
        'RWA region fallback cannot continue after logout or account switch: $next',
        () async {
      String? identity = 'session-a';
      final response = Completer<dynamic>();
      final repo = MSXFuturesAccountRepository(rwa,
          account: () => identity,
          request: (method, path, domain, params) => response.future);
      final pending = repo.checkRegion();
      final assertion = expectLater(pending, throwsStateError);
      identity = next;
      response.complete(null);
      await assertion;
    });
  }

  test('RWA account status errors propagate instead of reporting unopened',
      () async {
    final repo = MSXFuturesAccountRepository(rwa,
        account: () => 'session-a',
        request: (method, path, domain, params) async {
          throw TimeoutException('status unavailable');
        });
    await expectLater(repo.isOpen(), throwsA(isA<TimeoutException>()));
  });

  test(
      'RWA completion only notifies RWA listeners and reset clears all accounts',
      () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(openFutureProvider.notifier);
    var rwaCallbacks = 0;
    var ordinaryCallbacks = 0;
    container.listen(openFutureProvider.select((v) => v.isOpenFor(rwa)),
        (_, next) {
      if (next == true) rwaCallbacks++;
    });
    container.listen(openFutureProvider.select((v) => v.isOpenFor(ordinary)),
        (_, next) {
      if (next == true) ordinaryCallbacks++;
    });
    notifier.updateIsOpen(coinType: rwa, isOpen: true);
    notifier.updateIsRefuseOpen(coinType: rwa, isRefuse: true);
    expect(rwaCallbacks, 1);
    expect(ordinaryCallbacks, 0);
    expect(container.read(openFutureProvider).isOpenFor(ordinary), isNull);
    expect(container.read(openFutureProvider).isRefuseFor(ordinary), isFalse);
    notifier.updateIsOpen(coinType: ordinary, isOpen: true);
    notifier.updateIsOpen(coinType: MSXKlineMarketType.simUType, isOpen: false);
    expect(container.read(openFutureProvider).isOpenFor(rwa), isTrue);
    expect(container.read(openFutureProvider).simIsOpen, isFalse);
    container.invalidate(openFutureProvider);
    expect(container.read(openFutureProvider).isOpenFor(rwa), isNull);
    expect(container.read(openFutureProvider).isOpenFor(ordinary), isNull);
    expect(container.read(openFutureProvider).isRefuseFor(rwa), isFalse);
  });

  test('opening dialog and trade callbacks are wired to market and session',
      () {
    // Supplemental wiring checks keep native plugins and private APIs out of unit tests.
    final dialog =
        File('lib/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart')
            .readAsStringSync();
    final validation =
        File('lib/msx_futures/msx_dialog/msx_futures_open_dialog.dart')
            .readAsStringSync();
    final trade = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    expect(dialog, contains('MSXFuturesAccountRepository(widget.coinType)'));
    expect(dialog, contains('widget.onTapOpen?.call()'));
    expect(dialog, contains('!mounted || !_account.isCurrentSession'));
    expect(validation, contains('MSXFuturesAccountRepository(coinType)'));
    expect(validation, contains('futuresAccountMarket(coinType)'));
    expect(trade, contains('(v) => v.isOpenFor(widget.coinType)'));
    // RWA 开户不能被普通合约分页可见性拦截，点击与路由切页均同步标记。
    final tabs =
        File('lib/msx_spot_trade/msx_main_trade_page.dart').readAsStringSync();
    expect(validation, contains('_isFuturePage(coinType)'));
    expect(validation, contains('kJCFuturesSingleton.isOnRwaFuturesTradePage'));
    expect(tabs, contains('_selectTradeTab(_rwaFuturesTabIndex)'));
    expect(tabs, contains('_syncAccountPageVisibility(index)'));
  });
}
