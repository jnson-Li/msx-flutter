import 'dart:convert';
import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_position_history_cell.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_config_gate.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_symbol_currency_choose_sheet.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_alert/msx_spot_symbol_select_alert.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_controller/msx_screen_controller.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_date_filter_view.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

const _ordinary = MSXKlineMarketType.uType;
const _rwa = MSXKlineMarketType.rwaFutures;

class _CancelResponseCase {
  const _CancelResponseCase(this.kind, this.code, this.payload,
      {this.market = _rwa});

  final MSXFuturesEntrustTabType kind;
  final int code;
  final Object? payload;
  final MSXKlineMarketType market;
}

Map<String, Object> _contract(String symbol) => {
      'symbol': symbol,
      'contractType': 'PERPETUAL',
      'contractSize': '0.01',
    };

Future<void> _mount(WidgetTester tester, Widget child, {bool withToasts = false}) async {
  await Lokalise.initMock();
  await tester.pumpWidget(MSXAppTheme(
    theme: MSXAppThemeData.dark(),
    child: MaterialApp(
      theme: MSXJCThemeData.dark,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      navigatorObservers: [defaultLifecycleObserver],
      navigatorKey: withToasts ? Global.navigatorKey : null,
      builder: withToasts ? EasyLoading.init() : null,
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

ProviderContainer _mixedHistoryCatalog() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  for (final entry in {_ordinary: 'btc_usdt', _rwa: 'aapl_usdt'}.entries) {
    container.read(futuresStateProvider(type: entry.key).notifier)
        .updateAllSymbolList([
      MSXFuturesSymbolModel.fromMap({
        ..._contract(entry.value),
        'pair': entry.value,
        'underlyingType': 'U_BASED',
        'baseCoin': entry.key == _rwa ? 'aapl' : 'btc',
        'quoteCoin': 'usdt',
        'quoteCoinDisplayPrecision': 4,
        'contractSizeString': entry.key == _rwa ? '0.001' : '0.01',
      }),
    ]);
  }
  return container;
}

void _mockHistoryHttp(InterceptorsWrapper interceptor) {
  final http = MSXRequest();
  final previous = http.host;
  http.host = 'fixture.invalid';
  http.dioForTesting.interceptors.insert(0, interceptor);
  addTearDown(() {
    http.dioForTesting.interceptors.remove(interceptor);
    http.host = previous;
  });
}

Future<MSXScreenController> _mountHistory(
  WidgetTester tester,
  ProviderContainer container,
  MSXJCHistoryPageType page,
  MSXKlineMarketType market,
) async {
  final screen = MSXScreenController();
  addTearDown(screen.dispose);
  await _mount(tester, UncontrolledProviderScope(
    container: container,
    child: Consumer(builder: (_, ref, __) {
      kGlobalRef = ref;
      return MSXJCFuturesHistoryList(coinType: market, pageType: page, controller: screen);
    }),
  ));
  return screen;
}

Map<String, Object> _positionFixture(String symbol, String id, [Object? assetType]) => {
  'symbol': symbol,
  'id': id,
  if (assetType != null) 'assetType': assetType,
  'contractType': 'PERPETUAL',
  'positionSide': 'LONG',
  'positionType': 1,
  'closePositionSize': '2',
  'maxPositionSize': '2',
  'closeOpenPrice': '350',
  'closePrice': '360',
  'closeProfit': '12.3456',
  'startLeverage': 20,
};

void main() {
  for (final entry in [_ordinary, _rwa]) {
    testWidgets('${entry.name} 仓位历史按行确定品种并丢弃过时的仓位筛选',
        (tester) async {
      final configs = _mixedHistoryCatalog();
      void Function()? completeCrossed;
      final modes = <Object?>[];
      _mockHistoryHttp(InterceptorsWrapper(onRequest: (request, handler) {
        expect(request.uri.path, '/ex/future-u/trade/position/list-history');
        expect(request.queryParameters, isNot(contains('assetType')));
        final mode = request.queryParameters['positionType'];
        modes.add(mode);
        if (mode == 1) {
          completeCrossed = () => handler.resolve(_response(request, {
            'items': [_positionFixture('stale_usdt', '11', 1)],
          }));
        } else {
          handler.resolve(_response(request, {
            'items': [
              if (mode == null) _positionFixture('btc_usdt', '1'),
              _positionFixture('aapl_usdt', '2', '1'),
            ],
          }));
        }
      }));
      await _mountHistory(tester, configs, MSXJCHistoryPageType.position, entry);
      final rows = find.byType(MSXJCFuturesPositionHistoryCell);
      expect(tester.widgetList<MSXJCFuturesPositionHistoryCell>(rows)
          .map((row) => row.coinType), [_ordinary, _rwa]);
      expect(find.text('永续'), findsNWidgets(2));
      expect(find.textContaining('RWA 永续'), findsNothing);
      expect(find.textContaining('0.002', findRichText: true), findsWidgets);

      final strings = Lt.of(tester.element(rows.first));
      final selector = find.byType(MSXItemChooseDialog);
      await tester.tap(find.text(strings.wallet_filte_all).first);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: selector, matching: find.text(strings.full_warehouse)));
      await tester.pumpAndSettle();
      expect(completeCrossed, isNotNull);
      await tester.tap(find.text(strings.full_warehouse).first);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: selector, matching: find.text(strings.futures_isolated)));
      await tester.pumpAndSettle();
      completeCrossed!();
      await tester.pumpAndSettle();
      expect(modes, [null, 1, 2]);
      expect(tester.widget<MSXJCFuturesPositionHistoryCell>(rows).model.symbol,
          'aapl_usdt');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('${entry.name} 资金流水按原始币对显示合约，账户流水无合约名',
        (tester) async {
      final configs = _mixedHistoryCatalog();
      _mockHistoryHttp(InterceptorsWrapper(onRequest: (request, handler) {
        if (request.uri.path.endsWith('/symbol/coins')) {
          handler.resolve(_response(request, ['usdt']));
          return;
        }
        expect(request.uri.path, '/ex/future-u/user/balance/bills');
        handler.resolve(_response(request, {
          'items': [
            {'id': '1', 'symbol': 'aapl_usdt', 'amount': '1.25', 'coin': 'usdt', 'type': 'FEE'},
            {'id': '2', 'symbol': 'btc_usdt', 'assetType': 0, 'amount': '1', 'coin': 'usdt', 'type': 'FEE'},
            {'id': '3', 'amount': '1', 'coin': 'usdt', 'type': 'EXCHANGE'},
          ],
        }));
      }));
      await _mountHistory(tester, configs, MSXJCHistoryPageType.capital, entry);
      expect(find.text('AAPLUSDT 永续', findRichText: true), findsOneWidget);
      expect(find.textContaining('BTCUSDT', findRichText: true), findsOneWidget);
      expect(find.text('--', findRichText: true), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('RWA 自动减仓显示实际盈亏，晚到的旧委托分类不混入',
      (tester) async {
    final configs = _mixedHistoryCatalog();
    void Function()? completeStopOrders;
    _mockHistoryHttp(InterceptorsWrapper(onRequest: (request, handler) {
      if (request.uri.path.endsWith('/entrust/profit-list')) {
        completeStopOrders = () => handler.resolve(_response(request, {
          'items': [{'id': 456, 'symbol': 'aapl_usdt', 'assetType': 1}],
        }));
        return;
      }
      if (request.uri.path.endsWith('/auto-deleverage/history')) {
        expect(request.queryParameters, isNot(contains('assetType')));
        handler.resolve(_response(request, {
          'items': [{
            'id': 23,
            'symbol': 'aapl_usdt',
            'assetType': 1,
            'positionSide': 'LONG',
            'realizedProfit': '-12.3456',
            'quantity': '2',
            'price': '350',
          }],
        }));
        return;
      }
      expect(request.uri.path, '/ex/future-u/trade/order-entrust/list');
      handler.resolve(_response(request, {'items': []}));
    }));
    await _mountHistory(tester, configs, MSXJCHistoryPageType.history, _ordinary);
    final strings = Lt.of(tester.element(find.byType(MSXJCFuturesHistoryList)));
    await tester.tap(find.text(strings.futures_tp_sl));
    await tester.pumpAndSettle();
    final adl = find.text(strings.futures_auto_deleveraging);
    await tester.ensureVisible(adl);
    await tester.tap(adl);
    await tester.pumpAndSettle();
    expect(find.text('-12.3456 USDT', findRichText: true), findsOneWidget);
    completeStopOrders!();
    await tester.pumpAndSettle();
    expect(find.text('-12.3456 USDT', findRichText: true), findsOneWidget);
    expect(find.text('AAPLUSDT'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('仓位历史切换日期后忽略旧页，最新日期继续生效', (tester) async {
    final configs = _mixedHistoryCatalog();
    final startDates = <int>[];
    void Function()? completeOldDate;
    _mockHistoryHttp(InterceptorsWrapper(onRequest: (request, handler) {
      expect(request.uri.path, '/ex/future-u/trade/position/list-history');
      startDates.add(request.queryParameters['startTime'] as int);
      if (startDates.length == 2) {
        completeOldDate = () => handler.resolve(_response(request, {
          'items': [_positionFixture('stale_usdt', '12', 1)],
        }));
        return;
      }
      handler.resolve(_response(request, {
        'items': [_positionFixture('aapl_usdt', '1', 1)],
      }));
    }));
    final screen = await _mountHistory(
        tester, configs, MSXJCHistoryPageType.position, _ordinary);
    final strings = Lt.of(tester.element(find.byType(MSXJCFuturesHistoryList)));
    final dateSheet = find.byType(MSXDateTimeFilterView);

    for (final label in [strings.last_seven_day, strings.last_month]) {
      screen.requestOrderFilter(MSXJCHistoryPageType.position.value);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: dateSheet, matching: find.text(label)));
      await tester.tap(find.descendant(
          of: dateSheet, matching: find.text(strings.confirm)));
      await tester.pumpAndSettle();
    }

    completeOldDate!();
    await tester.pumpAndSettle();
    expect(startDates, hasLength(3));
    expect(startDates[1], greaterThan(startDates[2]));
    final row = tester.widget<MSXJCFuturesPositionHistoryCell>(
        find.byType(MSXJCFuturesPositionHistoryCell));
    expect(row.model.symbol, 'aapl_usdt');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final scenario in const [
    MapEntry(_ordinary, MSXJCHistoryPageType.history),
    MapEntry(_rwa, MSXJCHistoryPageType.history),
    MapEntry(_ordinary, MSXJCHistoryPageType.current),
    MapEntry(_rwa, MSXJCHistoryPageType.current),
  ]) {
    final market = scenario.key;
    final pageType = scenario.value;
    testWidgets('${market.name} ${pageType.name} 默认混合展示并按原始币对筛选',
        (tester) async {
      final isRwa = market == _rwa;
      final first = isRwa ? 'tsm_usdt' : 'eth_usdt';
      final second = isRwa ? 'aapl_usdt' : 'btc_usdt';
      const suffix = ' 永续';
      final firstLabel = '${first.replaceAll('_', '').toUpperCase()}$suffix';
      final secondLabel = '${second.replaceAll('_', '').toUpperCase()}$suffix';
      final queries = <RequestOptions>[];
      final configQueries = <RequestOptions>[];
      var exercisePagination = false;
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
        if (request.uri.path == futuresMarketSymbolListPath(_rwa) &&
            request.queryParameters['assetType'] == '1') {
          configQueries.add(request);
          handler.resolve(
              _gzipResponse(request, [
                _contract('tsm_usdt'),
                {..._contract('aapl_usdt'), 'contractSizeString': '0.001'},
              ]));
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
          final showMixedRows = request.queryParameters['type'] == 'ORDER' &&
              request.queryParameters['symbol'] == null;
          final page = request.queryParameters['page'];
          handler.resolve(_response(request, {'items': [
            if (showMixedRows)
              for (final marketSymbol in ['btc_usdt', 'aapl_usdt'])
                {
                  'id': (marketSymbol == 'btc_usdt' ? 31 : 32) +
                      (page == 2 ? 1000 : 0),
                  'symbol': marketSymbol,
                  if (marketSymbol == 'btc_usdt') 'assetType': 0,
                  'orderType': 'LIMIT',
                  'origQty': '2',
                  'executedQty': '0',
                  'price': '100',
                  'leverage': '2',
                  'state': pageType == MSXJCHistoryPageType.current
                      ? 'NEW' : 'CANCELED',
                },
            if (showMixedRows && exercisePagination && page == 1)
              for (var id = 100; id < 198; id++)
                {
                  'id': id,
                  'symbol': 'btc_usdt',
                  'assetType': 0,
                  'orderType': 'LIMIT',
                  'origQty': '2',
                  'price': '100',
                  'leverage': '2',
                  'state': 'NEW',
                },
          ]}));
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
      expect(queries.last.uri.path, '/ex/future-u/trade/order-entrust/list');
      expect(queries.last.queryParameters, isNot(contains('assetType')));
      expect(queries.last.queryParameters['state'],
          pageType == MSXJCHistoryPageType.current ? 'UNFINISHED' : 'HISTORY');
      expect(queries.last.queryParameters, isNot(contains('symbol')));
      final rowMarkets = pageType == MSXJCHistoryPageType.current
          ? tester.widgetList<MSXJCFuturesCurrentCell>(
              find.byType(MSXJCFuturesCurrentCell)).map((row) => row.coinType)
          : tester.widgetList<MSXJCFuturesHistoryCell>(
              find.byType(MSXJCFuturesHistoryCell)).map((row) => row.coinType);
      expect(rowMarkets, [_ordinary, _rwa]);
      expect(find.text('永续'), findsNWidgets(2));
      expect(find.textContaining('RWA 永续'), findsNothing);
      expect(find.textContaining('0.002', findRichText: true), findsOneWidget);
      if (isRwa) {
        for (final query in configQueries) {
          expect(query.queryParameters['assetType'], '1');
        }
        expect(container.read(futuresStateProvider(type: _rwa)).allSymbolList,
            isEmpty);
      }

      await tester.tap(find.text('全部合约'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(_checkmark, findsOneWidget);
      expect(find.text('BTCUSDT 永续'), findsOneWidget);
      expect(find.text('AAPLUSDT 永续'), findsOneWidget);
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
      expect(queries.last.queryParameters, isNot(contains('assetType')));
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
      exercisePagination = pageType == MSXJCHistoryPageType.current;
      await tester.tap(find.text('全部合约'));
      await tester.pumpAndSettle();
      expect(queries, hasLength(4));
      expect(queries.last.queryParameters, isNot(contains('symbol')));
      if (exercisePagination) {
        final refresher = tester.widget<SmartRefresher>(find.byType(SmartRefresher));
        expect(refresher.enablePullUp, isTrue);
        refresher.onLoading!();
        await tester.pumpAndSettle();
        expect(queries.last.queryParameters['page'], 2);
        expect(queries.last.queryParameters, isNot(contains('assetType')));
        expect(tester.widget<SmartRefresher>(find.byType(SmartRefresher)).enablePullUp,
            isFalse);
      }
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('全部订单筛选为空仍全撤，并提示未确认的类别', (tester) async {
    final previous = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
    final previousBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
    final http = MSXRequest();
    final previousHost = http.host;
    http.host = 'fixture.invalid';
    final writes = <RequestOptions>[];
    var reads = 0;
    final interceptor = InterceptorsWrapper(onRequest: (request, handler) {
      if (request.method == 'POST') {
        writes.add(request);
        handler.resolve(request.uri.path.endsWith('/cancel-all-track')
            ? Response(requestOptions: request, statusCode: 200,
                data: {'rc': 1, 'mc': 'ORDER_008', 'ma': <String>[]})
            : _response(request, true));
      } else if (request.uri.path.endsWith('/account/info')) {
        handler.resolve(_response(request, {'open': false}));
      } else {
        reads++;
        handler.resolve(_response(request, {'items': []}));
      }
    });
    http.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      MSXUserInfoCase().setUserInfoCase = previous;
      MSXEnvironmentSwitchGate.blocked = previousBlocked;
      http.host = previousHost;
      http.dioForTesting.interceptors.remove(interceptor);
    });
    final screen = MSXScreenController();
    addTearDown(screen.dispose);
    await _mount(
      tester,
      ProviderScope(
        child: Consumer(builder: (_, ref, __) {
          kGlobalRef = ref;
          return MSXJCFuturesHistoryList(
            coinType: _rwa,
            pageType: MSXJCHistoryPageType.current,
            controller: screen,
          );
        }),
      ),
    );
    final strings = Lt.of(tester.element(find.byType(MSXJCFuturesHistoryList)));
    final initialReads = reads;
    await tester.tap(find.text(strings.spot_cancel_all));
    await tester.pumpAndSettle();
    expect(find.text(strings.jc_batch_cancellation), findsOneWidget);
    expect(find.text(strings.spot_cancel_all_ordering_tip), findsOneWidget);
    expect(find.textContaining(strings.futures_cancel_include_protection),
        findsNothing);
    expect(find.textContaining(
        '${strings.futures_ordinary_contracts} / ${strings.home_rwa_futures}'),
        findsNothing);
    await tester.tap(find.text(strings.jc_sure));
    await tester.pumpAndSettle();
    expect(writes.map((request) => request.uri.path), [
      '/ex/future-u/trade/order/cancel-all',
      '/ex/future-u/trade/entrust/cancel-all-plan',
      '/ex/future-u/trade/entrust/cancel-all-track',
      '/ex/future-u/trade/entrust/cancel-all-profit-stop',
    ]);
    for (final request in writes) {
      expect(request.queryParameters, isEmpty);
      expect(request.data, {'symbol': ''});
    }
    expect(reads, greaterThan(initialReads));
    expect(find.text(strings.futures_cancel_unconfirmed(strings.futures_tracking)),
        findsOneWidget);
    expect(find.text(strings.futures_cancel_confirmed(
        [strings.futures_current_limit, strings.futures_trigger, strings.futures_tp_sl]
            .join(' / '))), findsOneWidget);
    expect(find.text(strings.spot_all_order_cancel), findsNothing);
    await tester.tap(find.text(strings.confirm));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  for (final scenario in const [
    _CancelResponseCase(MSXFuturesEntrustTabType.limit, 200, '700000000000000123'),
    _CancelResponseCase(MSXFuturesEntrustTabType.limit, 0, '700000000000000124'),
    _CancelResponseCase(MSXFuturesEntrustTabType.limit, 200, null),
    _CancelResponseCase(MSXFuturesEntrustTabType.limit, 200, false, market: _ordinary),
    _CancelResponseCase(MSXFuturesEntrustTabType.limit, 0, false, market: _ordinary),
    _CancelResponseCase(MSXFuturesEntrustTabType.limit, 400, true),
    _CancelResponseCase(MSXFuturesEntrustTabType.limit, 400, true, market: _ordinary),
    _CancelResponseCase(MSXFuturesEntrustTabType.plan, 200, false),
    _CancelResponseCase(MSXFuturesEntrustTabType.stopPL, 200, null),
    _CancelResponseCase(MSXFuturesEntrustTabType.tracking, 200, false),
  ]) {
    final kind = scenario.kind;
    final code = scenario.code;
    final payload = scenario.payload;
    final market = scenario.market;
    final success = code == 0 || code == 200;
    testWidgets('交易记录单笔撤单按业务码 ${market.name} ${kind.name} $code $payload',
        (tester) async {
      final previous = MSXUserInfoCase().getUserInfoCase;
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
      final previousBlocked = MSXEnvironmentSwitchGate.blocked;
      MSXEnvironmentSwitchGate.blocked = true;
      final sharedHttp = MSXRequest();
      final refreshInterceptor = InterceptorsWrapper(onRequest: (options, handler) {
        handler.resolve(_response(options, {'items': []}));
      });
      sharedHttp.dioForTesting.interceptors.insert(0, refreshInterceptor);
      addTearDown(() {
        sharedHttp.dioForTesting.interceptors.remove(refreshInterceptor);
        MSXEnvironmentSwitchGate.blocked = previousBlocked;
        MSXUserInfoCase().setUserInfoCase = previous;
      });
      final requests = <RequestOptions>[];
      var refreshes = 0;
      final dio = Dio()
        ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(Response(requestOptions: options, statusCode: 200,
              data: {'biz': 'future', 'code': code, 'data': payload}));
        }));
      addTearDown(dio.close);
      final client = MSXRequest.forTesting(dio, host: 'fixture.invalid');
      await _mount(
        tester,
        ProviderScope(
          child: MSXJCFuturesCurrentCell(
            coinType: market,
            orderModel: MSXFuturesOrderModel.fromMap({
              'id': '700000000000000123',
              'assetType': market == _rwa ? 1 : 0,
              'symbol': 'fixture_unknown_usdt',
              'entrustId': 'plan-1', 'profitId': 'profit-1', 'trackId': 'track-1',
            }),
            entrustTabType: kind,
            reloadDataBlcok: () => refreshes++,
            repositoryFor: (market) => MSXFuturesRepository(
                type: market, positionOrderRequest: client),
          ),
        ),
        withToasts: true,
      );
      final strings = Lt.of(tester.element(find.byType(MSXJCFuturesCurrentCell)));
      await tester.tap(find.text(strings.spot_cancel_order));
      await tester.pumpAndSettle();
      final request = requests.single;
      expect(request.queryParameters.containsKey('assetType'), isFalse);
      if (kind == MSXFuturesEntrustTabType.limit) {
        expect(request.uri.path, '/ex/future-u/trade/order-entrust/cancel');
        expect(request.queryParameters['id'], '700000000000000123');
        expect(request.queryParameters['type'], 'ORDER');
      }
      if (kind == MSXFuturesEntrustTabType.plan) {
        expect(request.queryParameters['id'], 'plan-1');
        expect(request.queryParameters['type'], 'ENTRUST');
      }
      if (kind == MSXFuturesEntrustTabType.stopPL) {
        expect(request.data, {'profitId': 'profit-1'});
      }
      if (kind == MSXFuturesEntrustTabType.tracking) {
        expect(request.data, {'trackId': 'track-1'});
      }
      expect(refreshes, success ? 1 : 0);
      expect(find.text(strings.spot_order_canceled),
          success ? findsOneWidget : findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox.shrink());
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
          expect(request.uri.path, '/ex/future-u/user/balance/bills');
          expect(request.queryParameters.containsKey('assetType'), isFalse);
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
