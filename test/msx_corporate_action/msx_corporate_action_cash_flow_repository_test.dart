import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_cash_flow.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_record.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';

/// 内存 HTTP 适配器：记录请求并返回预置响应体，不访问网络。
class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? data;
  bool failWithBizError = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = failWithBizError
        ? {'code': 400, 'msg': 'CA_002', 'data': null}
        : {'code': 200, 'msg': 'SUCCESS', 'data': data};
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _flow({
  Object? id = 11,
  String type = 'DIVIDEND',
  String symbol = 'aapl_usdt',
  String symbolCode = 'AAPL.M',
  Object? amount = '175',
  Object? occurredAt = 1763600200000,
}) =>
    {
      'id': id,
      'recordId': 2002,
      'symbol': symbol,
      'symbolCode': symbolCode,
      'type': type,
      'displayType': '$symbolCode-现金派息',
      'amountUsdt': amount,
      'occurredAt': occurredAt,
      'fundBizId': 'ca.2002.42.CASH',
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

  group('C-5 请求参数', () {
    test('默认请求全部类型第 1 页，不传 user/account 和时间参数', () async {
      adapter.data = {'total': 0, 'page': 1, 'size': 20, 'list': []};
      await repository.getCashFlows();

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(
          request.uri.path, '/ex/spot/order/rwa/corporate-actions/cash-flows');
      expect(request.queryParameters, {'type': 'ALL', 'page': 1, 'size': 20});
    });

    test('类型、分页和毫秒时间范围原样传给接口', () async {
      adapter.data = {'total': 0, 'list': []};
      await repository.getCashFlows(
        type: MSXCorporateActionCashFlowType.cashInLieu,
        startTime: 1763000000000,
        endTime: 1764000000000,
        page: 3,
      );
      expect(adapter.requests.single.queryParameters, {
        'type': 'CASH_IN_LIEU',
        'page': 3,
        'size': 20,
        'startTime': 1763000000000,
        'endTime': 1764000000000,
      });
      // 时间是纯数字毫秒，不是日期字符串
      expect(adapter.requests.single.uri.query,
          contains('startTime=1763000000000'));
    });

    test('size 超过接口上限 50 时夹紧', () async {
      adapter.data = {'total': 0, 'list': []};
      await repository.getCashFlows(size: 200);
      expect(adapter.requests.single.queryParameters['size'], 50);
    });

    test('三种类型对应接口枚举', () {
      expect({
        for (final t in MSXCorporateActionCashFlowType.values) t: t.value
      }, {
        MSXCorporateActionCashFlowType.all: 'ALL',
        MSXCorporateActionCashFlowType.dividend: 'DIVIDEND',
        MSXCorporateActionCashFlowType.cashInLieu: 'CASH_IN_LIEU',
      });
    });
  });

  group('C-5 响应解析', () {
    test('现金派息：转为已完成的资金记录，金额保留原始字符串，币种 USDT', () async {
      adapter.data = {
        'total': 1,
        'page': 1,
        'size': 20,
        'list': [_flow(amount: '0.02400000')],
      };
      final page = await repository.getCashFlows();

      final record = page!.items.single;
      expect(record.id, '11');
      expect(record.symbol, 'AAPL');
      expect(record.kind, MSXCorporateActionRecordKind.cashDividend);
      expect(record.amount, '0.02400000');
      expect(record.currency, 'USDT');
      expect(record.timestamp, 1763600200000);
      expect(record.status, MSXCorporateActionRecordStatus.completed);
    });

    test('碎股补偿类型转为 fractionalCompensation', () {
      final record = MSXCorporateActionCashFlowPage.parseRecord(
          _flow(type: 'CASH_IN_LIEU', amount: '10.5'))!;
      expect(record.kind, MSXCorporateActionRecordKind.fractionalCompensation);
      expect(record.amount, '10.5');
    });

    test('展示码缺失时由交易对名推导，.M 后缀不进入代码', () {
      final byName = MSXCorporateActionCashFlowPage.parseRecord(
          _flow(symbol: 'tsla_usdt', symbolCode: ''))!;
      expect(byName.symbol, 'TSLA');
      final withSuffix = MSXCorporateActionCashFlowPage.parseRecord(
          _flow(symbolCode: 'msft.m'))!;
      expect(withSuffix.symbol, 'MSFT');
    });

    test('id、时间戳是字符串形式的数字时同样可解析', () {
      final record = MSXCorporateActionCashFlowPage.parseRecord(
          _flow(id: '99', occurredAt: '1763600200000'))!;
      expect(record.id, '99');
      expect(record.timestamp, 1763600200000);
    });

    test('缺 id、未知类型、金额缺失或无时间的记录被丢弃，不影响其他记录', () async {
      adapter.data = {
        'total': 5,
        'page': 1,
        'size': 20,
        'list': [
          _flow(id: null),
          _flow(id: 2, type: 'MERGER'),
          _flow(id: 3, amount: null),
          _flow(id: 4, amount: '  '),
          _flow(id: 5, occurredAt: null),
          _flow(id: 6),
          'not-a-map',
        ],
      };
      final page = await repository.getCashFlows();
      expect(page!.items.map((e) => e.id), ['6']);
      // total 仍保留服务端值，不因丢弃记录改变分页判断
      expect(page.total, 5);
    });

    test('空列表 total=0 不是错误，也没有下一页', () async {
      adapter.data = {'total': 0, 'page': 1, 'size': 20, 'list': []};
      final page = await repository.getCashFlows();
      expect(page!.items, isEmpty);
      expect(page.hasNext, isFalse);
    });

    test('响应体缺失返回 null，由调用方按失败处理，而不是当作空列表', () async {
      adapter.data = null;
      expect(await repository.getCashFlows(), isNull);
    });

    test('业务失败（如 CA_002）抛出异常，不被吞掉', () async {
      adapter.failWithBizError = true;
      expect(repository.getCashFlows(), throwsA(anything));
    });
  });

  group('C-5 分页判断', () {
    MSXCorporateActionCashFlowPage? parse(
      Map<String, dynamic> data, {
      int page = 1,
    }) =>
        MSXCorporateActionCashFlowPage.tryParse(data, page: page, pageSize: 20);

    test('按服务端 total 判断是否还有下一页', () {
      expect(parse({'total': 45, 'list': []}, page: 1)!.hasNext, isTrue);
      expect(parse({'total': 45, 'list': []}, page: 2)!.hasNext, isTrue);
      expect(parse({'total': 45, 'list': []}, page: 3)!.hasNext, isFalse);
      // 刚好整页：第 2 页的 40 条正好等于 total
      expect(parse({'total': 40, 'list': []}, page: 2)!.hasNext, isFalse);
    });

    test('total 缺失时按本页是否满页判断，被丢弃的记录也计入', () {
      final full = [for (var i = 0; i < 20; i++) _flow(id: i + 1)];
      expect(parse({'list': full})!.hasNext, isTrue);
      expect(parse({'list': full.take(19).toList()})!.hasNext, isFalse);
      // 满页里有 1 条被丢弃，仍应继续翻页，避免漏掉后面的记录
      final withBad = [...full.take(19), _flow(id: null)];
      expect(parse({'list': withBad})!.hasNext, isTrue);
    });

    test('total 缺失时，满页里夹着非对象条目（null、字符串）也按原始条数判断继续翻页', () {
      // 服务端偶发返回脏数据：满页 20 条里有 2 条不是对象。
      // 按过滤后的数量算只有 18 条，会误判成最后一页，少翻后面的记录。
      final full = [for (var i = 0; i < 18; i++) _flow(id: i + 1)];
      final dirty = <Object?>[...full, null, 'oops'];
      final page = parse({'list': dirty})!;

      expect(dirty.length, 20);
      expect(page.items, hasLength(18), reason: '非对象条目不应生成记录');
      expect(page.hasNext, isTrue, reason: '原始条数满页，应继续翻页');
    });

    test('total 缺失时，短页里有非对象条目仍判断为最后一页', () {
      final dirty = <Object?>[
        for (var i = 0; i < 10; i++) _flow(id: i + 1),
        null,
      ];
      expect(parse({'list': dirty})!.hasNext, isFalse);
    });
  });
}
