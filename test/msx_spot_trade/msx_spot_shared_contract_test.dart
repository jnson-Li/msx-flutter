import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_api_paths.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

// 回调只使用消息体；替身避免构造真实 Manager 时连接网络及启动重连计时器。
class _WsManager implements SpotPrivateWsManager {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Listener implements MSXTradeChangedListener {
  final balances = <MSXSpotBalance>[];
  final orders = <MSXSpotOrderInfo>[];

  @override
  void didReceiveTradeAssetChanged(MSXAvailableAsset data) {}

  @override
  void didReceiveTradeAssetChangeNotices(MSXSpotBalance balance) {
    balances.add(balance);
  }

  @override
  void didReceiveTradeOrderChanged(
      List<MSXSpotOrderInfo>? list,
      List<MSXSpotOrderInfo>? profitTrackList,
      MSXSpotOrderInfo? data,
      MSXBizType? bizType) {
    if (data != null) orders.add(data);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('交易时段保留原有 rwa 路径段', () {
    expect(msxRwaSpotSessionPath, '/ex/spot/rwa-price/public/rwa/spot/session');
  });

  // 两栏共用服务端路径，但行情资产范围与余额查询参数仍各自保留。
  for (final product in MSXSpotProduct.values) {
    final paths = MSXSpotApiPaths(product);
    test('${product.name} 共用订单与余额路径，保留行情资产范围', () {
      for (final resource in [
        'order',
        'open-order',
        'history-order',
        'trade',
        'entrust-order',
        'entrust-order/open',
        'entrust-order/history',
        'pre-order',
        'pre-order/open',
      ]) {
        expect(paths.order(resource), '/ex/spot/order/$resource');
      }
      expect(paths.balances, '/ex/spot/balance/balances');
      expect(paths.symbolAssetType, product == MSXSpotProduct.rwa ? 1 : 0);
      expect(paths.ticker24hQuery(symbol: 'aapl_usdt')['assetType'],
          product == MSXSpotProduct.rwa ? 1 : 0);
    });

    test('${product.name} WS 接收 SPOT，拒绝旧 RWA_SPOT、其他类别和缺失类别', () {
      final listener = _Listener();
      final repository = MSXSpotTradeWsRepository(
        bizType: MSXBizType.spot,
        product: product,
        delegate: listener,
      );
      final manager = _WsManager();
      for (final category in ['SPOT', 'RWA_SPOT', 'LEVER', '', null]) {
        repository.didReceiveBalanceChange(
            manager,
            MSXSpotBalance.fromJson(
                {'z': category, 'c': 'usdt', 'b': '10', 'f': '2'}));
        repository.didReceiveOrderChange(
            manager,
            MSXSpotOrderInfo.fromWsJson({
              'bt': category,
              's': 'aapl_usdt',
              'tp': 'LIMIT',
              'sd': 'BUY'
            }));
      }
      expect(listener.balances.map((e) => e.balanceCategory), ['SPOT']);
      expect(listener.orders.map((e) => e.orderCategory), ['SPOT']);
      expect(
          product.acceptsBalanceForPair(
              category: 'SPOT',
              currency: 'usdt',
              baseCurrency: 'aapl',
              quoteCurrency: 'usdt'),
          isTrue);
      expect(
          product.acceptsBalanceForPair(
              category: 'SPOT',
              currency: 'btc',
              baseCurrency: 'aapl',
              quoteCurrency: 'usdt'),
          isFalse);
    });

    group('${product.name} 真实 Repository 请求契约', () {
      late MSXSpotTradeRepository repository;
      late List<RequestOptions> requests;

      setUp(() {
        requests = [];
        final dio = Dio();
        addTearDown(dio.close);
        dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(Response(
              requestOptions: options,
              statusCode: 200,
              data: {'code': 0, 'data': null}));
        }));
        repository = MSXSpotTradeRepository(
            product: product,
            orderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'));
      });

      test('当前委托、特殊委托和集合竞价使用共用 GET 路径', () async {
        await repository.getTradeEntrust(bizType: MSXBizType.spot);
        await repository.getEntrustOrderProfitTrack(bizType: MSXBizType.spot);
        await repository.getPreOrderTradeEntrust();
        expect(requests.map((e) => '${e.method} ${e.uri.path}'), [
          'GET /ex/spot/order/open-order',
          'GET /ex/spot/order/entrust-order/open',
          'GET /ex/spot/order/pre-order/open',
        ]);
        expect(requests.first.queryParameters['bizType'], 'SPOT');
      });

      test('历史委托和成交明细共用路径，保留订单类型及 orderId 参数', () async {
        for (final type in [
          MSXSpotDoOrderModel.market,
          MSXSpotDoOrderModel.profitLoss,
          MSXSpotDoOrderModel.tracking
        ]) {
          await repository.getSpotHistoryList(
              bizType: MSXBizType.spot,
              hiddenCanceled: true,
              type: type,
              fromId: 'page-2');
        }
        await repository.getHistoryDeal(
            bizType: MSXBizType.spot, orderId: '101');
        expect(requests.map((e) => e.uri.path), [
          '/ex/spot/order/history-order',
          '/ex/spot/order/entrust-order/history',
          '/ex/spot/order/entrust-order/history',
          '/ex/spot/order/trade',
        ]);
        final typeKey = product == MSXSpotProduct.rwa ? 'type' : 'typeStr';
        expect(requests[1].queryParameters[typeKey], 'ENTRUST_PROFIT');
        expect(requests[2].queryParameters[typeKey], 'ENTRUST_TRACK');
        expect(requests.first.queryParameters['fromId'], 'page-2');
        expect(requests.first.queryParameters['hiddenCanceled'], isTrue);
        if (product == MSXSpotProduct.rwa) {
          expect(requests.first.queryParameters.containsKey('type'), isFalse);
        }
        expect(requests.last.queryParameters['orderId'], '101');
      });

      test('改单、单笔撤单和批量撤单保留各自参数位置', () async {
        final body = {'orderId': '101', 'price': '182.11', 'quantity': '1'};
        await repository.modifyOrder(mapValue: body);
        await repository.cancelOrder(
            const Pair(MSXSpotDoOrderModel.market, '101'),
            bizType: MSXBizType.spot);
        await repository.cancelOrder(
            const Pair(MSXSpotDoOrderModel.profitLoss, '102'),
            bizType: MSXBizType.spot);
        await repository.cancelCallAuctionOrder(
            const Pair(MSXSpotDoOrderModel.limit, '103'));
        await repository.cancelAllOrder('aapl_usdt', MSXBizType.spot);
        expect(requests.map((e) => '${e.method} ${e.uri.path}'), [
          'PUT /ex/spot/order/order/101',
          'DELETE /ex/spot/order/order',
          'DELETE /ex/spot/order/entrust-order/102',
          product == MSXSpotProduct.rwa
              ? 'DELETE /ex/spot/order/pre-order/103'
              : 'DELETE /ex/spot/order/pre-order',
          'DELETE /ex/spot/order/open-order',
        ]);
        expect(
            requests.first.data,
            product == MSXSpotProduct.rwa
                ? {'price': '182.11', 'quantity': '1'}
                : body);
        expect(body['orderId'], '101');
        expect(requests[1].uri.queryParameters['orderId'], '101');
        expect(requests.last.data, {'symbol': 'aapl_usdt', 'bizType': 'SPOT'});
      });
    });
  }
}
