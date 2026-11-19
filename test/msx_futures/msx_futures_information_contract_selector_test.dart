import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_screen_view.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_dropdown_button.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  // 使用五个合约信息页共用的真实筛选栏。预置配置隔离网络，检查弹窗而非仅工具函数。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.simUType,
    MSXKlineMarketType.simCType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    testWidgets(
        '${market.name} only offers U and preserves existing market state',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final provider = futuresStateProvider(type: market);
      final symbols = [
        MSXFuturesSymbolModel.fromMap({
          'symbol': 'btc_usdt',
          'pair': 'btc_usdt',
          'contractType': 'PERPETUAL',
          'underlyingType': market.isCoinMode ? 'COIN_BASED' : 'U_BASED',
        }),
        MSXFuturesSymbolModel.fromMap({
          'symbol': 'eth_usdt',
          'contractType': 'PERPETUAL',
        }),
      ];
      final positions = [
        MSXFuturesPositionModel.fromMap({
          'symbol': 'btc_usdt',
          'volume': '2',
          'positionSide': 'LONG',
        })
      ];
      final balances = [
        MSXFuturesBalanceModel.fromMap({
          'coin': market.isCoinMode ? 'btc' : 'usdt',
          'availableBalance': '1.25',
          'walletBalance': '2.50',
        })
      ];
      container.read(provider.notifier)
        ..updateAllSymbolList(symbols)
        ..updateAllPositionList(positions)
        ..updateBalanceModelList(balances);
      final before = container.read(provider);
      var changes = 0;
      final selected = <MSXFuturesSymbolModel>[];
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
              body: MSXJCFuturesInforsScreenView(
                coinType: market,
                symbol: 'btc_usdt',
                coinTypeOnChanged: (_) => changes++,
                symbolOnChanged: selected.add,
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      if (market == MSXKlineMarketType.rwaFutures) {
        expect(find.text('U本位合约'), findsOneWidget);
        expect(find.text('币本位合约'), findsNothing);
        expect(find.byType(MSXJCDropdownButton), findsOneWidget);
      } else {
        // 旧币本位标题继续标识原数据；可选列表里不再提供币本位。
        expect(
            find.text(market.isCoinMode ? '币本位合约' : 'U本位合约'), findsOneWidget);
        await tester.tap(find.byType(MSXJCDropdownButton).first);
        await tester.pumpAndSettle();
        final dialog = tester
            .widget<MSXItemChooseDialog>(find.byType(MSXItemChooseDialog));
        expect(dialog.data, ['U本位合约']);
        if (market.isCoinMode) {
          expect(dialog.selectedIndex, -1);
          tester.state<NavigatorState>(find.byType(Navigator)).pop();
        } else {
          // 重复选择当前 U 本位不清空配置、不触发父页重新加载。
          await tester.tap(find.descendant(
              of: find.byType(MSXItemChooseDialog),
              matching: find.text('U本位合约')));
        }
        await tester.pumpAndSettle();
      }
      expect(changes, 0);
      expect(container.read(provider), same(before));
      expect(container.read(provider).allSymbolList, same(symbols));
      expect(symbols, hasLength(2));
      expect(container.read(provider).allPositionList, same(positions));
      expect(container.read(provider).balanceModelList, same(balances));
      expect(balances.single.availableBalance, '1.25');
      expect(balances.single.walletBalance, '2.50');
      await tester.tap(find.text('BTCUSDT 永续'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ETH_USDT');
      await tester.pumpAndSettle();
      expect(find.text('ETHUSDT 永续'), findsOneWidget);
      await tester.tap(find.text('ETHUSDT 永续'));
      await tester.pumpAndSettle();
      expect(selected.single, same(symbols.last));
      expect(find.text('ETHUSDT 永续'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
