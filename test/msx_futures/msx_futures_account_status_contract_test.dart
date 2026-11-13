import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_futures/msx_services/msx_rwa_futures_account_access.dart';

import 'support/msx_account_status_http_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    test('${market.name} 新旧查询的接口、域名及已开/未开/未知返回一致', () async {
      for (final opened in <bool?>[true, false, null]) {
        final routes = <String>[];
        final domains = <String?>[];
        final client = accountStatusClient(
          {'code': 200, 'data': opened == null ? null : {'open': opened}},
          onGet: (path, domain) {
            routes.add(path);
            domains.add(domain);
          },
        );
        final account = MSXFuturesAccountRepository(market,
            account: () => 'fixture-session', client: client);
        expect(await account.isOpen(), opened);
        expect(await MSXFuturesRepository(type: market)
            .isOpenFutures(request: client), opened);
        final expectedPath = market == MSXKlineMarketType.rwaFutures
            ? '/ex/future-u/user/rwa/account/info'
            : '/ex/future-u/user/account/info';
        expect(routes, [expectedPath, expectedPath]);
        expect(domains, [MSXFuturesRepository(type: market).getTopDomain(),
          MSXFuturesRepository(type: market).getTopDomain()]);
      }
    });
    for (final code in [0, 200]) {
      test('${market.name} business code=$code distinguishes empty and opened',
          () async {
        for (final opened in <bool?>[null, false, true]) {
          final body = {
            'code': code,
            'data': opened == null ? {} : {'open': opened}
          };
          final client = accountStatusClient(body);
          final repository = MSXFuturesAccountRepository(market,
              account: () => 'fixture-session', client: client);
          expect(await repository.isOpen(), opened ?? false);
          expect(
              await MSXFuturesRepository(type: market)
                  .isOpenFutures(request: client),
              opened ?? false);
        }
      });
    }
    test(
        '${market.name} HTTP 200 empty response is unopened without a business code',
        () async {
      for (final body in <dynamic>[{}, jsonEncode({})]) {
        final client = accountStatusClient(body);
        final repository = MSXFuturesAccountRepository(market,
            account: () => 'fixture-session', client: client);
        expect(await repository.isOpen(), isFalse);
        expect(
            await MSXFuturesRepository(type: market)
                .isOpenFutures(request: client),
            isFalse);
      }
    });
    for (final previous in <bool?>[null, false, true]) {
      test(
          '${market.name} successful nonempty account without open stays unknown: $previous',
          () async {
        for (final code in [0, 200]) {
          for (final data in <dynamic>[
            null,
            [],
            false,
            {'accountId': 'fixture-account'},
            {'open': null},
            {'open': ''},
            {'open': 'false'},
            {'open': 1},
            {'open': null, 'rwaOpen': true},
          ]) {
            var opened = previous;
            var dialogs = 0;
            final errors = <Object>[];
            final updates = <bool>[];
            final client = accountStatusClient({'code': code, 'data': data});
            final repository = MSXFuturesAccountRepository(market,
                account: () => 'fixture-session', client: client);
            expect(await repository.isOpen(), isNull);
            expect(
                await MSXFuturesRepository(type: market)
                    .isOpenFutures(request: client),
                isNull);
            final access = MSXRwaFuturesAccountAccess(
              currentAccount: () => 'fixture-session',
              isActive: () => true,
              requestLogin: () => fail('already logged in'),
              loadIsOpen: repository.isOpen,
              showOpening: () async {
                dialogs++;
                return true;
              },
              updateOpenState: (value) {
                opened = value;
                updates.add(value);
              },
              onError: errors.add,
            );
            expect(await access.ensure(), isFalse);
            expect(opened, previous);
            expect(dialogs, 0);
            expect(updates, isEmpty);
            expect(errors, isEmpty);
          }
        }
      });
    }
    test(
        '${market.name} a valid response after ignored status is still processed',
        () async {
      final envelope = <String, dynamic>{
        'code': 200,
        'data': {'accountId': 'fixture'}
      };
      var dialogs = 0;
      final updates = <bool>[];
      final repository = MSXFuturesAccountRepository(market,
          account: () => 'fixture-session',
          client: accountStatusClient(envelope));
      final access = MSXRwaFuturesAccountAccess(
        currentAccount: () => 'fixture-session',
        isActive: () => true,
        requestLogin: () => fail('already logged in'),
        loadIsOpen: repository.isOpen,
        showOpening: () async {
          dialogs++;
          return false;
        },
        updateOpenState: updates.add,
        onError: (e) => fail('unexpected ${e.runtimeType}'),
      );
      expect(await access.ensure(), isFalse);
      expect(updates, isEmpty);
      envelope['data'] = {'open': true};
      expect(await access.ensure(), isTrue);
      expect(updates, [true]);
      envelope['data'] = <String, dynamic>{};
      expect(await access.ensure(), isFalse);
      expect(updates, [true, false]);
      expect(dialogs, 1);
    });
    for (final previous in <bool?>[null, false, true]) {
      test(
          '${market.name} absent business code preserves state $previous and blocks access',
          () async {
        for (final body in <dynamic>[
          {'data': {}},
          {
            'data': {'open': false}
          },
          {
            'data': {'open': true}
          },
          {'code': null, 'data': {}},
          {
            'rc': 0,
            'result': {'open': false}
          },
          jsonEncode({
            'data': {'open': true}
          }),
          null,
          [],
        ]) {
          var opened = previous;
          var dialogs = 0;
          final errors = <Object>[];
          final updates = <bool>[];
          final client = accountStatusClient(body);
          final repository = MSXFuturesAccountRepository(market,
              account: () => 'fixture-session', client: client);
          expect(await repository.isOpen(), isNull);
          expect(
              await MSXFuturesRepository(type: market)
                  .isOpenFutures(request: client),
              isNull);
          final access = MSXRwaFuturesAccountAccess(
            currentAccount: () => 'fixture-session',
            isActive: () => true,
            requestLogin: () => fail('already logged in'),
            loadIsOpen: repository.isOpen,
            showOpening: () async {
              dialogs++;
              return true;
            },
            updateOpenState: (value) {
              opened = value;
              updates.add(value);
            },
            onError: errors.add,
          );
          expect(await access.ensure(), isFalse);
          expect(opened, previous);
          expect(dialogs, 0);
          expect(updates, isEmpty);
          expect(errors, isEmpty);
        }
      });
    }
    test(
        '${market.name} successful empty account still prompts instead of ignoring',
        () async {
      var dialogs = 0;
      final updates = <bool>[];
      final repository = MSXFuturesAccountRepository(market,
          account: () => 'fixture-session',
          client: accountStatusClient({'code': 200, 'data': {}}));
      final access = MSXRwaFuturesAccountAccess(
        currentAccount: () => 'fixture-session',
        isActive: () => true,
        requestLogin: () => fail('already logged in'),
        loadIsOpen: repository.isOpen,
        showOpening: () async {
          dialogs++;
          return false;
        },
        updateOpenState: updates.add,
        onError: (error) => fail('unexpected ${error.runtimeType}'),
      );
      expect(await access.ensure(), isFalse);
      expect(dialogs, 1);
      expect(updates, [false]);
    });
    for (final http in [200, 401, 500]) {
      test('${market.name} actual failures are not ignored HTTP=$http',
          () async {
        final repository = MSXFuturesAccountRepository(market,
            account: () => 'fixture-session',
            client: accountStatusClient(
                http == 200 ? {'code': 500, 'msg': 'fixture failure'} : {},
                status: http));
        await expectLater(repository.isOpen(), throwsA(isA<MSXJCBizError>()));
      });
    }
  }

  test(
      'ordinary GET keeps its existing response validation without the status decoder',
      () async {
    final client = accountStatusClient({});
    await expectLater(
        client.get(path: '/public/config', apiErrorHandler: (_) => true),
        throwsA(isA<MSXJCBizError>()));
    expect(
        await accountStatusClient({
          'code': 200,
          'data': {'value': 1}
        }).get(path: '/public/config'),
        {'value': 1});
  });
}
