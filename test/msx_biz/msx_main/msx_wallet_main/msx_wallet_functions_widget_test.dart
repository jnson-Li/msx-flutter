import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';

void main() {
  setUp(() async {
    final previous = Global.channelConfigModel;
    addTearDown(() => Global.channelConfigModel = previous);
    await Lokalise.initMock();
  });

  Future<Lt> mount(
    WidgetTester tester,
    int walletType, {
    bool showTransfer = true,
  }) async {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig()..hideTransfer = !showTransfer,
    );
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => Scaffold(
          body: MSXWalletFunctionsWidget(type: walletType),
        ),
      ),
      GoRoute(
        path: MSXFinanceRouters.financeOrderPage,
        builder: (_, __) => const Scaffold(body: Text('finance-orders')),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp.router(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();
    return Lt.of(tester.element(find.byType(MSXWalletFunctionsWidget)));
  }

  testWidgets('股票资产保留交易、充值、划转和兑换入口', (tester) async {
    final l10n = await mount(tester, WALLET_STOCK);
    for (final label in [
      l10n.home_trade,
      l10n.wallet_recharge_f,
      l10n.wallet_transfer_f,
      l10n.exchange,
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('链上资产的划转入口遵循渠道开关', (tester) async {
    final l10n = await mount(tester, WALLET_ONCHAIN, showTransfer: false);
    expect(find.text(l10n.home_trade), findsOneWidget);
    expect(find.text(l10n.wallet_transfer_f), findsNothing);

    await mount(tester, WALLET_ONCHAIN);
    expect(find.text(l10n.wallet_transfer_f), findsOneWidget);
  });

  testWidgets('理财资产的订单入口打开理财订单', (tester) async {
    final l10n = await mount(tester, WALLET_FINANCIA);
    expect(find.text(l10n.finance_products_title), findsOneWidget);

    await tester.tap(find.text(l10n.finance_order_list_title));
    await tester.pumpAndSettle();
    expect(find.text('finance-orders'), findsOneWidget);
  });

  testWidgets('RWA 合约类型不会显示退役的 JuPay 资产操作', (tester) async {
    final l10n = await mount(tester, WALLET_RWA_CONTRACT);
    expect(find.text(l10n.wallet_recharge_f), findsNothing);
    expect(find.text(l10n.msx_pay_transfer), findsNothing);
    expect(find.text(l10n.receive), findsNothing);
  });
}
