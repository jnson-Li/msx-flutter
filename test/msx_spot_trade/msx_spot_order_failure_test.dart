import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
// The pinned Firebase SDK exposes its platform test harness through this package.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_request/msx_order_outcome.dart';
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
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/firebase_analytics'),
      (_) async => null,
    );
  });

  for (final product in MSXSpotProduct.values) {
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
      final path = product == MSXSpotProduct.rwa
          ? '/ex/spot/order/rwa/order'
          : '/ex/spot/order/order';
      expect(paths, [path, path]);
      feedback.complete();
      expect(await result, isNull);
      expect(submission.value, isFalse);
    });
  }
}
