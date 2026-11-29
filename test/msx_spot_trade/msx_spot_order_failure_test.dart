import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
// SDK 的 Pigeon 通道仅在原生边界隔离，保留真实埋点编码与交易流程。
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:firebase_analytics_platform_interface/src/pigeon/messages.pigeon.dart';
// The pinned Firebase SDK exposes its platform test harness through this package.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_request/msx_order_outcome.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_order_submission.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
        'dev.flutter.pigeon.firebase_analytics_platform_interface.FirebaseAnalyticsHostApi.logEvent',
        FirebaseAnalyticsHostApi.pigeonChannelCodec,
      ),
      (_) async => <Object?>[null],
    );
  });

  for (final product in MSXSpotProduct.values) {
    test('${product.name} 所有下单类型复用现货路径并保留下单字段', () async {
      final dio = Dio();
      addTearDown(dio.close);
      final requests = <RequestOptions>[];
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options);
        handler.resolve(Response(requestOptions: options, statusCode: 200,
            data: {'code': 0, 'data': null}));
      }));
      final repo = MSXSpotTradeRepository(product: product,
          orderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'));
      // 普通、特殊与集合竞价下单均验证实际发出的请求，禁止只检查路径常量。
      for (final type in MSXSpotDoOrderModel.values) {
        await repo.doOrder(MSXSpotMarketConfig(symbol: 'aapl_usdt'),
            state: 0, orderType: type, bizType: MSXBizType.spot,
            price: '182.11', quantity: '1', triggerPrice: '180');
      }
      await repo.doOrder(MSXSpotMarketConfig(symbol: 'aapl_usdt', isListing: 1),
          state: 1, orderType: MSXSpotDoOrderModel.limit,
          bizType: MSXBizType.spot, price: '182.11', quantity: '1');
      for (var i = 0; i < MSXSpotDoOrderModel.values.length; i++) {
        final type = MSXSpotDoOrderModel.values[i];
        final ordinary = type == MSXSpotDoOrderModel.limit ||
            type == MSXSpotDoOrderModel.market;
        expect(requests[i].uri.path,
            '/ex/spot/order/${ordinary ? 'order' : 'entrust-order'}');
        expect(requests[i].method, 'POST');
        expect(requests[i].data['type'],
            ['LIMIT', 'MARKET', 'ENTRUST_PROFIT', 'ENTRUST_TRACK'][i]);
        expect(requests[i].data['symbol'], 'aapl_usdt');
        expect(requests[i].data['bizType'], 'SPOT');
        expect(requests[i].data['quantity'], '1');
      }
      expect(requests.last.uri.path, '/ex/spot/order/pre-order');
      expect(requests.last.data['side'], 'SELL');
    });

    test('${product.name} retains rejection and timeout without resubmitting',
        () async {
      final dio = Dio();
      addTearDown(dio.close);
      final paths = <String>[];
      DioException? timeout;
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        paths.add(options.uri.path);
        if (paths.length == 1) {
          handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: {'rc': 1, 'mc': 'ORDER_008', 'ma': <String>[]},
          ));
          return;
        }
        timeout = DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
        handler.reject(timeout!);
      }));
      final repo = MSXSpotTradeRepository(
        product: product,
        orderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
      );
      Future<dynamic> request() => repo.doOrder(
            null,
            state: 0,
            orderType: MSXSpotDoOrderModel.limit,
            bizType: MSXBizType.spot,
            price: '100',
            quantity: '1',
          );

      await expectLater(
        request(),
        throwsA(isA<MSXJCBizError>().having((e) => e.mc, 'mc', 'ORDER_008')),
      );

      final feedback = Completer<void>();
      final feedbackStarted = Completer<void>();
      var loading = false;
      final submission = MSXSpotOrderSubmission(
        showLoading: () => loading = true,
        dismissLoading: () => loading = false,
      );
      addTearDown(submission.dispose);
      final result = submission.run(request, onFailure: (error) async {
        expect(error, same(timeout));
        expect(msxOrderOutcomeIsUnknown(error), isTrue);
        expect(loading, isFalse);
        feedbackStarted.complete();
        await feedback.future;
      });

      await feedbackStarted.future;
      expect(submission.value, isTrue);
      expect(await submission.run(request), isNull);
      const path = '/ex/spot/order/order';
      expect(paths, [path, path]);
      feedback.complete();
      expect(await result, isNull);
      expect(submission.value, isFalse);
    });
  }
}
