import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_summary.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';

/// 内存 HTTP 适配器：记录请求并返回预置响应体，不访问网络。
class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? data;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'code': 200, 'msg': 'SUCCESS', 'data': data}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FailingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(requestOptions: options, message: '模拟网络失败');
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter adapter;
  late MSXCorporateActionRepository repository;

  setUp(() {
    adapter = _Adapter();
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    repository = MSXCorporateActionRepository(
      request: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
      companyNameResolver: (_) => '',
    );
  });

  group('C-3 请求', () {
    test('GET 摘要接口，不带任何查询参数（用户由网关注入）', () async {
      adapter.data = {'ongoingCount': 0, 'hasOngoing': false};
      await repository.getSummary();

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/ex/spot/order/rwa/corporate-actions/summary');
      expect(request.queryParameters, isEmpty);
    });

    test('接口失败时抛出异常，由调用方决定处理，不被仓库吞掉', () async {
      final dio = Dio()..httpClientAdapter = _FailingAdapter();
      addTearDown(() => dio.close());
      final failing = MSXCorporateActionRepository(
        request: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
      );
      expect(failing.getSummary(), throwsA(anything));
    });
  });

  group('C-3 响应解析', () {
    test('hasOngoing 为 true：展示角标，并保留进行中条数', () async {
      adapter.data = {'ongoingCount': 2, 'hasOngoing': true};
      final summary = await repository.getSummary();
      expect(summary.hasOngoing, isTrue);
      expect(summary.ongoingCount, 2);
    });

    test('hasOngoing 为 false：不展示角标', () async {
      adapter.data = {'ongoingCount': 0, 'hasOngoing': false};
      final summary = await repository.getSummary();
      expect(summary.hasOngoing, isFalse);
      expect(summary.ongoingCount, 0);
    });

    test('只有明确的布尔 true 才算有进行中，字符串、数字和缺失都不展示角标', () {
      for (final value in ['true', 'TRUE', 1, 'yes', null]) {
        expect(
          MSXCorporateActionSummary.fromJson({'hasOngoing': value}).hasOngoing,
          isFalse,
          reason: '$value',
        );
      }
      expect(MSXCorporateActionSummary.fromJson({}).hasOngoing, isFalse);
    });

    test('响应体缺失或不是对象时按没有进行中处理，不误展示角标', () async {
      for (final data in [null, 'oops', 123, <dynamic>[]]) {
        adapter.data = data;
        final summary = await repository.getSummary();
        expect(summary.hasOngoing, isFalse, reason: '$data');
        expect(summary.ongoingCount, 0, reason: '$data');
      }
    });

    test('条数缺失、非法或为负数时按 0 处理，不影响 hasOngoing', () {
      expect(
          MSXCorporateActionSummary.fromJson({'hasOngoing': true}).ongoingCount,
          0);
      expect(
          MSXCorporateActionSummary.fromJson(
              {'hasOngoing': true, 'ongoingCount': 'abc'}).ongoingCount,
          0);
      expect(
          MSXCorporateActionSummary.fromJson(
              {'hasOngoing': true, 'ongoingCount': -3}).ongoingCount,
          0);
      // 字符串形式的数字也能解析
      expect(
          MSXCorporateActionSummary.fromJson(
              {'hasOngoing': true, 'ongoingCount': '5'}).ongoingCount,
          5);
    });
  });
}
