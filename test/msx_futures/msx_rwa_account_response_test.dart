import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_services/msx_rwa_futures_account_access.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  test('successful RWA envelope with both opening flags true skips opening',
      () async {
    var dialogs = 0;
    final updates = <bool>[];
    final repository = MSXFuturesAccountRepository(
      MSXKlineMarketType.rwaFutures,
      account: () => 'fixture-session',
      request: (method, path, domain, params) async {
        expect(path, '/ex/future-u/user/rwa/account/info');
        // 保留服务端实际结构，以虚构身份数据验证真实解包和开户判断。
        return MSXDioWrapper.responseWrapper(Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 200,
          data: {
            'biz': 'future',
            'code': 200,
            'msg': 'success',
            'msgInfo': null,
            'data': {
              'accountId': 'fixture-rwa-account',
              'type': 20,
              'rwaAccountId': 'fixture-rwa-account',
              'rwaOpen': true,
              'userId': 10001,
              'userGroupId': 1,
              'allowTransfer': true,
              'allowTrade': true,
              'allowOpenPosition': true,
              'openTime': '2026-10-26T09:56:44',
              'state': 0,
              'open': true,
            },
          },
        ));
      },
    );
    final access = MSXRwaFuturesAccountAccess(
      currentAccount: () => 'fixture-session',
      isActive: () => true,
      requestLogin: () => fail('already logged in'),
      loadIsOpen: repository.isOpen,
      showOpening: () async {
        dialogs++;
        return true;
      },
      updateOpenState: updates.add,
      onError: (error) => fail('unexpected ${error.runtimeType}'),
    );
    expect(await access.ensure(), isTrue);
    expect(updates, [true]);
    expect(dialogs, 0);
  });

  // 使用真实响应解包器验证 HTTP 与业务码，避免将业务失败当作缺失 open 的成功数据。
  for (final code in <int?>[0, 200, 401, 500, null]) {
    test('missing open only prompts after successful envelope code=$code',
        () async {
      var dialogs = 0;
      final updates = <bool>[];
      final errors = <Object>[];
      final repository = MSXFuturesAccountRepository(
        MSXKlineMarketType.rwaFutures,
        account: () => 'fixture-session',
        request: (method, path, domain, params) async =>
            MSXDioWrapper.responseWrapper(Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 200,
          data: {
            if (code != null) 'code': code,
            'msg': 'fixture response',
            'data': <String, dynamic>{},
          },
        )),
      );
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
        onError: errors.add,
      );
      expect(await access.ensure(), isFalse);
      final success = code == 0 || code == 200;
      expect(dialogs, success ? 1 : 0);
      expect(updates, success ? [false] : isEmpty);
      expect(errors, success ? isEmpty : hasLength(1));
    });
  }

  test('only RWA contract-not-open errors select the market-specific message',
      () {
    for (final path in [
      '/ex/future-u/user/rwa/account/info',
      '/ex/future-u/trade/rwa/order/create',
      'https://example.invalid/ex/future-u/user/rwa/balance/detail',
    ]) {
      expect(_businessError(path).isRwaContractNotOpen, isTrue);
    }
    for (final path in [
      '/ex/future-u/user/account/info',
      '/ex/future-u/user/rwa-other/account/info',
      '/ex/future-u/user/account/info?market=rwa',
      '/api/v1/rwa/spot/order',
    ]) {
      expect(_businessError(path).isRwaContractNotOpen, isFalse);
    }
    expect(
        _businessError('/ex/future-u/trade/rwa/order/create',
                businessCode: 'insufficient_balance')
            .isRwaContractNotOpen,
        isFalse);
    final direct = MSXJCBizError.jc4(
      requestOptions:
          RequestOptions(path: '/ex/future-u/trade/rwa/order/create'),
      code: 'contract_not_open',
      mc: '',
      ma: [],
    );
    expect(direct.isRwaContractNotOpen, isTrue);
    expect(direct.code, 'contract_not_open');
  });

  for (final locale in [const Locale('zh', 'CN'), const Locale('en')]) {
    testWidgets('RWA error toast identifies its account market in $locale',
        (tester) async {
      // 使用实际错误展示和 Overlay，保证修改后的提示确实出现在用户界面。
      await tester.pumpWidget(MaterialApp(
        navigatorKey: Global.navigatorKey,
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        builder: (context, child) => Overlay(initialEntries: [
          OverlayEntry(builder: (_) => child!),
        ]),
        home: const Scaffold(),
      ));
      await tester.pumpAndSettle();
      final error = _businessError('/ex/future-u/trade/rwa/order/create');
      MSXDioWrapper.handlerJcBizError(error);
      await tester.pump();
      expect(
          find.text(locale.languageCode == 'zh'
              ? 'RWA合约未开通'
              : 'RWA Futures not activated'),
          findsOneWidget);
      expect(find.text('合约未开通'), findsNothing);
      expect(error.code, '400');
      expect(error.message, 'contract_not_open');
      expect(MSXErrorFeedback.wasHandled(error), isTrue);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });
  }
}

// 通过真实 future 响应解包，覆盖业务码位于 msgInfo.code 的服务端格式。
MSXJCBizError _businessError(String path,
    {String businessCode = 'contract_not_open'}) {
  try {
    MSXDioWrapper.responseWrapper(Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {
        'biz': 'future',
        'code': 400,
        'msgInfo': {'code': businessCode, 'args': []},
      },
    ));
  } on MSXJCBizError catch (error) {
    return error;
  }
  throw StateError('fixture should fail');
}
