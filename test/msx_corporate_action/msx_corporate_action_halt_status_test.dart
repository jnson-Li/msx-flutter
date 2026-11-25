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

const _bannerText = '公司行动提醒：AAPL（AAPL.M）将于美东时间 2026-11-20 执行 1:4 拆股。'
    '期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。';

Map<String, dynamic> _halted({Object? text = _bannerText}) => {
      'halted': true,
      'haltReason': 'CORPORATE_ACTION',
      'haltStartAt': 1763600000000,
      'haltEndAt': null,
      'actionType': 'SPLIT',
      'ratioText': '1:4',
      'banner': {
        'text': text,
        'effectiveAt': 1763600000000,
        'dismissible': true,
      },
      'next': {'id': 2001, 'type': 'SPLIT'},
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
    test('请求公开接口，只带一个查询参数 symbols，值是小写的单个交易对名', () async {
      adapter.data = {};
      await repository.getHaltStatus(' AAPL_USDT ');

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path,
          '/ex/spot/market/public/rwa/corporate-actions/status');
      // 后端只接受一个参数、一个交易对：不拼接多个，也没有其他查询参数
      expect(request.queryParameters, {'symbols': 'aapl_usdt'});
      expect(request.queryParameters.length, 1);
    });

    test('交易对为空或只有空白时不发请求，直接返回空', () async {
      expect(await repository.getHaltStatus(''), isEmpty);
      expect(await repository.getHaltStatus('  '), isEmpty);
      expect(adapter.requests, isEmpty);
    });
  });

  group('C-4 响应解析', () {
    test('停牌：halted 为 true 且带 banner.text 时展示横幅', () async {
      adapter.data = {'aapl_usdt': _halted()};
      final result = await repository.getHaltStatus('aapl_usdt');

      final status = result['aapl_usdt']!;
      expect(status.halted, isTrue);
      expect(status.bannerText, _bannerText);
      expect(status.showsBanner, isTrue);
      expect(status.dismissible, isTrue);
    });

    test('没有公司行动：halted 为 false、banner 为 null，不展示横幅', () async {
      adapter.data = {
        'aapl_usdt': {'halted': false, 'haltReason': null, 'banner': null},
      };
      final status =
          (await repository.getHaltStatus('aapl_usdt'))['aapl_usdt']!;
      expect(status.halted, isFalse);
      expect(status.bannerText, isNull);
      expect(status.showsBanner, isFalse);
    });

    test('标的查不到：halted 为 false 且带 CA_003，按未停牌处理', () async {
      adapter.data = {
        'xxx_usdt': {'halted': false, 'error': 'CA_003'},
      };
      final status =
          (await repository.getHaltStatus('xxx_usdt'))['xxx_usdt']!;
      expect(status.halted, isFalse);
      expect(status.error, 'CA_003');
      expect(status.showsBanner, isFalse);
    });

    test('停牌但 banner.text 为空或缺失：仍然停牌，但不展示横幅', () {
      for (final text in [null, '', '   ']) {
        final status =
            MSXCorporateActionHaltStatus.fromJson(_halted(text: text));
        expect(status.halted, isTrue, reason: '$text');
        expect(status.bannerText, isNull, reason: '$text');
        expect(status.showsBanner, isFalse, reason: '$text');
      }
      final noBanner = MSXCorporateActionHaltStatus.fromJson(
          {'halted': true, 'haltReason': 'CORPORATE_ACTION'});
      expect(noBanner.halted, isTrue);
      expect(noBanner.showsBanner, isFalse);
    });

    test('未停牌时即使带了 banner 文案也不展示横幅', () {
      final status = MSXCorporateActionHaltStatus.fromJson({
        'halted': false,
        'banner': {'text': '不应展示'},
      });
      expect(status.showsBanner, isFalse);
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

    test('返回的 key 统一小写，大小写不同的交易对也能匹配', () async {
      adapter.data = {'AAPL_USDT': _halted()};
      final result = await repository.getHaltStatus('aapl_usdt');
      expect(result['aapl_usdt']!.halted, isTrue);
    });

    test('横幅可关闭字段缺失时默认可关闭，显式 false 时不可关闭', () {
      expect(
          MSXCorporateActionHaltStatus.fromJson({
            'halted': true,
            'banner': {'text': 'x'},
          }).dismissible,
          isTrue);
      expect(
          MSXCorporateActionHaltStatus.fromJson({
            'halted': true,
            'banner': {'text': 'x', 'dismissible': false},
          }).dismissible,
          isFalse);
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
