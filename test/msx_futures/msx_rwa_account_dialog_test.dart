import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  test('opening agreement URL matches market and language',
      () {
    expect(
      MSXOpenFuturesAccountDialog.agreementUrlForMarket(
        MSXKlineMarketType.rwaFutures,
        languageCode: 'en',
      ),
      'https://msx-demo-webstatic-8047924.s3.ap-southeast-1.amazonaws.com/agreements/rwa-futures-service/en.html',
    );
    expect(
      MSXOpenFuturesAccountDialog.agreementUrlForMarket(
        MSXKlineMarketType.rwaFutures,
        languageCode: 'zh',
      ),
      'https://msx-demo-webstatic-8047924.s3.ap-southeast-1.amazonaws.com/agreements/rwa-futures-service/zh.html',
    );
    expect(
      MSXOpenFuturesAccountDialog.agreementUrlForMarket(
        MSXKlineMarketType.uType,
        languageCode: 'en',
      ),
      'https://msx-demo-webstatic-8047924.s3.ap-southeast-1.amazonaws.com/agreements/futures-service/en.html',
    );
    expect(
      MSXOpenFuturesAccountDialog.agreementUrlForMarket(
        MSXKlineMarketType.uType,
        languageCode: 'zh',
      ),
      'https://msx-demo-webstatic-8047924.s3.ap-southeast-1.amazonaws.com/agreements/futures-service/zh.html',
    );
  });

  // 挂载真正的共用开户表单验证标题分支，保留邀请码及协议内容，不提交真实开户。
  for (final market in [
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.uType,
  ]) {
    for (final locale in [const Locale('zh', 'CN'), const Locale('en')]) {
      testWidgets('shared opening dialog title for ${market.name} in $locale',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          locale: locale,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: market == MSXKlineMarketType.rwaFutures
                  ? const MSXRwaFuturesOpenAccountWidget(needAuthCode: true)
                  : MSXOpenFuturesAccountDialog(
                      coinType: market,
                      needAuthCode: true,
                    ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final l10n =
            Lt.of(tester.element(find.byType(MSXOpenFuturesAccountDialog)));
        final isRwa = market == MSXKlineMarketType.rwaFutures;
        expect(
            find.text(isRwa
                ? l10n.open_rwa_futures_account
                : l10n.open_futures_account),
            findsOneWidget);
        expect(
            find.text(isRwa
                ? l10n.open_futures_account
                : l10n.open_rwa_futures_account),
            findsNothing);
        if (isRwa && locale.languageCode == 'zh') {
          expect(find.text('开通RWA合约'), findsOneWidget);
        }
        expect(find.text(l10n.open_futures_account_tip), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('RWA component fixes the account market and forwards its options',
      (tester) async {
    var opened = 0;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: MSXRwaFuturesOpenAccountWidget(
            needAuthCode: false,
            needReadRiskBook: true,
            onOpened: () => opened++,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final form = tester.widget<MSXOpenFuturesAccountDialog>(
        find.byType(MSXOpenFuturesAccountDialog));
    expect(form.coinType, MSXKlineMarketType.rwaFutures);
    expect(form.needAuthCode, isFalse);
    expect(form.needReadRiskBook, isTrue);
    expect(find.byType(TextField), findsNothing);
    expect(opened, 0);
    form.onTapOpen!();
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('public entry ignores disposed business pages', (tester) async {
    late BuildContext pageContext;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      pageContext = context;
      return const SizedBox();
    })));
    await tester.pumpWidget(const SizedBox());
    var opened = false;
    await showOpenRwaFuturesAlert(pageContext, onOpened: () => opened = true);
    expect(await ensureRwaFuturesAccount(pageContext), isFalse);
    expect(opened, isFalse);
    expect(find.byType(MSXRwaFuturesOpenAccountWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
