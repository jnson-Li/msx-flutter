import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_add_balance_dialog.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_trade_coins_page.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previousConfig = Global.channelConfigModel;
    addTearDown(() => Global.channelConfigModel = previousConfig);
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideC2C: false),
    );
  });

  testWidgets('普通和旧 JuPay 充值入口均只展示数字货币充值', (tester) async {
    for (final type in [null, '1']) {
      for (final page in [
        MSXTradeCoinsPage(type: type),
        MSX_AddFoundSelectionContent(type: type),
      ]) {
        final labels = await _pumpRechargePage(tester, page);
        expect(find.text(labels.c2c_trade), findsNothing);
        expect(find.text(labels.digital_currency_recharge), findsOneWidget);
        expect(
          find.text(labels.msx_pay_recharge_from_exchange),
          findsNothing,
        );
      }
    }
  });

  testWidgets('理财补币保留充值和交易选项', (tester) async {
    final labels = await _pumpRechargePage(
      tester,
      const MSXFinanceAddBalanceDialog(coin: 'usdt'),
    );
    expect(find.text(labels.wallet_buycoin_f), findsNothing);
    expect(find.text(labels.wallet_recharge), findsOneWidget);
    expect(find.text(labels.home_trade), findsOneWidget);
  });
}

Future<Lt> _pumpRechargePage(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: const [
      Lt.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: page),
  ));
  await tester.pumpAndSettle();
  return Lt.of(tester.element(find.byWidget(page)));
}
