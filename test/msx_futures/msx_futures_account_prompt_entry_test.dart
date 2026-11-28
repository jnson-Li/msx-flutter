import 'support/msx_account_status_http_fixture.dart';
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_common/msx_provider/msx_app_provider.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_open_provider.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_singleton.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

const ordinary = MSXKlineMarketType.uType;
const rwa = MSXKlineMarketType.rwaFutures;
const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');

void main() {
  setUp(() async {
    await Lokalise.initMock();
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(connectivity, (_) async => ['wifi']);
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
    kJCFuturesSingleton.updateTradePageVisibility(
        index: -1, futuresTabIndex: 1, rwaFuturesTabIndex: 3);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(connectivity, null);
  });

  Future<BuildContext> mount(WidgetTester tester) async {
    late BuildContext pageContext;
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Consumer(builder: (context, ref, _) {
          kGlobalRef = ref;
          pageContext = context;
          return const Scaffold();
        }),
      ),
    ));
    await tester.pumpAndSettle();
    kGlobalRef.read(appNavIndexProvider.notifier).state = 2;
    return pageContext;
  }

  void select(MSXKlineMarketType market) {
    kJCFuturesSingleton.updateTradePageVisibility(
        index: market == rwa ? 3 : 1,
        futuresTabIndex: 1,
        rwaFuturesTabIndex: 3);
  }

  MSXFuturesSymbolModel readyConfig() => MSXFuturesSymbolModel.fromMap({
        'symbol': 'btc_usdt',
        'baseCoin': 'BTC',
        'quoteCoin': 'USDT',
        'contractSize': 0.001,
        'minQty': 1,
        'contractType': 'PERPETUAL',
      });

  for (final market in [ordinary, rwa]) {
    testWidgets('${market.name} waits for config then opens the actual sheet',
        (tester) async {
      final context = await mount(tester);
      select(market);
      final calls = <String>[];
      final account = MSXFuturesAccountRepository(market,
          request: (method, path, domain, params) async {
        calls.add(path);
        return path.endsWith('/info') ? {'open': false} : null;
      });
      // 配置未就绪时不请求账户、不弹窗；配置返回后补触发真正的校验和底部表单。
      // 仅替换网络与联网插件，地区为空仍按无需邀请码继续所属市场的开户。
      await validIsOpenFutures(context, null,
          coinType: market, accountRepository: account);
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
      final pending = validIsOpenFutures(context, readyConfig(),
          coinType: market, accountRepository: account);
      await tester.pumpAndSettle();
      final form = tester.widget<MSXOpenFuturesAccountDialog>(
          find.byType(MSXOpenFuturesAccountDialog));
      expect(form.coinType, market);
      expect(form.needAuthCode, isFalse);
      expect(find.byType(TextField), findsNothing);
      expect(calls, [
        market == rwa
            ? '/ex/future-u/user/rwa/account/info'
            : '/ex/future-u/user/account/info',
        '/ex/future-u/user/account/region',
      ]);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      await pending;
      expect(market.isRefuseOpenFuture, isTrue);
      expect((market == rwa ? ordinary : rwa).isRefuseOpenFuture, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  // 两类市场走真实页面校验和响应解包：成功缺省值弹开户，业务/网络失败保留原状态。
  for (final market in [ordinary, rwa]) {
    for (final code in [0, 200]) {
      testWidgets('${market.name} successful code=$code handles absent open',
          (tester) async {
        final context = await mount(tester);
        select(market);
        for (final data in <dynamic>[
          <String, dynamic>{},
        ]) {
          final pending = validIsOpenFutures(context, readyConfig(),
              coinType: market,
              accountRepository: MSXFuturesAccountRepository(market,
                  client: accountStatusClient({'code': code, 'data': data})));
          await tester.pumpAndSettle();
          expect(market.isOpenFuture, isFalse);
          final form = tester.widget<MSXOpenFuturesAccountDialog>(
              find.byType(MSXOpenFuturesAccountDialog));
          expect(form.coinType, market);
          Navigator.of(context).pop();
          await tester.pumpAndSettle();
          await pending;
          expect(tester.takeException(), isNull);
        }
      });
    }

    testWidgets('${market.name} HTTP 200 empty response opens the actual sheet', (tester) async {
      final context = await mount(tester);
      select(market);
      final pending = validIsOpenFutures(context, readyConfig(), coinType: market,
          accountRepository: MSXFuturesAccountRepository(market, client: accountStatusClient({})));
      await tester.pumpAndSettle();
      expect(market.isOpenFuture, isFalse);
      expect(find.byType(MSXOpenFuturesAccountDialog), findsOneWidget);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      await pending;
      expect(tester.takeException(), isNull);
    });

    for (final previous in <bool?>[null, false, true]) {
      testWidgets('${market.name} missing code never changes state or opens sheet: $previous',
          (tester) async {
        final context = await mount(tester);
        select(market);
        if (previous != null) market.setIsOpenFuture(previous);
        for (final data in <dynamic>[{'data': {}}, {'data': {'open': false}},
          {'data': {'open': true}}, {'code': null, 'data': {}}]) {
          final calls = <RequestOptions>[];
          final pending = validIsOpenFutures(context, readyConfig(), coinType: market,
              accountRepository: MSXFuturesAccountRepository(market,
                  client: accountStatusClient(data, requests: calls)));
          await tester.pumpAndSettle();
          await pending;
          expect(market.isOpenFuture, previous);
          expect(market.isRefuseOpenFuture, isFalse);
          expect(calls, hasLength(1));
          expect(calls.single.uri.path, endsWith('/account/info'));
          expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
          expect(tester.takeException(), isNull);
        }
      });
    }

    for (final previous in <bool?>[null, false, true]) {
      testWidgets('${market.name} nonempty data without boolean open preserves state: $previous',
          (tester) async {
        final context = await mount(tester);
        select(market);
        if (previous != null) market.setIsOpenFuture(previous);
        for (final data in <dynamic>[
          {'accountId': 'fixture-account'}, {'open': null}, {'open': ''},
          {'accountId': 'fixture-account', 'open': null},
          {'open': 'false'}, {'open': 1}, {'open': null, 'rwaOpen': true},
        ]) {
          final calls = <RequestOptions>[];
          final pending = validIsOpenFutures(context, readyConfig(), coinType: market,
              accountRepository: MSXFuturesAccountRepository(market,
                  client: accountStatusClient({'code': 200, 'data': data}, requests: calls)));
          await tester.pumpAndSettle();
          expect(market.isOpenFuture, previous);
          expect(market.isRefuseOpenFuture, isFalse);
          expect(calls, hasLength(1));
          expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
          await pending;
          expect(tester.takeException(), isNull);
        }
      });
    }

    testWidgets('${market.name} failed status never overwrites opened state',
        (tester) async {
      final context = await mount(tester);
      select(market);
      market.setIsOpenFuture(true);
      for (final failure in ['timeout', 'business', 'unauthorized']) {
        var requests = 0;
        await validIsOpenFutures(context, readyConfig(),
            coinType: market,
            accountRepository: MSXFuturesAccountRepository(market,
                request: (method, path, domain, params) async {
              requests++;
              expect(path, endsWith('/info'));
              if (failure == 'timeout') throw TimeoutException('fixture timeout');
              return MSXDioWrapper.responseWrapper(Response(
                requestOptions: RequestOptions(path: path),
                statusCode: 200,
                data: {'code': failure == 'business' ? 500 : 401,
                  'msg': 'fixture failure', 'data': <String, dynamic>{}},
              ));
            }));
        await tester.pumpAndSettle();
        expect(requests, 1);
        expect(market.isOpenFuture, isTrue);
        expect(market.isRefuseOpenFuture, isFalse);
        expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('switching RWA, ordinary and back displays each market sheet',
      (tester) async {
    final context = await mount(tester);
    for (final market in [rwa, ordinary, rwa]) {
      select(market);
      final pending = validIsOpenFutures(context, readyConfig(),
          coinType: market,
          accountRepository: MSXFuturesAccountRepository(market,
              request: (method, path, domain, params) async =>
                  path.endsWith('/info') ? {'open': false} : false));
      await tester.pumpAndSettle();
      final form = tester.widget<MSXOpenFuturesAccountDialog>(
          find.byType(MSXOpenFuturesAccountDialog));
      expect(form.coinType, market);
      final l10n = Lt.of(context);
      expect(
          find.text(market == rwa
              ? l10n.open_rwa_futures_account
              : l10n.open_futures_account),
          findsOneWidget);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      await pending;
    }
  });

  testWidgets(
      'duplicate entry callbacks keep one account request and one sheet',
      (tester) async {
    final context = await mount(tester);
    select(ordinary);
    var lookups = 0;
    final account = MSXFuturesAccountRepository(ordinary,
        request: (method, path, domain, params) async {
      if (path.endsWith('/info')) {
        lookups++;
        return {'open': false};
      }
      return false;
    });
    final pending = validIsOpenFutures(context, readyConfig(),
        coinType: ordinary, accountRepository: account);
    await tester.pumpAndSettle();
    await validIsOpenFutures(context, readyConfig(),
        coinType: ordinary, accountRepository: account);
    await tester.pumpAndSettle();
    expect(lookups, 1);
    expect(find.byType(MSXOpenFuturesAccountDialog), findsOneWidget);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    await pending;
  });

  testWidgets('opened accounts do not show a sheet after config becomes ready',
      (tester) async {
    final context = await mount(tester);
    for (final market in [ordinary, rwa]) {
      select(market);
      var requests = 0;
      await validIsOpenFutures(context, readyConfig(),
          coinType: market,
          accountRepository: MSXFuturesAccountRepository(market,
              request: (method, path, domain, params) async {
            requests++;
            expect(path, endsWith('/info'));
            return {'open': true};
          }));
      await tester.pumpAndSettle();
      expect(requests, 1);
      expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
    }
  });

  testWidgets(
      'inactive pages and logged out accounts never query or show sheets',
      (tester) async {
    final context = await mount(tester);
    var requests = 0;
    Future<void> check(MSXKlineMarketType market) async {
      await validIsOpenFutures(context, readyConfig(),
          coinType: market,
          accountRepository: MSXFuturesAccountRepository(market,
              request: (method, path, domain, params) async {
            requests++;
            return {'open': false};
          }));
    }

    select(ordinary);
    await check(rwa);
    kGlobalRef.read(appNavIndexProvider.notifier).state = 4;
    await check(ordinary);
    kGlobalRef.read(appNavIndexProvider.notifier).state = 2;
    MSXUserInfoCase().setUserInfoCase = null;
    await check(ordinary);
    select(rwa);
    await check(rwa);
    expect(requests, 0);
    expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
  });

  testWidgets('leaving while the account request is pending drops the response',
      (tester) async {
    final context = await mount(tester);
    select(ordinary);
    final response = Completer<dynamic>();
    final pending = validIsOpenFutures(context, readyConfig(),
        coinType: ordinary,
        accountRepository: MSXFuturesAccountRepository(ordinary,
            request: (method, path, domain, params) => response.future));
    await tester.pumpAndSettle();
    select(rwa);
    response.complete({'open': false});
    await tester.pumpAndSettle();
    await pending;
    expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
  });

  test('trade tab and config-ready recheck remain connected', () {
    // 补充入口接线检查，实际弹窗、市场隔离和配置前后行为由上面的 Widget 测试验证。
    final trade =
        File('lib/msx_spot_trade/msx_main_trade_page.dart').readAsStringSync();
    expect(trade, contains('pageListKey: _futuresPageKey'));
    expect(trade, contains('pageListKey: _rwaFuturesPageKey'));
    expect(
      trade,
      matches(r'if \(changed\)\s*\{[^{}]*'
          r'_scheduleSelectedAccountValidation\(\);[^{}]*\}'),
    );
    for (final key in ['_futuresPageKey', '_rwaFuturesPageKey']) {
      expect(trade,
          contains('$key.currentState?.validateAccountOnTradeTabSelected()'));
    }
    final page = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    final start = page.indexOf('Future<void> _validOpenFutures()');
    final end = page.indexOf('\n  }', start);
    expect(page.substring(start, end), contains('_hasUsableConfig'));
    expect(page, contains('await validIsOpenFutures(context, _symbolM,'));
    final load = page.indexOf('void _loadSymbolModel(');
    expect(load, isNonNegative);
    final loadEnd = page.indexOf('\n  }\n', load);
    expect(loadEnd, greaterThan(load));
    final loadBody = page.substring(load, loadEnd);
    // 配置赋值已提取到同步方法；只在当前方法内检查调用顺序，避免搜到后续方法。
    final configSet = loadBody.indexOf('applySymbolConfiguration(symbolM);');
    final recheck = loadBody.indexOf('_validOpenFutures();');
    final remainingFetches =
        loadBody.indexOf('if (!_suppressSymbolAutoFetch)');
    expect(configSet, isNonNegative);
    expect(recheck, greaterThan(configSet));
    expect(recheck, lessThan(remainingFetches));
    // 同时确认被调用的方法实际落地配置，不能仅凭方法名通过接线检查。
    final apply = page.indexOf('void applySymbolConfiguration(');
    expect(apply, isNonNegative);
    final applyEnd = page.indexOf('\n  }\n', apply);
    expect(applyEnd, greaterThan(apply));
    final applyBody = page.substring(apply, applyEnd);
    expect(applyBody, contains('_stateNotifier.updateSymbol(symbolM);'));
    expect(applyBody, contains('_symbolM = symbolM;'));
    final visit = page.indexOf('void validateAccountOnTradeTabSelected()');
    final visitEnd = page.indexOf('\n  }', visit);
    expect(page.substring(visit, visitEnd),
        contains('widget.coinType.setIsRefuseOpenFuture(false)'));
  });
}
