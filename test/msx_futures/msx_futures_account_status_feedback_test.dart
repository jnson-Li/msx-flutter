import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_common/msx_provider/msx_app_provider.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_open_provider.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_singleton.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'support/msx_account_status_http_fixture.dart';

const _connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
const _message = '网络状态异常，请稍后重试';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previousKey = Global.navigatorKey;
    final previousUser = MSXUserInfoCase().getUserInfoCase;
    Global.navigatorKey = GlobalKey<NavigatorState>();
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'test-session');
    addTearDown(() {
      Global.navigatorKey = previousKey;
      MSXUserInfoCase().setUserInfoCase = previousUser;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_connectivity, (_) async => ['wifi']);
  });

  tearDown(() {
    kJCFuturesSingleton.updateTradePageVisibility(
        index: -1, futuresTabIndex: 1, rwaFuturesTabIndex: 3);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_connectivity, null);
  });

  // 挂载真实 Overlay、主题和本地化，断言实际 Toast；仅隔离 HTTP 和网络插件。
  Future<BuildContext> mount(
      WidgetTester tester, MSXKlineMarketType market) async {
    late BuildContext pageContext;
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorKey: Global.navigatorKey,
          builder: EasyLoading.init(),
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Consumer(builder: (context, ref, _) {
            kGlobalRef = ref;
            pageContext = context;
            return const Scaffold();
          }),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    kGlobalRef.read(appNavIndexProvider.notifier).state = 2;
    kJCFuturesSingleton.updateTradePageVisibility(
        index: market == MSXKlineMarketType.rwaFutures ? 3 : 1,
        futuresTabIndex: 1,
        rwaFuturesTabIndex: 3);
    return pageContext;
  }

  MSXFuturesSymbolModel symbol() => MSXFuturesSymbolModel.fromMap({
        'symbol': 'btc_usdt',
        'baseCoin': 'BTC',
        'quoteCoin': 'USDT',
        'contractSize': '0.001',
        'minQty': '1',
        'contractType': 'PERPETUAL',
      });

  Future<void> finishToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  }

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    for (final previous in <bool?>[null, false, true]) {
      testWidgets('${market.name} 主动查询状态无效时提示并保留原状态=$previous', (tester) async {
        final context = await mount(tester, market);
        if (previous != null) market.setIsOpenFuture(previous);
        for (final body in <dynamic>[
          {'code': 200, 'data': null},
          {
            'code': 200,
            'data': {'open': null}
          },
          {
            'code': 200,
            'data': {'open': 'true'}
          },
          {
            'data': {'open': true}
          },
        ]) {
          final pending = validIsOpenFutures(context, symbol(),
              coinType: market,
              showStatusFailure: true,
              accountRepository: MSXFuturesAccountRepository(market,
                  client: accountStatusClient(body)));
          await tester.pumpAndSettle();
          await pending;
          expect(find.text(_message), findsOneWidget);
          expect(market.isOpenFuture, previous);
          expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
          await tester.pump(const Duration(seconds: 3));
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('${market.name} 自动查询返回空数据不反复弹提示', (tester) async {
      final context = await mount(tester, market);
      final pending = validIsOpenFutures(context, symbol(),
          coinType: market,
          accountRepository: MSXFuturesAccountRepository(market,
              client: accountStatusClient({'code': 200, 'data': null})));
      await tester.pumpAndSettle();
      await pending;
      expect(find.text(_message), findsNothing);
      expect(market.isOpenFuture, isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${market.name} 查询异常提示，重试成功正常更新状态', (tester) async {
      final context = await mount(tester, market);
      var attempts = 0;
      final account = MSXFuturesAccountRepository(market,
          request: (_, __, ___, ____) async {
        if (++attempts == 1) throw TimeoutException('test timeout');
        return {'open': true};
      });
      await validIsOpenFutures(context, symbol(),
          coinType: market,
          showStatusFailure: true,
          accountRepository: account);
      await tester.pump();
      expect(find.text(_message), findsOneWidget);
      expect(market.isOpenFuture, isNull);
      await tester.pump(const Duration(seconds: 3));
      await validIsOpenFutures(context, symbol(),
          coinType: market,
          showStatusFailure: true,
          accountRepository: account);
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(market.isOpenFuture, isTrue);
      expect(find.text(_message), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('明确未开户时正常打开开户表单，不误报网络异常', (tester) async {
    const market = MSXKlineMarketType.uType;
    final context = await mount(tester, market);
    final pending = validIsOpenFutures(context, symbol(),
        coinType: market,
        showStatusFailure: true,
        accountRepository: MSXFuturesAccountRepository(market,
            client: accountStatusClient({
              'code': 200,
              'data': {'open': false}
            })));
    await tester.pumpAndSettle();
    expect(market.isOpenFuture, isFalse);
    expect(find.byType(MSXOpenFuturesAccountDialog), findsOneWidget);
    expect(find.text(_message), findsNothing);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    await pending;
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('断网主动查询提示且不请求接口', (tester) async {
    const market = MSXKlineMarketType.uType;
    final context = await mount(tester, market);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_connectivity, (_) async => ['none']);
    await validIsOpenFutures(context, symbol(),
        coinType: market,
        showStatusFailure: true,
        accountRepository: MSXFuturesAccountRepository(market,
            request: (_, __, ___, ____) async => fail('断网不应请求')));
    await tester.pump();
    expect(find.text(_message), findsOneWidget);
    expect(market.isOpenFuture, isNull);
    await finishToast(tester);
  });

  for (final change in ['logout', 'switch-account', 'leave-page', 'dispose']) {
    testWidgets('在途查询期间 $change 不弹出旧请求提示', (tester) async {
      const market = MSXKlineMarketType.uType;
      final context = await mount(tester, market);
      final response = Completer<dynamic>();
      final pending = validIsOpenFutures(context, symbol(),
          coinType: market,
          showStatusFailure: true,
          accountRepository: MSXFuturesAccountRepository(market,
              request: (_, __, ___, ____) => response.future));
      await tester.pumpAndSettle();
      if (change == 'logout') {
        MSXUserInfoCase().setUserInfoCase = null;
      } else if (change == 'switch-account') {
        MSXUserInfoCase().setUserInfoCase =
            MSXUserInfoModel(token: 'other-session');
      } else if (change == 'leave-page') {
        kGlobalRef.read(appNavIndexProvider.notifier).state = 0;
      } else {
        await tester.pumpWidget(const SizedBox());
      }
      response.complete(null);
      await pending;
      await tester.pumpAndSettle();
      expect(find.text(_message), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('未登录不查询，也不以网络异常替代登录入口', (tester) async {
    const market = MSXKlineMarketType.uType;
    final context = await mount(tester, market);
    MSXUserInfoCase().setUserInfoCase = null;
    await validIsOpenFutures(context, symbol(),
        coinType: market,
        showStatusFailure: true,
        accountRepository: MSXFuturesAccountRepository(market,
            request: (_, __, ___, ____) async => fail('未登录不请求')));
    await tester.pumpAndSettle();
    expect(find.text(_message), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
