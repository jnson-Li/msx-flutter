import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

MSXCurrencyConfig _config(String currency, {String? logo, String? fullName}) {
  return MSXCurrencyConfig(
    currency: currency,
    logo: logo,
    fullName: fullName,
  );
}

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    await initializeDateFormatting('zh_CN');
  });

  test('代码统一换成 RWA 币种名，非代码不查表', () {
    expect(msxQuotaRwaBaseCurrency('AAPL'), 'aapl');
    expect(msxQuotaRwaBaseCurrency('AAPL.M'), 'aapl');
    expect(msxQuotaRwaBaseCurrency('aapl_usdt'), 'aapl');
    expect(msxQuotaRwaBaseCurrency('AAPL/USDT'), 'aapl');
    expect(msxQuotaRwaBaseCurrency('苹果'), isNull);
    expect(msxQuotaRwaBaseCurrency(''), isNull);
  });

  test('加载后按币种返回 logo 和 fullName，大小写不敏感', () async {
    var calls = 0;
    final directory = MSXQuotaRwaCurrencyDirectory(
      fetch: () async {
        calls++;
        return {
          'aapl': _config(
            'AAPL',
            logo: 'https://img.example/aapl.png',
            fullName: 'Apple Inc.',
          ),
        };
      },
      sharedCurrencies: () => null,
    );

    expect(directory.infoOf('AAPL'), isNull);
    await directory.ensureLoaded();

    expect(directory.infoOf('AAPL')?.logo, 'https://img.example/aapl.png');
    expect(directory.infoOf('aapl_usdt')?.fullName, 'Apple Inc.');
    expect(directory.infoOf('TSLA'), isNull);

    // 已有数据后不再请求。
    await directory.ensureLoaded();
    expect(calls, 1);
  });

  test('并发加载只请求一次，失败冷却期内不重试，冷却后可重试', () async {
    var calls = 0;
    var now = DateTime(2026, 11, 3, 12);
    final gate = Completer<Map<String, MSXCurrencyConfig>>();
    final directory = MSXQuotaRwaCurrencyDirectory(
      fetch: () {
        calls++;
        if (calls == 1) {
          return gate.future;
        }
        return Future.value({'aapl': _config('AAPL', fullName: 'Apple Inc.')});
      },
      sharedCurrencies: () => null,
      now: () => now,
    );

    final first = directory.ensureLoaded();
    final second = directory.ensureLoaded();
    expect(calls, 1);
    gate.completeError(StateError('network'));
    await Future.wait([first, second]);
    expect(directory.infoOf('AAPL'), isNull);

    await directory.ensureLoaded();
    expect(calls, 1, reason: '失败后冷却期内不应重复请求');

    now = now.add(MSXQuotaRwaCurrencyDirectory.retryInterval);
    await directory.ensureLoaded();
    expect(calls, 2);
    expect(directory.infoOf('AAPL')?.fullName, 'Apple Inc.');
  });

  test('行情页已加载同一份币种表时直接复用，不再请求', () async {
    var calls = 0;
    final shared = {
      'aapl': _config('AAPL', logo: 'https://img.example/shared.png'),
    };
    final directory = MSXQuotaRwaCurrencyDirectory(
      fetch: () async {
        calls++;
        return const {};
      },
      sharedCurrencies: () => shared,
    );

    await directory.ensureLoaded();

    expect(calls, 0);
    expect(directory.infoOf('AAPL')?.logo, 'https://img.example/shared.png');
  });

  testWidgets('财报行用币种表的 logo 和 fullName，缺失时回退接口公司名', (tester) async {
    final directory = MSXQuotaRwaCurrencyDirectory(
      fetch: () async => {
        'aapl': _config(
          'AAPL',
          logo: '',
          fullName: 'Apple Inc.',
        ),
      },
      sharedCurrencies: () => null,
    );
    MSXQuotaRwaCurrencyDirectory.instance = directory;

    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsDayList(
          day: DateTime(2026, 11, 2),
          scope: MSXQuotaEarningsScope.all,
          release: MSXQuotaEarningsRelease.all,
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
            MSXQuotaEarningsEvent(displayName: 'TSLA', name: '特斯拉'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    // AAPL 在币种表里：公司名用 fullName；TSLA 不在表里：沿用财报接口的名称。
    expect(find.text('Apple Inc.'), findsOneWidget);
    expect(find.text('苹果'), findsNothing);
    expect(find.text('特斯拉'), findsOneWidget);
    expect(find.byType(MSXQuotaCoinIcon), findsNWidgets(2));
  });

  testWidgets('币种表返回 logo 地址后财报行把地址交给头像', (tester) async {
    final gate = Completer<Map<String, MSXCurrencyConfig>>();
    MSXQuotaRwaCurrencyDirectory.instance = MSXQuotaRwaCurrencyDirectory(
      fetch: () => gate.future,
      sharedCurrencies: () => null,
    );

    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsDayList(
          day: DateTime(2026, 11, 2),
          scope: MSXQuotaEarningsScope.all,
          release: MSXQuotaEarningsRelease.all,
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
        ),
      ),
    );
    await tester.pump();

    // 币种表还没返回：首字母占位，公司名沿用财报接口的名称。
    expect(
      tester.widget<MSXQuotaCoinIcon>(find.byType(MSXQuotaCoinIcon)).logo,
      isNull,
    );
    expect(find.text('苹果'), findsOneWidget);

    gate.complete({
      'aapl': _config(
        'AAPL',
        logo: 'https://img.example/aapl.png',
        fullName: 'Apple Inc.',
      ),
    });
    await tester.pump();
    await tester.pump();

    expect(
      tester.widget<MSXQuotaCoinIcon>(find.byType(MSXQuotaCoinIcon)).logo,
      'https://img.example/aapl.png',
    );
    expect(find.text('Apple Inc.'), findsOneWidget);
    expect(find.text('苹果'), findsNothing);
  });

  testWidgets('派息行按交易对取 fullName，缺失时保留接口名称和 -- 占位', (tester) async {
    MSXQuotaRwaCurrencyDirectory.instance = MSXQuotaRwaCurrencyDirectory(
      fetch: () async => {
        'aapl': _config('AAPL', fullName: 'Apple Inc.'),
      },
      sharedCurrencies: () => null,
    );

    await tester.pumpWidget(
      _host(
        MSXQuotaDividendDayList(
          day: DateTime(2026, 11, 2),
          scope: MSXQuotaEarningsScope.all,
          events: const [
            MSXQuotaDividendEvent(
              displayName: 'AAPL',
              name: '苹果',
              pair: 'aapl_usdt',
            ),
            MSXQuotaDividendEvent(displayName: 'TSLA', name: '特斯拉'),
            MSXQuotaDividendEvent(displayName: 'NVDA', name: ''),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Apple Inc.'), findsOneWidget);
    expect(find.text('苹果'), findsNothing);
    expect(find.text('特斯拉'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
  });
}

Widget _host(Widget child) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}
