import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_pair_selection.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_history.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  for (final market in [MSXKlineMarketType.uType, MSXKlineMarketType.cType]) {
    testWidgets('${market.name} 点击历史币对返回市场和配置，关闭后可继续操作及再次切换', (tester) async {
      final fixture = _HistoryFixture(market);
      await fixture.mount(tester);

      for (final symbol in fixture.symbols) {
        await tester.tap(find.text('打开币对'));
        await tester.pumpAndSettle();
        expect(find.byType(MSXFutureDrawerSearchHistory), findsOneWidget);
        await tester.tap(find.descendant(
          of: find.byWidgetPredicate((widget) =>
              widget is MSX_HistoryItemWidget &&
              identical(widget.infoItem, symbol)),
          matching: find.byType(InkWell),
        ));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(MSXFutureDrawerSearchHistory), findsNothing);
        expect(fixture.selection?.marketType, market);
        expect(fixture.selection?.symbolModel, same(symbol));
        expect(find.text('已选择 ${symbol.symbol}'), findsOneWidget);
        // 验证退出后遮罩不再拦截触摸，而不只是 Future 收到了结果。
        await tester.tap(find.text('页面操作'));
        await tester.pump();
      }
      expect(fixture.pageActions, 2);
    });
  }

  testWidgets('取消历史币对弹窗返回空值，不改变币对且页面仍可操作', (tester) async {
    final fixture = _HistoryFixture(MSXKlineMarketType.uType);
    await fixture.mount(tester);
    await tester.tap(find.text('打开币对'));
    await tester.pumpAndSettle();
    // 点击底部弹窗之外的真实遮罩关闭。
    await tester.tapAt(const Offset(10, 100));
    await tester.pumpAndSettle();

    expect(fixture.completedSelections, 1);
    expect(fixture.selection, isNull);
    expect(find.text('未选择'), findsOneWidget);
    expect(find.byType(MSXFutureDrawerSearchHistory), findsNothing);
    await tester.tap(find.text('页面操作'));
    await tester.pump();
    expect(fixture.pageActions, 1);
    expect(tester.takeException(), isNull);
  });
}

class _HistoryFixture {
  _HistoryFixture(this.market);

  final MSXKlineMarketType market;
  final symbols = ['btc_usdt', 'eth_usdt']
      .map((symbol) => MSXFuturesSymbolModel.fromMap({
            'symbol': symbol,
            'baseCoin': symbol.split('_').first,
            'quoteCoin': 'usdt',
            'contractType': 'PERPETUAL',
            'contractSize': '0.001',
          }))
      .toList();
  MSXFuturesPairSelection? selection;
  int completedSelections = 0;
  int pageActions = 0;

  Future<void> mount(WidgetTester tester) async {
    // 只注入本地历史快照，不注册 Controller，避免启动 HTTP、WS 和原生存储。
    final controller = MSXFutureDrawerSearchController(
      fromPageName: 'drawer',
      coinType: market,
    )..historyData = symbols;
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: StatefulBuilder(builder: (context, setState) {
            return Column(children: [
              Text(selection == null
                  ? '未选择'
                  : '已选择 ${selection!.symbolModel.symbol}'),
              TextButton(
                onPressed: () async {
                  // 与 MSXMarketFuture.openSpotDrawer 相同的返回类型约束和路由生命周期。
                  final result =
                      await showModalBottomSheet<MSXFuturesPairSelection>(
                    context: context,
                    builder: (_) => MSXFutureDrawerSearchHistory(
                      controller: controller,
                    ),
                  );
                  completedSelections++;
                  if (!context.mounted) return;
                  setState(() {
                    if (result != null) selection = result;
                  });
                },
                child: const Text('打开币对'),
              ),
              TextButton(
                onPressed: () => pageActions++,
                child: const Text('页面操作'),
              ),
            ]);
          }),
        ),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    ));
    await tester.pumpAndSettle();
  }
}
