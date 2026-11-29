import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_config_gate.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  const rwa = MSXKlineMarketType.rwaFutures;
  setUp(() async => Lokalise.initMock());

  Future<void> mount(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    ));
    await tester.pump();
  }

  test('RWA configuration uses shared public route and explicit asset type',
      () {
    expect(futuresMarketSymbolListPath(rwa),
        '/ex/future-u/market/public/symbol/list');
    expect(futuresMarketSymbolListParams(rwa), {'assetType': '1'});
    for (final market in [
      MSXKlineMarketType.uType,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.simUType,
      MSXKlineMarketType.simCType,
    ]) {
      expect(futuresMarketSymbolListPath(market),
          '${market.futuresApiPath('market')}/public/symbol/list');
      // U 本位币合约额外带 assetType=0；币本位、模拟盘保持原参数。
      expect(futuresMarketSymbolListParams(market), {
        'isPredict': true,
        'isDelivery': true,
        if (market == MSXKlineMarketType.uType) 'assetType': '0',
      });
    }
  });

  // 用真实仓库缓存和异步加载门验证顺序：配置落入 RWA 缓存之前不能挂载订单列表。
  // 所有请求由内存 Future 替代，测试不访问账号、MMKV 或外部网络。
  testWidgets('orders mount only after the RWA configuration is cached',
      (tester) async {
    final pending = Completer<List<MSXFuturesSymbolModel>>();
    var calls = 0;
    final repository = MSXFuturesMarketDataRepository(loader: (market) {
      expect(market, rwa);
      calls++;
      return pending.future;
    });
    final gate = MSXFuturesHistoryConfigGate(
      market: rwa,
      loadConfig: () async {
        await repository.load(rwa);
      },
      child: Builder(
          builder: (_) => Text(repository.symbol(rwa, 'spcx_usdt')!.symbol)),
    );
    await mount(tester, gate);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.text('spcx_usdt'), findsNothing);
    pending.complete([
      MSXFuturesSymbolModel.fromMap(
          {'symbol': 'spcx_usdt', 'pricePrecision': 8}),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('spcx_usdt'), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    expect(repository.peek(MSXKlineMarketType.uType), isEmpty);
    await mount(tester, gate);
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed configuration shows retry and then mounts orders',
      (tester) async {
    var calls = 0;
    await mount(
        tester,
        MSXFuturesHistoryConfigGate(
          market: rwa,
          loadConfig: () async {
            if (++calls == 1) throw StateError('offline');
          },
          child: const Text('orders'),
        ));
    await tester.pumpAndSettle();
    expect(find.text('orders'), findsNothing);
    expect(find.byType(TextButton), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('orders'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('late completion after page disposal does not update state',
      (tester) async {
    final pending = Completer<void>();
    await mount(
        tester,
        MSXFuturesHistoryConfigGate(
          market: rwa,
          loadConfig: () => pending.future,
          child: const Text('orders'),
        ));
    await tester.pumpWidget(const SizedBox());
    pending.completeError(StateError('offline'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ordinary futures do not wait for the RWA configuration loader',
      (tester) async {
    await mount(
        tester,
        MSXFuturesHistoryConfigGate(
          market: MSXKlineMarketType.uType,
          loadConfig: () async => fail('ordinary market must not use RWA gate'),
          child: const Text('ordinary orders'),
        ));
    expect(find.text('ordinary orders'), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
  });

  for (final current in [true, false]) {
    testWidgets(
        'missing config keeps ${current ? 'current' : 'history'} order visible without null crash',
        (tester) async {
      final order = MSXFuturesOrderModel.fromMap({
        'symbol': 'removed_rwa_usdt',
        'origQty': '1',
        'executedQty': '0',
      });
      await mount(
          tester,
          current
              ? MSXJCFuturesCurrentCell(
                  coinType: rwa,
                  orderModel: order,
                  entrustTabType: MSXFuturesEntrustTabType.limit,
                  reloadDataBlcok: null,
                )
              : MSXJCFuturesHistoryCell(
                  onTap: null,
                  coinType: rwa,
                  orderModel: order,
                  entrustTabType: MSXFuturesEntrustTabType.limit,
                ));
      expect(find.text('REMOVEDRWAUSDT'), findsOneWidget);
      expect(find.text('--'), findsOneWidget);
      expect(find.byType(TextButton), current ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('missing configuration cancel action is still callable',
      (tester) async {
    var cancels = 0;
    await mount(
        tester,
        MSXFuturesOrderConfigUnavailable(
          symbol: 'spcx_usdt',
          onCancel: () => cancels++,
        ));
    await tester.tap(find.byType(TextButton));
    expect(cancels, 1);
  });
}
