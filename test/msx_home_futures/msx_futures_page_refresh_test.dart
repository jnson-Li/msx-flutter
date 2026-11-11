import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_home_futures/msx_futures_page_list.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';

MSXFuturesSymbolModel _config(String symbol) => MSXFuturesSymbolModel.fromMap({
      'symbol': symbol,
      'baseCoin': symbol.split('_').first,
      'quoteCoin': 'usdt',
      'contractSize': '0.001',
      'minQty': 1,
    });

// 挂载生产页面 State，保留 _refreshData、_initPageData、加载门控及销毁流程。
// 只替换与刷新时序无关的视图、启动订阅和外部请求，测试不自行拼装 retry 回调。
class _RefreshPage extends MSXJCHomeFuturesPageList {
  _RefreshPage({
    super.key,
    required super.coinType,
    required super.symbolChangeController,
    required this.directory,
  }) : super(openFuturesDrawer: (_) {});

  final MSXFuturesMarketDataRepository directory;

  @override
  _RefreshPageState createState() => _RefreshPageState();
}

class _RefreshPageState extends MSX_JCHomeFuturesPageListState {
  final calls = <String>[];
  MSXFuturesSymbolModel? selected;

  @override
  void initializeTradingPage() {}

  @override
  void onLifecycleEvent(LifecycleEvent event) {}

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();

  @override
  bool get hasUsableConfiguration => isUsableFuturesConfig(selected);

  @override
  void refreshTradeBanners() {}

  @override
  Future<void> loadSymbolDirectory({required bool noCache}) async {
    calls.add('directory:$noCache');
    final page = widget as _RefreshPage;
    final rows = await page.directory.load(page.coinType, refresh: noCache);
    if (mounted) selected = rows.single;
  }

  @override
  void loadConfiguredMarketData() {
    calls.add('phase-b');
    fetchIndexPrice();
  }

  @override
  void fetchIndexPrice() => calls.add('index:${selected?.symbol}');
}

void main() {
  setUp(() async => Lokalise.initMock());

  // 首页已预热有效目录，但当前交易页尚未绑定币对。刷新必须忽略暖缓存，
  // 等配置请求完成后才触发阶段 B；否则漏传强刷参数也可能被普通冷启动掩盖。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    group(market.name, () {
      late Completer<List<MSXFuturesSymbolModel>> response;
      late MSXFuturesMarketDataRepository directory;
      late GlobalKey<_RefreshPageState> key;
      late MSXSymbolChangeController controller;
      late int requests;

      setUp(() async {
        requests = 0;
        directory = MSXFuturesMarketDataRepository(loader: (_) {
          requests++;
          return requests == 1
              ? Future.value([_config('old_usdt')])
              : response.future;
        });
        await directory.load(market);
        key = GlobalKey<_RefreshPageState>();
        controller = MSXSymbolChangeController();
      });

      tearDown(() => controller.dispose());

      Future<void> mount(WidgetTester tester) async {
        response = Completer<List<MSXFuturesSymbolModel>>();
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              navigatorObservers: [LifecycleObserver()],
              home: _RefreshPage(
                key: key,
                coinType: market,
                symbolChangeController: controller,
                directory: directory,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(_RefreshPage), findsOneWidget);
      }

      testWidgets('页面刷新强制请求目录并等待完成后才发指数价格请求', (tester) async {
        await mount(tester);
        final state = key.currentState!;
        var completed = false;
        final refresh =
            state.refreshTradingData().then((_) => completed = true);
        await tester.pump();

        expect(state.calls, ['directory:true']);
        expect(requests, 2, reason: '页面必须传入强制刷新，不能复用已有暖目录');
        expect(completed, isFalse, reason: '页面刷新必须 await 配置恢复');
        response.complete([_config('new_usdt')]);
        await tester.pump();
        await refresh;

        expect(state.calls, ['directory:true', 'phase-b', 'index:new_usdt']);
        expect(completed, isTrue);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('页面配置失败不发行情请求，再次刷新仍强制加载并可恢复', (tester) async {
        await mount(tester);
        final state = key.currentState!;
        final failed = state.refreshTradingData();
        await tester.pump();
        response.completeError(StateError('offline'));
        await tester.pump();
        await failed;
        expect(state.calls, ['directory:true']);
        expect(directory.peek(market).single.symbol, 'old_usdt');

        response = Completer<List<MSXFuturesSymbolModel>>();
        final retry = state.refreshTradingData();
        await tester.pump();
        expect(state.calls, ['directory:true', 'directory:true']);
        expect(requests, 3);
        response.complete([_config('new_usdt')]);
        await tester.pump();
        await retry;
        expect(state.calls, [
          'directory:true',
          'directory:true',
          'phase-b',
          'index:new_usdt',
        ]);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('配置等待期间退出页面，响应返回后不再启动行情', (tester) async {
        await mount(tester);
        final state = key.currentState!;
        final refresh = state.refreshTradingData();
        await tester.pump();
        expect(state.calls, ['directory:true']);

        await tester.pumpWidget(const SizedBox.shrink());
        response.complete([_config('new_usdt')]);
        await tester.pump();
        await refresh;
        expect(state.calls, ['directory:true']);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
