import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_dialog/msx_stock_order_confirmation_dialog.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingDepthRight/msx_stock_trade_right_widget.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingOrdersBottom/msx_stock_trade_bottom_widget.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('股票委托数量合并普通及跟踪委托，切换过滤时重算', (tester) async {
    const current = 'aapl_usdj';
    const other = '00700_hkdj';
    Future<void> mount(
        {required bool hideOther, bool withOrders = true}) async {
      await tester.pumpWidget(_app(DefaultTabController(
        length: 2,
        child: Builder(builder: (context) {
          return MSXStockTradeBottomWidget(
            bizType: MSXBizType.stock,
            tabController: DefaultTabController.of(context),
            hideOtherSymbol: hideOther,
            currentSymbol: current,
            orderingList: withOrders
                ? [
                    MSXSpotOrderInfo(symbol: current),
                    MSXSpotOrderInfo(symbol: other),
                  ]
                : null,
            profitTrackList: withOrders
                ? [
                    MSXSpotOrderInfo(symbol: current),
                    MSXSpotOrderInfo(symbol: other),
                    MSXSpotOrderInfo(symbol: other),
                  ]
                : [],
          );
        }),
      )));
      await tester.pumpAndSettle();
    }

    Finder findTradeTab(String title, [int? count]) {
      return find.byWidgetPredicate((widget) {
        if (widget is! Tab) return false;
        final tabFinder = find.byWidget(widget);
        final hasTitle = find
            .descendant(of: tabFinder, matching: find.text(title))
            .evaluate()
            .isNotEmpty;
        if (!hasTitle) return false;
        if (count == null) {
          return find
              .descendant(of: tabFinder, matching: find.textContaining('('))
              .evaluate()
              .isEmpty;
        }
        return find
            .descendant(of: tabFinder, matching: find.text('($count)'))
            .evaluate()
            .isNotEmpty;
      });
    }

    await mount(hideOther: false);
    final strings = Lt.of(tester.element(find.byType(TabBar)));
    expect(findTradeTab(strings.current_ordering, 5), findsOneWidget);
    expect(findTradeTab(strings.property), findsOneWidget);
    await mount(hideOther: true);
    expect(findTradeTab(strings.current_ordering, 2), findsOneWidget);
    await mount(hideOther: true, withOrders: false);
    expect(findTradeTab(strings.current_ordering, 0), findsOneWidget);
  });

  testWidgets('港股盘口展示多档，美股仅展示首档，点击档位回传对应数据', (tester) async {
    Get.put<MSXStocksDataController>(_OfflineStocksDataController());
    addTearDown(() => Get.delete<MSXStocksDataController>(force: true));
    final ask = MSXDepthItemModel(
        price: '105', amount: '2', showAmount: '2', totalAmount: '2');
    final secondAsk = MSXDepthItemModel(
        price: '106', amount: '3', showAmount: '3', totalAmount: '5');
    final bid = MSXDepthItemModel(
        price: '104', amount: '1', showAmount: '1', totalAmount: '1');
    MSXDepthItemModel? selected;
    final observer = LifecycleObserver();
    Future<void> mount(String market, {String? lastPrice}) async {
      await tester.pumpWidget(_app(
        MSXStockTradeRightWidget(
          height: 350,
          stockTicker24h: lastPrice == null
              ? null
              : MSXTickerModel(symbol: 'fixture', close: lastPrice),
          currentSymbolConfig: MSXSpotMarketConfig.fromJson({
            'symbol': 'fixture',
            'market': market,
            'tradingEnabled': true,
          }),
          askLists: [ask, secondAsk],
          bidLists: [bid],
          priceClickCallback: (value) => selected = value,
          lastPriceOnclick: (_) {},
        ),
        observers: [observer],
      ));
      await tester.pumpAndSettle();
    }

    await mount('HK');
    expect(find.text('105'), findsOneWidget);
    expect(find.text('106'), findsOneWidget);
    expect(find.text('104'), findsOneWidget);
    await tester
        .tapAt(tester.getTopLeft(find.text('106')) + const Offset(12, 8));
    expect(selected, same(secondAsk));

    await mount('US');
    expect(find.text('105'), findsOneWidget);
    expect(find.text('106'), findsNothing);
    await tester
        .tapAt(tester.getTopLeft(find.text('104')) + const Offset(12, 8));
    expect(selected, same(bid));

    await mount('US', lastPrice: '110.000000000000000001');
    await mount('US', lastPrice: '110.000000000000000002');
    final latest = find.text('110');
    final colors = tester.element(latest).cvColors();
    expect(tester.widget<Text>(latest).style?.color, colors.positive);
    await mount('US', lastPrice: '110.000000000000000001');
    expect(tester.widget<Text>(latest).style?.color, colors.negative);
  });

  for (final isHk in [true, false]) {
    testWidgets(isHk ? '港股限价买入显示手数和委托额' : '美股市价卖出显示股数和市价', (tester) async {
      Get.put<MSXStocksDataController>(_OfflineStocksDataController());
      addTearDown(() => Get.delete<MSXStocksDataController>(force: true));
      final session = MSXUserInfoCase();
      final previousUser = session.getUserInfoCase;
      session.setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
      addTearDown(() => session.setUserInfoCase = previousUser);
      const open = 'Open confirmation';
      final symbol = MSXSpotMarketConfig.fromJson({
        'symbol': isHk ? '00700_hkdj' : 'aapl_usdj',
        'baseCurrency': isHk ? '00700' : 'aapl',
        'market': isHk ? 'HK' : 'US',
      });
      dynamic result;
      await tester.pumpWidget(_app(Builder(builder: (context) {
        return TextButton(
          onPressed: () async {
            result = await showStockOrderConfirmationDialog(
              context,
              symbol: symbol.symbol,
              symbolConfig: symbol,
              state: isHk ? 0 : 1,
              orderType:
                  isHk ? MSXSpotDoOrderModel.limit : MSXSpotDoOrderModel.market,
              price: '350.125',
              amount: '2',
              volume: '700.25',
            );
          },
          child: const Text(open),
        );
      })));
      await tester.pumpAndSettle();
      await tester.tap(find.text(open));
      await tester.pumpAndSettle();
      final dialog = find.byType(MSXStockOrderConfirmationDialog);
      final strings = Lt.of(tester.element(dialog));
      final unit = isHk ? strings.stock_unit_lots : strings.stock_unit_shares;
      expect(find.text('2 $unit'), findsOneWidget);
      expect(find.text(isHk ? strings.flutter_buy : strings.flutter_sell),
          findsOneWidget);
      expect(find.text(strings.market_price),
          isHk ? findsNothing : findsOneWidget);
      expect(find.text(strings.spot_entrust_amount_title),
          isHk ? findsOneWidget : findsNothing);

      final checkbox = find.byType(MSXCheckboxView);
      expect(tester.widget<MSXCheckboxView>(checkbox).value, isFalse);
      if (isHk) {
        await tester.tap(find.text(strings.no_tips_reset));
        await tester.pump();
        expect(tester.widget<MSXCheckboxView>(checkbox).value, isTrue);
      }
      await tester.tap(find.text(strings.jc_sure));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(result, {'isChecked': isHk});
    });
  }
}

Widget _app(Widget body, {List<NavigatorObserver> observers = const []}) {
  return ProviderScope(
      child: MaterialApp(
    navigatorObservers: observers,
    locale: const Locale('en'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: body),
  ));
}

class _OfflineStocksDataController extends MSXStocksDataController {
  // 保留真实缓存查询，隔离初始化时的 HTTP、连接状态和 WebSocket。
  @override
  // ignore: must_call_super
  void onInit() {}
}
