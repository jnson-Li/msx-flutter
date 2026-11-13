import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_transfer/msx_margin_symbol_model.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_transfer/msx_transfer_currency_select.dart';
import 'package:msx/msx_transfer/msx_transfer_market_select.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  test('划转折算保留大额精度并按现有有效位数向下显示', () {
    const convert = MSXAssistPriceRepository.formatTransferConvertAmount;
    expect(convert('1.01', '9007199254740993'), '9,097,271,247,288,402.93');
    expect(convert('0.0000000001', '2.123'), '0.000000000212');
    expect(convert('2', '0'), '0.00');
    expect(convert('invalid', '2'), isNull);
    expect(convert('1', 'invalid'), isNull);
  });

  testWidgets('币种页取账户交集、按折合金额排序，并返回搜索选中的币种', (tester) async {
    final repository = _TransferLists();
    final currencies = MSXCurrencyConfigRepository.forTest(
      loader: ({String? version, bool includeHidden = false}) async => {
        'currencies': [
          {'currency': 'btc', 'fullName': 'Bitcoin', 'maxPrecision': 3},
          {'currency': 'eth', 'fullName': 'Ethereum', 'maxPrecision': 3},
        ],
      },
    );
    await currencies.updateCurrencyConfig();
    final selection = await _open(
        tester,
        MSXTransferCurrencySelectPage(
          fromAccount: 'SPOT',
          toAccount: 'FUTURES_U',
          transferRepository: repository,
          currencyRepository: currencies,
        ));
    expect(find.text('BTC'), findsOneWidget);
    expect(find.text('ETH'), findsOneWidget);
    expect(find.text('SOL'), findsNothing);
    expect(find.text('XRP'), findsNothing);
    expect(tester.getTopLeft(find.text('ETH')).dy,
        lessThan(tester.getTopLeft(find.text('BTC')).dy));

    await tester.enterText(find.byType(TextField), 'Bt');
    await tester.pumpAndSettle();
    expect(find.text('ETH'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('ETH'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'No match');
    await tester.pumpAndSettle();
    expect(find.byType(MSXCoinListItemWidget), findsNothing);
    await tester.enterText(find.byType(TextField), 'bTc');
    await tester.pumpAndSettle();
    await tester.tap(find.text('BTC'));
    await tester.pumpAndSettle();
    expect(await selection.result, 'btc');
  });

  for (final fromMargin in [true, false]) {
    testWidgets('杠杆市场按对侧账户过滤，搜索并返回选中市场（转出杠杆：$fromMargin）', (tester) async {
      final repository = _TransferLists();
      final selection = await _open(
          tester,
          MSXTransferMarketSelectPage(
            fromAccount: fromMargin ? 'LEVER' : 'SPOT',
            toAccount: fromMargin ? 'SPOT' : 'LEVER',
            transferRepository: repository,
          ));
      expect(repository.requestedAccounts, ['SPOT']);
      expect(find.text('BTC_USDT'), findsOneWidget);
      expect(find.text('ETH_BTC'), findsOneWidget);
      expect(find.text('SOL_USDC'), findsNothing);

      await tester.enterText(find.byType(TextField), 'eTh');
      await tester.pumpAndSettle();
      expect(find.text('BTC_USDT'), findsNothing);
      await tester.tap(find.text('ETH_BTC'));
      await tester.pumpAndSettle();
      expect(
          (await selection.result as MSXMarginSymbolModel).symbol, 'eth_btc');
    });
  }
}

Future<_Selection> _open(WidgetTester tester, Widget page) async {
  final selection = _Selection();
  await tester.pumpWidget(MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: Builder(builder: (context) {
      return TextButton(
        onPressed: () {
          selection.result = Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => page),
          );
        },
        child: const Text('Open selector'),
      );
    })),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open selector'));
  await tester.pumpAndSettle();
  return selection;
}

class _Selection {
  late Future<dynamic> result;
}

class _TransferLists extends MSXTransferRepository {
  final requestedAccounts = <String?>[];

  @override
  Future<List<String?>> getSpotTransferCurrencyList() async =>
      ['btc', 'sol', 'eth', 'btc'];

  @override
  Future<List<String?>?> getFuturesUsdtSupportCoinList() async =>
      ['btc', 'eth', 'xrp'];

  @override
  Future<MSXWalletSpotViewModel?> getSpotAssetDataList() async =>
      MSXWalletSpotViewModel(
          assets: [MSXAsset(currency: 'eth', availableAmount: '2')]);

  @override
  String? getCoinConvertAmountRightNow(String coinName, String coinAmount) =>
      '25.00';

  @override
  Future<List<MSXMarginSymbolModel>?> getMarginSymbolList() async => [
        MSXMarginSymbolModel(
            symbol: 'eth_btc', buyCurrency: 'eth', sellCurrency: 'btc'),
        MSXMarginSymbolModel(
            symbol: 'sol_usdc', buyCurrency: 'sol', sellCurrency: 'usdc'),
        MSXMarginSymbolModel(
            symbol: 'btc_usdt', buyCurrency: 'btc', sellCurrency: 'usdt'),
      ];

  @override
  Future<List<String?>?> getAccountList(String? account) async {
    requestedAccounts.add(account);
    return ['btc'];
  }
}
