import 'dart:convert';
import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_config_gate.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_symbol_currency_choose_sheet.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_alert/msx_spot_symbol_select_alert.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_controller/msx_screen_controller.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

const _ordinary = MSXKlineMarketType.uType;
const _rwa = MSXKlineMarketType.rwaFutures;

Map<String, Object> _contract(String symbol) => {
      'symbol': symbol,
      'contractType': 'PERPETUAL',
    };

Future<void> _mount(WidgetTester tester, Widget child) async {
  await Lokalise.initMock();
  await tester.pumpWidget(MSXAppTheme(
    theme: MSXAppThemeData.dark(),
    child: MaterialApp(
      theme: MSXJCThemeData.dark,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      navigatorObservers: [defaultLifecycleObserver],
      home: Scaffold(body: child),
    ),
  ));
  await tester.pumpAndSettle();
}

Response<dynamic> _response(RequestOptions request, Object result) => Response(
      requestOptions: request,
      statusCode: 200,
      data: {'rc': 0, 'result': result},
    );

/// RWA 合约目录请求按 gzip 字节接收，夹具也按字节返回，和真实响应形态一致。
Response<dynamic> _gzipResponse(RequestOptions request, Object result) =>
    Response(
      requestOptions: request,
      statusCode: 200,
      data: gzip.encode(utf8.encode(jsonEncode({'rc': 0, 'result': result}))),
      headers: Headers.fromMap({
        'content-encoding': ['gzip'],
      }),
    );

Finder get _checkmark => find.byWidgetPredicate((widget) {
      if (widget is! SvgPicture) return false;
      final loader = widget.bytesLoader;
      return loader is SvgAssetLoader &&
          loader.assetName == MsximageAsset.assetSvgMsxIconsIconChecked;
    });

Finder get _clearSearch => find.byWidgetPredicate((widget) {
      return widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              MsximageAsset.assetWebpMsxIconsSearchCleanIcon;
    });

Future<void> _search(WidgetTester tester, String value) async {
  await tester.enterText(find.byType(TextField), value);
  await tester.pumpAndSettle();
}

void main() {
  for (final scenario in const [
    MapEntry(_ordinary, MSXJCHistoryPageType.history),
    MapEntry(_rwa, MSXJCHistoryPageType.history),
    MapEntry(_ordinary, MSXJCHistoryPageType.current),
  ]) {
    final market = scenario.key;
    final pageType = scenario.value;
    testWidgets('${market.name} ${pageType.name} 使用本市场合约搜索并按原始币对筛选',
        (tester) async {
      final isRwa = market == _rwa;
      final first = isRwa ? 'tsm_usdt' : 'eth_usdt';
      final second = isRwa ? 'aapl_usdt' : 'btc_usdt';
      final firstLabel = '${first.replaceAll('_', '').toUpperCase()} 永续';
      final secondLabel = '${second.replaceAll('_', '').toUpperCase()} 永续';
      final queries = <RequestOptions>[];
      final configQueries = <RequestOptions>[];
      RequestOptions? pendingRequest;
      RequestInterceptorHandler? pendingResponse;
      void Function()? completeCurrentTotal;
      final http = MSXRequest();
      // 当前委托销毁时会接触 WebSocket 单例，测试只保留本地 HTTP 拦截。
      final previousBlocked = MSXEnvironmentSwitchGate.blocked;
      MSXEnvironmentSwitchGate.blocked = true;
      final previousHost = http.host;
      http.host = 'fixture.invalid';
      // 挂载真实订单列表和 RWA 配置门，在发送边界返回内存数据。
      final interceptor = InterceptorsWrapper(onRequest: (request, handler) {
        if (request.uri.path == futuresMarketSymbolListPath(_rwa)) {
          configQueries.add(request);
          handler.resolve(_gzipResponse(
              request, [_contract(first), _contract(second)]));
        } else if (request.uri.path.endsWith('/symbol/coins')) {
          handler.resolve(_response(request, []));
        } else if (request.uri.path.endsWith('/account/info')) {
          handler.resolve(
              Response(requestOptions: request, statusCode: 200, data: {}));
        } else if (request.uri.path.endsWith('/entrust/profit-list')) {
          completeCurrentTotal = () => handler.resolve(_response(request, {
                'items': [
                  {'symbol': first},
                ],
              }));
        } else if (request.uri.path.endsWith('/entrust/track-list')) {
          handler.resolve(_response(request, {'items': []}));
        } else if (request.uri.path.endsWith('/order-entrust/list')) {
          if (request.queryParameters['type'] == 'ORDER') queries.add(request);
          if (isRwa && request.queryParameters['symbol'] == first) {
            pendingRequest = request;
            pendingResponse = handler;
            return;
          }
          handler.resolve(_response(request, {'items': []}));
        } else {
          fail('Unexpected path ${request.uri.path}');
        }
      });
      http.dioForTesting.interceptors.insert(0, interceptor);
      addTearDown(() {
        MSXEnvironmentSwitchGate.blocked = previousBlocked;
        http.host = previousHost;
        http.dioForTesting.interceptors.remove(interceptor);
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final ordinarySymbols =
          container.read(futuresStateProvider(type: _ordinary).notifier);
      ordinarySymbols.updateAllSymbolList(
        (isRwa ? ['btc_usdt'] : [first, second])
            .map((symbol) => MSXFuturesSymbolModel.fromMap(_contract(symbol)))
            .toList(),
      );
      final screen = MSXScreenController();
      addTearDown(screen.dispose);
      await _mount(
        tester,
        UncontrolledProviderScope(
          container: container,
          child: Consumer(builder: (_, ref, __) {
            kGlobalRef = ref;
            return MSXFuturesHistoryConfigGate(
              market: market,
              child: MSXJCFuturesHistoryList(
                coinType: market,
                pageType: pageType,
                controller: screen,
              ),
            );
          }),
        ),
      );
      expect(queries, hasLength(1));
      expect(queries.last.uri.path,
          '${market.futuresApiPath('trade')}/order-entrust/list');
      expect(queries.last.queryParameters['state'],
          pageType == MSXJCHistoryPageType.current ? 'UNFINISHED' : 'HISTORY');
      expect(queries.last.queryParameters, isNot(contains('symbol')));
      if (isRwa) {
        expect(configQueries.single.queryParameters['assetType'], 'rwa');
        expect(container.read(futuresStateProvider(type: _rwa)).allSymbolList,
            isEmpty);
      }

      await tester.tap(find.text('全部合约'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(_checkmark, findsOneWidget);
      if (isRwa) expect(find.text('BTCUSDT 永续'), findsNothing);
      await _search(tester, 'no-such-contract');
      expect(find.text(firstLabel), findsNothing);
      expect(find.byType(MSXEmptyDataWidget), findsWidgets);
      expect(queries, hasLength(1));

      await _search(tester, ' ${first.toUpperCase()} ');
      expect(find.text(firstLabel), findsOneWidget);
      expect(find.text(secondLabel), findsNothing);
      if (!isRwa) {
        final symbols =
            container.read(futuresStateProvider(type: market)).allSymbolList;
        ordinarySymbols.updateAllSymbolList(symbols.reversed.toList());
      }
      await tester.tap(find.text(firstLabel));
      await tester.pumpAndSettle();
      expect(queries.last.queryParameters['symbol'], first);
      expect(queries.last.queryParameters['page'], 1);
      expect(find.text(firstLabel), findsOneWidget);
      if (pageType == MSXJCHistoryPageType.current) {
        completeCurrentTotal!();
        await tester.pumpAndSettle();
        expect(find.text('止盈止损(1)'), findsOneWidget);
      }

      await tester.tap(find.text(firstLabel));
      await tester.pumpAndSettle();
      expect(_checkmark, findsOneWidget);
      await _search(tester, second.split('_').first.toUpperCase());
      await tester.tap(find.text(secondLabel));
      await tester.pumpAndSettle();
      expect(queries.last.queryParameters['symbol'], second);
      final lateRequest = pendingRequest;
      if (lateRequest != null) {
        pendingResponse!.resolve(_response(lateRequest, {
          'items': [
            {'symbol': 'old_rwa_usdt', 'origQty': '1', 'executedQty': '0'}
          ],
        }));
        await tester.pumpAndSettle();
        expect(find.text('OLDRWAUSDT'), findsNothing);
      }

      await tester.tap(find.text(secondLabel));
      await tester.pumpAndSettle();
      final sheetContext = tester.element(find.byType(TextField));
      Navigator.of(sheetContext).pop();
      await tester.pumpAndSettle();
      expect(queries, hasLength(3));
      expect(find.text(secondLabel), findsOneWidget);

      await tester.tap(find.text(secondLabel));
      await tester.pumpAndSettle();
      await _search(tester, second.split('_').first);
      await tester.tap(_clearSearch);
      await tester.pumpAndSettle();
      await tester.tap(find.text('全部合约'));
      await tester.pumpAndSettle();
      expect(queries, hasLength(4));
      expect(queries.last.queryParameters, isNot(contains('symbol')));
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  }

  for (final market in [_ordinary, _rwa]) {
    testWidgets('${market.name} 资金流水搜索币种并按原始代码筛选', (tester) async {
      final http = MSXRequest();
      final oldHost = http.host;
      http.host = 'fixture.invalid';
      final queries = <RequestOptions>[];
      var coins = ['btc', 'usdt'];
      final interceptor = InterceptorsWrapper(onRequest: (request, handler) {
        if (request.uri.path.endsWith('/symbol/coins')) {
          handler.resolve(_response(request, coins));
        } else {
          expect(request.uri.path,
              '${market.futuresApiPath('user')}/balance/bills');
          queries.add(request);
          handler.resolve(_response(request, {'items': []}));
        }
      });
      http.dioForTesting.interceptors.insert(0, interceptor);
      addTearDown(() {
        http.host = oldHost;
        http.dioForTesting.interceptors.remove(interceptor);
      });
      final screen = MSXScreenController();
      addTearDown(screen.dispose);
      await _mount(
        tester,
        ProviderScope(
          child: MSXJCFuturesHistoryList(
            coinType: market,
            pageType: MSXJCHistoryPageType.capital,
            controller: screen,
          ),
        ),
      );
      final context = tester.element(find.byType(MSXJCFuturesHistoryList));
      final strings = Lt.of(context);
      expect(queries.single.queryParameters, isNot(contains('coin')));
      await tester.tap(find.text(strings.all_coin));
      await tester.pumpAndSettle();
      expect(
          find.byWidgetPredicate((widget) =>
              widget is TextField &&
              widget.decoration?.hintText == strings.search_coin),
          findsOneWidget);
      await _search(tester, ' usD ');
      expect(find.text('USDT'), findsOneWidget);
      expect(find.text('BTC'), findsNothing);
      coins = coins.reversed.toList();
      await tester.tap(find.text('USDT'));
      await tester.pumpAndSettle();
      expect(queries.last.queryParameters['coin'], 'usdt');
      await tester.tap(find.text('USDT'));
      await tester.pumpAndSettle();
      expect(_checkmark, findsOneWidget);
      await tester.tap(find.text(strings.all_coin));
      await tester.pumpAndSettle();
      expect(queries, hasLength(3));
      expect(queries.last.queryParameters, isNot(contains('coin')));
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  }

  for (final searchCurrency in [true, false]) {
    testWidgets('资产和订单历史保留原币种或币对选项 ID，searchCurrency=$searchCurrency',
        (tester) async {
      final selected = <Pair<String, String?>>[];
      final all = Pair<String, String?>('全部', searchCurrency ? null : '-1');
      final market = Pair<String, String?>(
          searchCurrency ? 'usdt' : 'BTC_USDT', 'fixture-id');
      await _mount(tester, Builder(builder: (context) {
        return TextButton(
          onPressed: () => showMSXSymbolCurrencyChooseSheet(
            context,
            options: [all, market],
            selectedId: selected.isEmpty ? all.second : selected.last.second,
            searchCurrency: searchCurrency,
            onSelected: selected.add,
          ),
          child: const Text('打开筛选'),
        );
      }));
      await tester.tap(find.text('打开筛选'));
      await tester.pumpAndSettle();
      expect(_checkmark, findsOneWidget);
      await _search(tester, 'fixture-id');
      await tester.tap(find.text(market.first.toUpperCase()));
      await tester.pumpAndSettle();
      expect(selected.single, same(market));
      await tester.tap(find.text('打开筛选'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('全部'));
      await tester.pumpAndSettle();
      expect(selected.last, same(all));
      expect(find.byType(TextField), findsNothing);
    });
  }

  testWidgets('现货继续显示原币对，清空搜索后可选择全部交易对', (tester) async {
    final spot =
        MSXSpotMarketConfig(symbol: 'btc_usdt', displayName: 'BTC/USDT');
    final selections = <MSXSpotMarketConfig?>[];
    await _mount(
      tester,
      Builder(builder: (context) {
        return TextButton(
          onPressed: () => spotSymbolSelect(
            context,
            symbolList: [null, spot],
            hasSelectSymbol: spot,
            callBack: selections.add,
          ),
          child: const Text('选择币对'),
        );
      }),
    );
    await tester.tap(find.text('选择币对'));
    await tester.pumpAndSettle();
    await _search(tester, 'BTC');
    expect(find.text('BTC/USDT'), findsOneWidget);
    expect(_checkmark, findsOneWidget);
    await tester.tap(_clearSearch);
    await tester.pumpAndSettle();
    await tester.tap(find.text('全部交易对'));
    await tester.pumpAndSettle();
    expect(selections, [null]);
    expect(tester.takeException(), isNull);
  });
}
