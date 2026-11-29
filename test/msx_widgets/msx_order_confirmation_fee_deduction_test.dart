import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_confirm_dialog.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_confirmation_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

import '../msx_fee_deduction/msx_fee_deduction_controller_test.dart'
    show FakeFeeSource;

Widget _host(Widget child) => MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    );

// 用内存接口建立服务端已开放的状态，避免因开关本身不可见而得到假阳性。
Future<MSXFeeDeductionController> _controller(
    String product, FakeFeeSource source) async {
  final controller = MSXFeeDeductionController(
      source: source, accountIdentity: () => 'test-account');
  await controller.load(MSXFeeDeductionTarget(
      productLine: product,
      symbolId: '640',
      symbol: 'sol_usdt',
      scope: product));
  addTearDown(controller.dispose);
  return controller;
}

void _expectNoFeeEntry(Finder dialog) {
  expect(
      find.descendant(of: dialog, matching: find.byType(MSXTradeFeeDeduction)),
      findsNothing);
  expect(find.descendant(of: dialog, matching: find.byType(CupertinoSwitch)),
      findsNothing);
  expect(
      find.descendant(of: dialog, matching: find.text('手续费抵扣')), findsNothing);
}

void main() {
  setUp(() async => Lokalise.initMock());

  // 服务端允许展示时，交易面板入口仍存在，但买入/卖出确认单都不能再修改抵扣。
  for (final product in ['CRYPTO_SPOT', 'RWA_SPOT']) {
    for (final side in [0, 1]) {
      testWidgets('$product side=$side 确认单无抵扣开关且仍返回确认结果', (tester) async {
        final source = FakeFeeSource();
        final controller = await _controller(product, source);
        dynamic result;
        await tester.pumpWidget(_host(Builder(builder: (context) {
          return Column(children: [
            MSXTradeFeeDeduction(controller: controller),
            TextButton(
              onPressed: () async {
                result = await showOrderConfirmationDialog(context,
                    symbol: product == 'RWA_SPOT' ? 'aapl_usdt' : 'btc_usdt',
                    state: side,
                    orderType: MSXSpotDoOrderModel.limit,
                    price: '100',
                    amount: '1',
                    volume: '100',
                    amountIndex: 0,
                    trackType: MSXJCFuturesTrackType.ratio);
              },
              child: const Text('open'),
            ),
          ]);
        })));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoSwitch), findsOneWidget);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        final dialog = find.byType(MSXOrderConfirmationDialog);
        expect(dialog, findsOneWidget);
        _expectNoFeeEntry(dialog);
        final strings = Lt.of(tester.element(dialog));
        expect(find.text(strings.jc_order_confirmation), findsOneWidget);
        await tester.tap(find.text(strings.no_tips_reset));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.jc_sure));
        await tester.pumpAndSettle();

        expect(result, {'isChecked': true});
        expect(find.byType(CupertinoSwitch), findsOneWidget);
        expect(source.keys, isEmpty);
        expect(tester.takeException(), isNull);
      });
    }
  }

  // 使用真实合约确认组件及内存状态，隔离原生缓存，不触发任何交易请求。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    for (final isBuy in [true, false]) {
      testWidgets('$market isBuy=$isBuy 确认单无抵扣开关且保留确认操作', (tester) async {
        final userCase = MSXUserInfoCase();
        final previousUser = userCase.getUserInfoCase;
        userCase.setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
        addTearDown(() => userCase.setUserInfoCase = previousUser);
        final container = ProviderContainer(overrides: [
          stopPLProvider(
                  coinType: market,
                  stopPLType: MSXFuturesStopPLSettingsTabType.order)
              .overrideWith((ref) => MSXFuturesStopPLState(
                    isHighSettings: false,
                    priceType: MSXJCCoinSelectedPrice.NEW,
                    isEnableP: false,
                    isEnableL: false,
                    isBuyLong: true,
                    isProfitDelegateMarket: true,
                    isLossDelegateMarket: true,
                    pTriggerNormalPrice: '',
                    lTriggerNormalPrice: '',
                    pTriggerPrice: '',
                    pDelegatePrice: '',
                    lTriggerPrice: '',
                    lDelegatePrice: '',
                    amounts: '1',
                  )),
        ]);
        addTearDown(container.dispose);
        final tracesMsft = market == MSXKlineMarketType.rwaFutures && isBuy;
        final symbol = MSXFuturesSymbolModel.fromMap({
          'symbol': tracesMsft ? 'msft_usdt' : 'sol_usdt',
          'baseCoin': tracesMsft ? 'msft' : 'sol',
          'quoteCoin': 'usdt',
          'underlyingType': 'U_BASED',
          'contractSize': '0.001',
          'pricePrecision': 2,
          'initLeverage': 10,
        });
        container.read(futuresStateProvider(type: market).notifier)
          ..updateAllSymbolList([symbol])
          ..updateSymbol(symbol)
          ..updateOrderSide(MSXPositionDirection.OPEN)
          ..updateOrderType(MSXFuturesOrderType.LIMIT)
          ..updateUnitType(MSXUnitType.cont)
          ..updatePriceInputValue('100')
          ..updateMarkPrice(MSXFuturesPriceModel.fromMap({
            's': symbol.symbol,
            'p': !isBuy && market == MSXKlineMarketType.rwaFutures ? '0' : '100',
          }));
        final priceProvider = isBuy ? longLiqPriceProvider : shortLiqPriceProvider;
        container.read(priceProvider.notifier).state =
            isBuy || market == MSXKlineMarketType.rwaFutures ? '99.42' : '--';
        final source = FakeFeeSource();
        final controller = await _controller(
            market == MSXKlineMarketType.rwaFutures
                ? 'RWA_FUTURES'
                : 'CRYPTO_FUTURES',
            source);
        await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: _host(Consumer(builder: (context, ref, _) {
            kGlobalRef = ref;
            return Column(children: [
              MSXTradeFeeDeduction(controller: controller),
              TextButton(
                onPressed: () {
                  container.read(futuresStateProvider(type: market).notifier)
                      .updateCountInputValue('1');
                  showOrderConfirmSheet(context, coinType: market, isBuy: isBuy);
                },
                child: const Text('open'),
              ),
            ]);
          })),
        ));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoSwitch), findsOneWidget);
        final diagnostics = <String>[];
        final previousDebugPrint = debugPrint;
        debugPrint = (message, {wrapWidth}) {
          if (message != null && message.startsWith('[MsftLiquidation]')) {
            diagnostics.add(message);
          }
        };
        try {
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
        } finally {
          debugPrint = previousDebugPrint;
        }
        const debugDiagnostics = bool.fromEnvironment('MSX_MSFT_LIQ_DEBUG');
        expect(diagnostics, tracesMsft && debugDiagnostics
            ? ['[MsftLiquidation] source=confirmation cached=99.42 '
                'side=LONG reason=balance_missing']
            : isEmpty);

        final dialog = find.byType(MSXJCFuturesOrderConfirmDialog);
        expect(dialog, findsOneWidget);
        _expectNoFeeEntry(dialog);
        final dialogContext = tester.element(dialog);
        final strings = Lt.of(dialogContext);
        final title = find.text(strings.jc_order_confirmation);
        final contract = find.text(symbol.singleShowName(dialogContext));
        expect(tester.getTopLeft(title).dx, tester.getTopLeft(contract).dx);
        expect(find.text(strings.futures_rwa_perpetual), findsNothing);
        final differenceRow = find.ancestor(
          of: find.text(strings.liquidate_price_minus_mark_price),
          matching: find.byType(MSXJCTitleValueRowWidget),
        );
        expect(
          find.descendant(
            of: differenceRow,
            matching: find.text(isBuy ? '-0.58 % (-0.58 USDT)' : '--'),
          ),
          findsOneWidget,
        );
        expect(find.text(strings.confirm), findsOneWidget);
        await tester.tap(find.text(strings.futures_reveres_notip));
        await tester.pumpAndSettle();
        expect(source.keys, isEmpty);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoSwitch), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
