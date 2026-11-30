import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_open_orders_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_positions_total_pnl.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  test('总盈亏正数补充加号并保留两位小数', () {
    expect(formatTotalPnlValue(Decimal.parse('377.7')), '+377.70 USDT');
  });

  test('总盈亏负数保留负号，零不添加符号', () {
    expect(formatTotalPnlValue(Decimal.parse('-893.84')), '-893.84 USDT');
    expect(formatTotalPnlValue(Decimal.parse('0')), '0 USDT');
  });

  test('大额盈亏相抵后保留精确的两位小数', () {
    final pnl = Decimal.parse('9007199254740992.58') -
        Decimal.parse('9007199254740992');
    expect(formatTotalPnlValue(pnl), '+0.58 USDT');
    expect(formatTotalPnlValue(-pnl), '-0.58 USDT');
  });

  test('单个有效持仓也展示总盈亏栏', () {
    expect(shouldShowTotalPnl(1), isTrue);
    expect(shouldShowTotalPnl(0), isFalse);
  });

  testWidgets('总盈亏图标与文案间距为 8，持仓与当前委托卡片币名与永续间距为 4',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const market = MSXKlineMarketType.uType;
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'btc_usdt',
      'baseCoin': 'btc',
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractType': 'PERPETUAL',
      'contractSize': '0.001',
      'quoteCoinDisplayPrecision': 2,
      'baseCoinDisplayPrecision': 4,
    });
    final notifier = container.read(futuresStateProvider(type: market).notifier);
    notifier.updateAllSymbolList([symbol]);
    notifier.updateSymbol(symbol);

    final positionModel = MSXFuturesPositionModel.fromMap({
      'symbol': 'btc_usdt',
      'contractType': 'PERPETUAL',
      'positionSide': 'LONG',
      'positionType': 'CROSS',
      'positionSize': '1',
      'entryPrice': '50000',
      'leverage': 10,
    });
    final orderModel = MSXFuturesOrderModel.fromMap({
      'id': 1,
      'symbol': 'btc_usdt',
      'type': 'LIMIT',
      'state': 'NEW',
      'side': 'BUY',
      'orderSide': 'OPEN',
      'origQty': '1',
      'executedQty': '0',
      'price': '50000',
      'leverage': 10,
      'positionSide': 'LONG',
    });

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
            body: Consumer(
              builder: (context, ref, _) {
                kGlobalRef = ref;
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      const MSXPositionsTotalPnlWidget(coinType: market),
                      MSXJCPositionListCell(
                        coinType: market,
                        positionModel: positionModel,
                        symbolChangeCallBack: (_) {},
                        closeMarketAllBlock: (_) async {},
                        backHandOrderBlock: (_) async {},
                        submissionGuard: MSXFuturesFollowUpSubmissionGuard(),
                        closePositionCallback: (_) {},
                        dealPosition: () {},
                      ),
                      MSXJCOpenOrdersCell(
                        coinType: market,
                        orderM: orderModel,
                        tabType: MSXFuturesEntrustTabType.limit,
                        symbolChangeCallBack: (_) {},
                        cancelEntrustBlock: (_) {},
                        trackingOrdersBlock: (_) {},
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final l10n =
        Lt.of(tester.element(find.byType(MSXPositionsTotalPnlWidget)));

    // 总盈亏图标与「总盈亏」间距为 8
    final pnlIconFinder = find.descendant(
      of: find.byType(MSXPositionsTotalPnlWidget),
      matching: find.byWidgetPredicate((widget) {
        if (widget is! SvgPicture) return false;
        final loader = widget.bytesLoader;
        return loader is SvgAssetLoader &&
            loader.assetName == 'assets/images/icon/futures_total_pnl.svg';
      }),
    );
    final pnlTitleFinder = find.descendant(
      of: find.byType(MSXPositionsTotalPnlWidget),
      matching: find.text(l10n.futures_total_profit_loss),
    );
    expect(
      tester.getRect(pnlTitleFinder).left - tester.getRect(pnlIconFinder).right,
      closeTo(8.0, 0.1),
    );

    // 持仓卡片：币名与「永续」间距为 4
    final posSymbolRect = tester.getRect(find.descendant(
      of: find.byType(MSXJCPositionListCell),
      matching: find.text('BTCUSDT'),
    ));
    final posPerpRect = tester.getRect(find.descendant(
      of: find.byType(MSXJCPositionListCell),
      matching: find.text(l10n.futures_perpetual),
    ));
    expect(posPerpRect.left - posSymbolRect.right, closeTo(4.0, 0.1));

    // 当前委托卡片：币名与「永续」间距为 4
    final orderSymbolRect = tester.getRect(find.descendant(
      of: find.byType(MSXJCOpenOrdersCell),
      matching: find.text('BTCUSDT'),
    ));
    final orderPerpRect = tester.getRect(find.descendant(
      of: find.byType(MSXJCOpenOrdersCell),
      matching: find.text(l10n.futures_perpetual),
    ));
    expect(orderPerpRect.left - orderSymbolRect.right, closeTo(4.0, 0.1));
  });
}
