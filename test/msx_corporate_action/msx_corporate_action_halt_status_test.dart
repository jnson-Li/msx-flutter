import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';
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

Map<String, dynamic> _halted() => {
      'halted': true,
      'haltReason': 'CORPORATE_ACTION',
      'haltStartAt': 1763600000000,
      'haltEndAt': null,
      'actionType': 'SPLIT',
      'ratioText': '1:4',
      'next': {
        'id': 2001,
        'type': 'SPLIT',
        'ratioText': '1:4',
        'exDate': '2026-11-20',
        'statusUser': 'HALTING',
      },
    };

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

  group('C-4 请求参数', () {
    test('请求公开接口，只带一个查询参数 symbol，值是小写的单个交易对名', () async {
      adapter.data = {};
      await repository.getHaltStatus(' AAPL_USDT ');

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path,
          '/ex/spot/market/public/rwa/corporate-actions/status');
      // 后端只接受一个参数、一个交易对：不拼接多个，也没有其他查询参数
      expect(request.queryParameters, {'symbol': 'aapl_usdt'});
      expect(request.queryParameters.length, 1);
    });

    test('交易对为空或只有空白时不发请求，直接返回空', () async {
      expect(await repository.getHaltStatus(''), isEmpty);
      expect(await repository.getHaltStatus('  '), isEmpty);
      expect(adapter.requests, isEmpty);
    });
  });

  group('C-4 响应解析', () {
    test('停牌：halted 为 true，同时解析 next 的类型、比例和除权日', () async {
      adapter.data = {'aapl_usdt': _halted()};
      final result = await repository.getHaltStatus('aapl_usdt');

      final status = result['aapl_usdt']!;
      expect(status.halted, isTrue);
      expect(status.next?.type, 'SPLIT');
      expect(status.next?.ratioText, '1:4');
      expect(status.next?.exDate, '2026-11-20');
    });

    test('没有公司行动：halted 为 false、next 为 null', () async {
      adapter.data = {
        'aapl_usdt': {'halted': false, 'haltReason': null, 'next': null},
      };
      final status =
          (await repository.getHaltStatus('aapl_usdt'))['aapl_usdt']!;
      expect(status.halted, isFalse);
      expect(status.next, isNull);
    });

    test('未停牌但有 next：解析出合股事项，类型统一为大写', () {
      final status = MSXCorporateActionHaltStatus.fromJson({
        'halted': false,
        'next': {
          'type': 'reverse_split',
          'ratioText': '10:1',
          'exDate': ' 2026-11-20 '
        },
      });
      expect(status.halted, isFalse);
      expect(status.next?.type, 'REVERSE_SPLIT');
      expect(status.next?.ratioText, '10:1');
      expect(status.next?.exDate, '2026-11-20');
    });

    test('派息：解析 next 的 dividendPerShare，字符串原样保留', () {
      final status = MSXCorporateActionHaltStatus.fromJson({
        'halted': false,
        'next': {
          'type': 'DIVIDEND',
          'exDate': '2026-11-20',
          'dividendPerShare': '0.175',
        },
      });
      expect(status.next?.type, 'DIVIDEND');
      expect(status.next?.dividendPerShare, '0.175');
      expect(status.next?.ratioText, isEmpty);
    });

    test('next 缺少比例或日期时对应字段为空串，不抛异常', () {
      final status = MSXCorporateActionHaltStatus.fromJson({
        'halted': false,
        'next': {'type': 'SPLIT'},
      });
      expect(status.next?.ratioText, isEmpty);
      expect(status.next?.exDate, isEmpty);
    });

    test('next 不是对象（字符串、数字）时按没有事项处理', () {
      for (final value in ['oops', 1, <dynamic>[]]) {
        expect(
            MSXCorporateActionHaltStatus.fromJson(
                {'halted': false, 'next': value}).next,
            isNull,
            reason: '$value');
      }
    });

    test('标的查不到：halted 为 false 且带 CA_003，按未停牌处理', () async {
      adapter.data = {
        'xxx_usdt': {'halted': false, 'error': 'CA_003'},
      };
      final status = (await repository.getHaltStatus('xxx_usdt'))['xxx_usdt']!;
      expect(status.halted, isFalse);
      expect(status.error, 'CA_003');
      expect(status.next, isNull);
    });

    test('只有明确的 true 才算停牌，字符串和数字不当作停牌', () {
      for (final value in ['true', 'TRUE', 1, 'yes', null]) {
        expect(MSXCorporateActionHaltStatus.fromJson({'halted': value}).halted,
            isFalse,
            reason: '$value');
      }
    });

    test('标的结构异常（字符串、null）时按未停牌处理，不误禁用交易', () async {
      adapter.data = {'bad_usdt': 'oops', 'null_usdt': null};
      final bad = await repository.getHaltStatus('bad_usdt');
      expect(bad['bad_usdt']!.halted, isFalse);
      final empty = await repository.getHaltStatus('null_usdt');
      expect(empty['null_usdt']!.halted, isFalse);
    });

    test('响应体缺失或不是对象时返回空 map，不误禁用交易', () async {
      for (final data in [null, 'oops', 123, <dynamic>[]]) {
        adapter.data = data;
        expect(await repository.getHaltStatus('aapl_usdt'), isEmpty,
            reason: '$data');
      }
    });

    test('数组响应：只取第一条公司行动，后面的条目不影响横幅和停牌', () async {
      adapter.data = {
        'aapl_usdt': [
          {
            'halted': false,
            'next': {
              'type': 'DIVIDEND',
              'exDate': '2026-11-06',
              'dividendPerShare': '0.175',
            },
          },
          _halted(),
        ],
      };
      final status = (await repository.getHaltStatus('aapl_usdt'))['aapl_usdt']!;
      expect(status.halted, isFalse);
      expect(status.next?.type, 'DIVIDEND');
      expect(status.next?.dividendPerShare, '0.175');
    });

    test('数组响应：第一条停牌时按停牌处理', () async {
      adapter.data = {
        'aapl_usdt': [_halted()],
      };
      final status = (await repository.getHaltStatus('aapl_usdt'))['aapl_usdt']!;
      expect(status.halted, isTrue);
      expect(status.next?.type, 'SPLIT');
    });

    test('数组响应：空数组或首个元素异常时按没有公司行动处理', () async {
      adapter.data = {
        'a_usdt': <dynamic>[],
        'b_usdt': ['oops'],
      };
      final result = await repository.getHaltStatus('a_usdt');
      expect(result['a_usdt']!.halted, isFalse);
      expect(result['a_usdt']!.next, isNull);
      expect(result['b_usdt']!.halted, isFalse);
      expect(result['b_usdt']!.next, isNull);
    });

    test('返回的 key 统一小写，大小写不同的交易对也能匹配', () async {
      adapter.data = {'AAPL_USDT': _halted()};
      final result = await repository.getHaltStatus('aapl_usdt');
      expect(result['aapl_usdt']!.halted, isTrue);
    });
  });

  test('接口失败时抛出异常，由调用方决定处理方式，不被仓库吞掉', () async {
    final dio = Dio()..httpClientAdapter = _FailingAdapter();
    addTearDown(() => dio.close());
    final failing = MSXCorporateActionRepository(
      request: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
    );
    expect(failing.getHaltStatus('aapl_usdt'), throwsA(anything));
  });
}

class _FailingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      throw DioException(
          requestOptions: options, type: DioExceptionType.connectionError);

  @override
  void close({bool force = false}) {}
}
