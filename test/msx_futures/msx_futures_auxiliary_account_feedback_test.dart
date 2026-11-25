import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_open_provider.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'support/msx_account_status_http_fixture.dart';

const _message = '网络状态异常，请稍后重试';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previousKey = Global.navigatorKey;
    final previousUser = MSXUserInfoCase().getUserInfoCase;
    final previousOpen = hasOpen;
    Global.navigatorKey = GlobalKey<NavigatorState>();
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'test-session');
    hasOpen = false;
    addTearDown(() {
      Global.navigatorKey = previousKey;
      MSXUserInfoCase().setUserInfoCase = previousUser;
      hasOpen = previousOpen;
    });
  });

  Future<BuildContext> mount(WidgetTester tester) async {
    late BuildContext pageContext;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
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
    return pageContext;
  }

  Future<bool> check(BuildContext context, MSXKlineMarketType market,
      MSXFuturesAccountRepository repository) {
    return market == MSXKlineMarketType.rwaFutures
        ? ensureRwaFuturesAccount(context, accountRepository: repository)
        : checkIsOpenFutures(
            context: context,
            accountRepository: repository,
            isShowOpenDialog: false);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  }

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets('${market.name} 辅助入口状态未知提示准确文案，保留原开户状态', (tester) async {
      final context = await mount(tester);
      market.setIsOpenFuture(true);
      for (final data in <dynamic>[
        null,
        {'open': null},
        {'open': 'true'},
        {'accountId': 'fixture'}
      ]) {
        final pending = check(
            context,
            market,
            MSXFuturesAccountRepository(market,
                client: accountStatusClient({'code': 200, 'data': data})));
        await tester.pumpAndSettle();
        expect(await pending, isFalse);
        expect(find.text(_message), findsOneWidget);
        expect(market.isOpenFuture, isTrue);
        expect(hasOpen, isFalse);
        expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
        await tester.pump(const Duration(seconds: 3));
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${market.name} 查询超时提示，随后重试已开户正常放行', (tester) async {
      final context = await mount(tester);
      var attempts = 0;
      final account = MSXFuturesAccountRepository(market,
          request: (_, path, __, ___) async {
        expect(
            path,
            market == MSXKlineMarketType.rwaFutures
                ? '/ex/future-u/user/rwa/account/info'
                : '/ex/future-u/user/account/info');
        if (++attempts == 1) throw TimeoutException('fixture timeout');
        return {'open': true};
      });
      expect(await check(context, market, account), isFalse);
      await tester.pump();
      expect(find.text(_message), findsOneWidget);
      expect(market.isOpenFuture, isNull);
      expect(hasOpen, isFalse);
      await tester.pump(const Duration(seconds: 3));
      expect(await check(context, market, account), isTrue);
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.text(_message), findsNothing);
      expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${market.name} 明确未开户仍显示正确开户表单，不误报网络异常', (tester) async {
      final context = await mount(tester);
      final repository = MSXFuturesAccountRepository(market,
          request: (_, path, __, ___) async =>
              path.endsWith('account/info') ? {'open': false} : false);
      final pending = market == MSXKlineMarketType.rwaFutures
          ? ensureRwaFuturesAccount(context, accountRepository: repository)
          : checkIsOpenFutures(context: context, accountRepository: repository);
      await tester.pumpAndSettle();
      expect(find.byType(MSXOpenFuturesAccountDialog), findsOneWidget);
      expect(
          tester
              .widget<MSXOpenFuturesAccountDialog>(
                  find.byType(MSXOpenFuturesAccountDialog))
              .coinType,
          market);
      expect(find.text(_message), findsNothing);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      expect(await pending, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    for (final action in ['logout', 'switch-account']) {
      testWidgets('${market.name} $action 后旧查询返回已开户仍拒绝放行和写入', (tester) async {
        final context = await mount(tester);
        final container = ProviderScope.containerOf(context);
        final response = Completer<dynamic>();
        final pending = check(
            context,
            market,
            MSXFuturesAccountRepository(market,
                request: (_, __, ___, ____) => response.future));
        MSXUserInfoCase().setUserInfoCase =
            action == 'logout' ? null : MSXUserInfoModel(token: 'new-session');
        response.complete({'open': true});
        expect(await pending, isFalse);
        await tester.pumpAndSettle();
        expect(hasOpen, isFalse);
        expect(container.read(openFutureProvider).isOpenFor(market), isNull);
        expect(find.text(_message), findsNothing);
        expect(find.byType(MSXOpenFuturesAccountDialog), findsNothing);
        await finish(tester);
      });
    }

    for (final action in ['logout', 'switch-account', 'dispose', 'navigate']) {
      for (final failure in [false, true]) {
        testWidgets(
            '${market.name} $action 后旧查询${failure ? '异常' : '空值'}不提示、不放行',
            (tester) async {
          final context = await mount(tester);
          final container = ProviderScope.containerOf(context);
          final response = Completer<dynamic>();
          final pending = check(
              context,
              market,
              MSXFuturesAccountRepository(market,
                  request: (_, __, ___, ____) => response.future));
          await tester.pump();
          if (action == 'logout') {
            MSXUserInfoCase().setUserInfoCase = null;
          } else if (action == 'switch-account') {
            MSXUserInfoCase().setUserInfoCase =
                MSXUserInfoModel(token: 'new-session');
          } else if (action == 'dispose') {
            await tester.pumpWidget(const SizedBox());
          } else {
            unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('other page')))));
            await tester.pumpAndSettle();
          }
          if (failure) {
            response.completeError(TimeoutException('fixture timeout'));
          } else {
            response.complete(null);
          }
          expect(await pending, isFalse);
          await tester.pumpAndSettle();
          expect(hasOpen, isFalse);
          expect(container.read(openFutureProvider).isOpenFor(market), isNull);
          expect(find.text(_message), findsNothing);
          expect(tester.takeException(), isNull);
          await finish(tester);
        });
      }
    }
  }

  testWidgets('普通辅助入口未传 context 时通过应用导航器显示提示', (tester) async {
    await mount(tester);
    final pending = checkIsOpenFutures(
        accountRepository: MSXFuturesAccountRepository(MSXKlineMarketType.uType,
            client: accountStatusClient({'code': 200, 'data': null})));
    await tester.pumpAndSettle();
    expect(await pending, isFalse);
    expect(find.text(_message), findsOneWidget);
    await finish(tester);
  });

  testWidgets('普通辅助入口关闭开户弹窗选项时，明确未开户不误报网络异常', (tester) async {
    final context = await mount(tester);
    expect(
        await check(
            context,
            MSXKlineMarketType.uType,
            MSXFuturesAccountRepository(MSXKlineMarketType.uType,
                request: (_, __, ___, ____) async => {'open': false})),
        isFalse);
    await tester.pumpAndSettle();
    expect(find.text(_message), findsNothing);
    expect(hasOpen, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}
