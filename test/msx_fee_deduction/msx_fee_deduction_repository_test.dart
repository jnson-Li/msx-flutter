import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_repository.dart';
import 'msx_fee_deduction_model_test.dart' show feeOverviewJson;

// 截获传给公共请求层的错误处理策略，不触发全局登录插件或 Toast。
class _FailingPreferenceRequest implements MSXRequest {
  _FailingPreferenceRequest(this.error);
  final MSXJCBizError error;
  ApiErrorHandler? errorHandler;

  @override
  Future put(
      {required String path,
      String? routeTemplate,
      Map<String, dynamic>? data,
      Map<String, dynamic>? queryParameters,
      CancelToken? cancelToken,
      String? topDomain,
      Map<String, dynamic>? headers,
      ApiErrorHandler? apiErrorHandler,
      bool showNetError = false,
      bool isBehaviorTracker = false}) async {
    errorHandler = apiErrorHandler;
    throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected request method in preference test');
}

void main() {
  // 拦截 Dio 请求，不依赖登录插件或真实网关，验证五种账户范围和四个接口的协议。
  for (final entry in {
    'CRYPTO_SPOT:spot': null,
    'RWA_SPOT:rwa': null,
    'CRYPTO_FUTURES:uType': 'U_BASED',
    'CRYPTO_FUTURES:cType': 'COIN_BASED',
    'RWA_FUTURES:rwaFutures': 'U_BASED',
  }.entries) {
    test('routes and serializes ${entry.key} with per-request idempotency',
        () async {
      final parts = entry.key.split(':');
      final target = MSXFeeDeductionTarget(
          productLine: parts[0],
          scope: parts[1],
          symbolId: '9223372036854775807',
          symbol: 'sol_usdt',
          underlyingType: entry.value);
      final requests = <RequestOptions>[];
      final dio = Dio()
        ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: {
            'biz': target.isFutures ? 'future' : 'spot',
            'code': 200,
            'data': options.method == 'GET'
                ? {
                    ...(feeOverviewJson(productLine: target.productLine)
                      ..remove('symbolId')),
                    'underlyingType': entry.value
                  }
                : {
                    ...Map<String, dynamic>.from(options.data as Map),
                    'productLine': target.productLine,
                    'version': '10',
                    'status': 'ACCEPTED'
                  },
          }));
        }));
      addTearDown(dio.close);
      final request = MSXRequest.forTesting(dio, host: 'example.invalid');
      final repository = MSXFeeDeductionRepository(request: request);
      final overview = await repository.overview(target);
      final result = await repository.save(
          target,
          {
            'productLine': overview.productLine,
            // PUT 偏好接口仍不发送 symbolId，即使调用方带入也要过滤。
            'symbolId': target.symbolId,
            'enabled': true,
            'expectedVersion': overview.version,
          },
          'operation-uuid');
      await repository.overview(target);
      // 直接断言网关契约路径，避免复用被测 prefix 后漏检错误的 base 路径。
      const expectedBases = {
        'CRYPTO_SPOT': '/ex/spot/account/fee-deduction',
        'RWA_SPOT': '/ex/spot/account/fee-deduction',
        'CRYPTO_FUTURES': '/ex/future-u/user/fee-deduction',
        'RWA_FUTURES': '/ex/future-u/user/fee-deduction',
      };
      final expectedBase = expectedBases[parts[0]]!;
      // 合约以 symbolId 定位产品线，现货仍传 productLine；长币对 ID 保持字符串精度。
      final expectedQuery = {
        if (parts[0].endsWith('SPOT')) 'productLine': parts[0],
        'symbolId': '9223372036854775807',
      };
      for (final index in [0, 2]) {
        expect(requests[index].uri.path, '$expectedBase/overview');
        expect(requests[index].method, 'GET');
        expect(requests[index].queryParameters, expectedQuery);
        expect(requests[index].uri.queryParameters, expectedQuery);
        expect(requests[index].data, isNull);
      }
      expect(requests[1].uri.path, '$expectedBase/preference');
      expect(requests[1].method, 'PUT');
      expect(requests[1].headers['Idempotency-Key'], 'operation-uuid');
      expect(requests[1].data, {
        'productLine': parts[0],
        'enabled': true,
        'expectedVersion': '0',
      });
      expect(requests[2].headers.containsKey('Idempotency-Key'), false);
      expect(request.headers.containsKey('Idempotency-Key'), false);
      expect(result.version, '10');
    });
  }

  // 资产和余额错误交给接口通用处理，避免额外本地文案；冲突仍由业务层刷新。
  for (final product in [
    'CRYPTO_SPOT',
    'RWA_SPOT',
    'CRYPTO_FUTURES',
    'RWA_FUTURES'
  ]) {
    test('$product delegates MSX validation API errors to common feedback',
        () async {
      final target = MSXFeeDeductionTarget(
          productLine: product,
          symbolId: '640',
          symbol: 'sol_usdt',
          scope: product);
      for (final reason in [
        'FEE_DEDUCTION_MSX_INSUFFICIENT',
        'fee_deduction_msx_insufficient',
        'fee_deduction_not_fee_only',
        'FEE_DEDUCTION_NOT_FEE_ONLY',
        'fee_deduction_balance_unavailable',
        'fee_deduction_version_conflict'
      ]) {
        final error = MSXJCBizError.jc3(
            requestOptions: RequestOptions(path: '/preference'),
            code: '500',
            ma: [],
            reason: reason);
        final request = _FailingPreferenceRequest(error);
        final repository = MSXFeeDeductionRepository(request: request);
        await expectLater(
            repository.save(
                target,
                {
                  'productLine': product,
                  'enabled': true,
                  'expectedVersion': '0'
                },
                'test-key'),
            throwsA(same(error)));
        expect(request.errorHandler, isNotNull);
        expect(request.errorHandler!(error),
            reason == 'fee_deduction_version_conflict');
      }
    });
  }

  test('legacy useMsxFee remains in ordinary, coin and RWA order payloads', () {
    for (final market in [
      MSXKlineMarketType.uType,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.rwaFutures
    ]) {
      for (final enabled in [true, false]) {
        final params = buildFuturesOrderCreateParams(
            type: market,
            symbol: 'sol_usdt',
            orderSide: 'BUY',
            orderType: 'LIMIT',
            origQty: '1',
            positionSide: 'LONG',
            timeInForce: 'GTC',
            useMsxFee: enabled);
        expect(params['useMsxFee'], enabled);
      }
    }
  });

  test('HTTP 200 business errors retain the spot and futures error codes', () {
    for (final isFutures in [false, true]) {
      final response = Response(
          requestOptions: RequestOptions(path: '/preference'),
          statusCode: 200,
          data: {
            'code': 500,
            'biz': isFutures ? 'future' : 'spot',
            'msg': isFutures ? 'failure' : 'FEE_DEDUCTION_VERSION_CONFLICT',
            'msgInfo': isFutures
                ? {
                    'code': 'fee_deduction_version_conflict',
                    'msg': 'conflict',
                    'args': null
                  }
                : ['3'],
          });
      expect(
          () => MSXDioWrapper.responseWrapper(response),
          throwsA(isA<MSXJCBizError>().having(
              (error) => error.mc,
              'business code',
              isFutures
                  ? 'fee_deduction_version_conflict'
                  : 'FEE_DEDUCTION_VERSION_CONFLICT')));
    }
  });
}
