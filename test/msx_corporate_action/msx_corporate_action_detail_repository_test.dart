import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_api_detail.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_api_record.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';

/// 内存 HTTP 适配器：记录请求并返回预置响应体，不访问网络。
class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? data;
  bool bizError = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = bizError
        ? {'code': 400, 'msg': 'CA_001', 'data': null}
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

Map<String, dynamic> _detail({
  String type = 'DIVIDEND',
  String statusUser = 'COMPLETED',
  Map<String, dynamic> extra = const {},
}) =>
    {
      'id': 2002,
      'symbol': 'aapl_usdt',
      'symbolCode': 'AAPL.M',
      'type': type,
      'statusUser': statusUser,
      ...extra,
    };

MSXCorporateActionItem _item(Map<String, dynamic> json,
        {String companyName = ''}) =>
    MSXCorporateActionApiDetail.tryParse(json)!
        .toItem(companyName: companyName)!;

void main() {
  // 业务错误处理会读取 WidgetsBinding；不初始化的话抛出的是 FlutterError 而不是业务异常，
  // 之前宽泛的 throwsA(anything) 正是被这个无关的异常蒙混过关。
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Adapter adapter;
  late MSXCorporateActionRepository repository;

  setUp(() {
    adapter = _Adapter();
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    repository = MSXCorporateActionRepository(
      request: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
      companyNameResolver: (symbol) => symbol == 'aapl_usdt' ? '苹果' : '',
    );
  });

  group('C-2 请求', () {
    test('请求详情路径，记录 id 放在路径里，不传 user/account 参数', () async {
      adapter.data = _detail();
      await repository.getRecordDetail('2002');

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path,
          '/ex/spot/order/rwa/corporate-actions/records/2002');
      expect(request.queryParameters, isEmpty);
    });

    test('id 中的特殊字符会被编码，整个 id 只占一个路径段，不会拼出别的路径或查询串', () async {
      adapter.data = _detail();
      await repository.getRecordDetail('../2002?x=1');
      final uri = adapter.requests.single.uri;
      const prefix = '/ex/spot/order/rwa/corporate-actions/records/';
      // 原始路径（未解码）里 id 的「/」「?」都被编码，整个 id 只占最后一个路径段
      final rawPath = uri.toString().split('?').first;
      final segment =
          rawPath.substring(rawPath.indexOf(prefix) + prefix.length);
      expect(segment, '..%2F2002%3Fx%3D1');
      expect(uri.hasQuery, isFalse);
      // 解码后仍然是同一个 id 作为一个路径段，不会多出一级
      expect(uri.pathSegments.length,
          prefix.split('/').where((e) => e.isNotEmpty).length + 1);
      expect(uri.pathSegments.last, '../2002?x=1');
    });

    test('id 为空时不发请求，返回 null', () async {
      expect(await repository.getRecordDetail(''), isNull);
      expect(await repository.getRecordDetail('   '), isNull);
      expect(adapter.requests, isEmpty);
    });

    test('CA_001 记录不存在时抛出业务异常，不被吞掉也不当作空数据', () async {
      adapter.bizError = true;
      // 必须 await：不等待的话，断言可能在异步异常到达之前就随测试结束而被跳过。
      // 断言具体的业务异常类型和业务码，而不是任意抛出的值——
      // 否则网络层别的故障（超时、解析错误）也会让这条测试通过。
      await expectLater(
        repository.getRecordDetail('2002'),
        throwsA(
          isA<MSXJCBizError>()
              .having((e) => e.message, 'message', 'CA_001')
              .having((e) => e.mc, 'mc', 'CA_001')
              .having(
                (e) => e.requestOptions.uri.path,
                'path',
                '/ex/spot/order/rwa/corporate-actions/records/2002',
              ),
        ),
      );
    });

    test('CA_001 之外的失败不会被当成 CA_001', () async {
      // 响应体正常但不含有效详情：返回 null，而不是抛出业务异常
      adapter.data = {'symbol': 'x'};
      expect(await repository.getRecordDetail('2002'), isNull);
    });

    test('响应体缺失、不是对象或缺关键字段时返回 null，由调用方按失败处理', () async {
      for (final data in [
        null,
        'oops',
        123,
        <dynamic>[],
        {'symbol': 'x'}
      ]) {
        adapter.data = data;
        expect(await repository.getRecordDetail('2002'), isNull,
            reason: '$data');
      }
    });

    test('补公司名：用详情里的交易对名查本地配置', () async {
      adapter.data = _detail();
      final item = await repository.getRecordDetail('2002');
      expect(item!.companyName, '苹果');
      expect(item.symbol, 'AAPL');
    });
  });

  group('现金派息', () {
    test('已完成：展示实际到账金额、预扣税、毛额、到账时间（系统时区，带秒）', () {
      // 2026-10-15 13:05:12 UTC = 美东夏令时 09:05:12
      final payoutAt =
          DateTime.utc(2026, 10, 15, 13, 5, 12).millisecondsSinceEpoch;
      final item = _item(_detail(extra: {
        'exDate': '2026-10-06',
        'payDate': '2026-10-15',
        'snapshotQty': '1000',
        'dividendPerShare': '0.175',
        'grossAmountUsd': '250',
        'taxRate': '0.3',
        'taxAmountUsd': '75',
        'estimatedNetUsdt': '175',
        'actualNetUsdt': '174.5',
        'payoutAt': payoutAt,
      }));

      final d = item.detail!;
      expect(item.type, MSXCorporateActionType.cashDividend);
      expect(item.status, MSXCorporateActionStatus.completed);
      expect(d.snapshotShares, '1000');
      expect(d.dividendPerShare, '0.175');
      expect(d.grossDividend, '250');
      expect(d.withholdingTaxAmount, '75');
      expect(item.withholdingTaxPercent, '30');
      // 已完成取实际到账，而不是预计到账
      expect(d.expectedPayout, '174.5');
      expect(d.expectedPayoutCurrency, 'USDT');
      expect(d.exDate, '2026-10-06');
      expect(d.payDate, '2026-10-15');
      // 到账时间按系统本地时区展示
      final local = DateTime.fromMillisecondsSinceEpoch(payoutAt);
      String two(int v) => v.toString().padLeft(2, '0');
      expect(
          d.arrivedAt,
          '${local.year}-${two(local.month)}-${two(local.day)} '
          '${two(local.hour)}:${two(local.minute)}:${two(local.second)}');
    });

    test('已完成但没有实际到账金额时，退回预计到账金额', () {
      final item = _item(_detail(extra: {'estimatedNetUsdt': '175'}));
      expect(item.detail!.expectedPayout, '175');
    });

    test('待派息：取预计到账金额，不展示到账时间', () {
      final item = _item(_detail(statusUser: 'PENDING_PAYOUT', extra: {
        'estimatedNetUsdt': '175',
        'actualNetUsdt': '999',
        'payoutAt': 1763600200000,
      }));
      expect(item.detail!.expectedPayout, '175');
      expect(item.detail!.arrivedAt, isNull);
    });

    test('金额不转为 double，保留接口原始小数位', () {
      final item = _item(_detail(extra: {
        'dividendPerShare': '0.00005000',
        'grossAmountUsd': '250.10',
        'actualNetUsdt': '175.00',
      }));
      expect(item.detail!.dividendPerShare, '0.00005000');
      expect(item.detail!.grossDividend, '250.10');
      expect(item.detail!.expectedPayout, '175.00');
    });

    test('没有毛额、税额、到账金额时对应字段为空，页面不展示该行', () {
      final item = _item(_detail());
      final d = item.detail!;
      expect(d.grossDividend, isNull);
      expect(d.withholdingTaxAmount, isNull);
      expect(d.expectedPayout, isNull);
      expect(d.expectedPayoutCurrency, isNull);
      expect(item.withholdingTaxPercent, isNull);
      expect(d.arrivedAt, isNull);
    });

    test('已取消的派息：保留取消状态与基础字段', () {
      final item = _item(_detail(statusUser: 'CANCELLED', extra: {
        'snapshotQty': '1000',
        'exDate': '2026-10-06',
        'payDate': '2026-10-15',
      }));
      expect(item.status, MSXCorporateActionStatus.cancelled);
      expect(item.detail!.snapshotShares, '1000');
      expect(item.detail!.arrivedAt, isNull);
    });
  });

  group('预扣税百分比', () {
    test('小数税率精确换算为百分比，不经过浮点', () {
      expect(MSXCorporateActionApiRecord.taxPercentText('0.3'), '30');
      expect(MSXCorporateActionApiRecord.taxPercentText('0.30'), '30');
      expect(MSXCorporateActionApiRecord.taxPercentText('0.58'), '58');
      expect(MSXCorporateActionApiRecord.taxPercentText('0.125'), '12.5');
      expect(MSXCorporateActionApiRecord.taxPercentText('1'), '100');
      expect(MSXCorporateActionApiRecord.taxPercentText('0.0001'), '0.01');
    });

    test('缺失、非法、零和负数不展示扣税行', () {
      for (final value in [null, '', '  ', 'abc', '0', '0.0', '-0.3']) {
        expect(MSXCorporateActionApiRecord.taxPercentText(value), isNull,
            reason: '$value');
      }
    });

    test('只有现金派息带预扣税比例，拆股合股即使接口带了 taxRate 也不展示', () {
      final split = _item(_detail(type: 'SPLIT', extra: {'taxRate': '0.3'}));
      expect(split.withholdingTaxPercent, isNull);
      final dividend = _item(_detail(extra: {'taxRate': '0.3'}));
      expect(dividend.withholdingTaxPercent, '30');
    });
  });

  group('拆股', () {
    test('展示比例、快照时间、变动前后股数、均价、除权日和停牌窗口（美东）', () {
      // 2026-11-20 04:00 美东（冬令时）= 09:00 UTC；窗口 04:00-09:00
      final snapshot = DateTime.utc(2026, 11, 20, 9).millisecondsSinceEpoch;
      final start = DateTime.utc(2026, 11, 20, 9).millisecondsSinceEpoch;
      final end = DateTime.utc(2026, 11, 20, 14).millisecondsSinceEpoch;
      final item = _item(_detail(type: 'SPLIT', extra: {
        'ratioText': '1:10',
        'exDate': '2026-11-20',
        'snapshotAt': snapshot,
        'haltStartAt': start,
        'haltEndAt': end,
        'qtyBefore': '10',
        'qtyAfter': '100',
        'avgPriceBefore': '200.00',
        'avgPriceAfter': '20.00',
      }));

      final d = item.detail!;
      expect(item.ratio, '1:10');
      expect(d.snapshotTime, '2026-11-20 04:00');
      expect(d.sharesBefore, '10');
      expect(d.sharesAfter, '100');
      expect(d.avgCostBefore, '200.00');
      expect(d.avgCostAfter, '20.00');
      expect(d.exDate, '2026-11-20');
      expect(d.suspendWindow, '2026-11-20 04:00 - 09:00');
      // 拆股没有整股、碎股相关字段
      expect(d.wholeSharesAfter, isNull);
    });

    test('后端实际返回：只有停牌开始时间时，详情窗口显示「开始 - —」', () {
      final item = _item(_detail(statusUser: 'HALTING', type: 'SPLIT', extra: {
        'haltStartAt': 1795533790076,
        'haltEndAt': null,
      }));
      // 列表卡片和详情页共用同一份格式，两处一致
      expect(item.detail!.suspendWindow, '2026-11-24 10:23 - —');
      expect(item.suspendWindow, item.detail!.suspendWindow);
    });

    test('停牌开始、结束都缺失时，详情窗口显示「— - —」而不是空', () {
      final item = _item(_detail(statusUser: 'HALTING', type: 'SPLIT'));
      expect(item.detail!.suspendWindow, '— - —');
    });

    test('成本均价接口恒为空时不展示，不显示空白行', () {
      final item = _item(_detail(type: 'SPLIT', extra: {'ratioText': '1:10'}));
      expect(item.detail!.avgCostBefore, isNull);
      expect(item.detail!.avgCostAfter, isNull);
    });

    test('停牌窗口缺的一端用 —，两端都缺失显示「— - —」', () {
      final start = DateTime.utc(2026, 11, 20, 9).millisecondsSinceEpoch;
      final end = DateTime.utc(2026, 11, 20, 14).millisecondsSinceEpoch;
      expect(MSXCorporateActionApiRecord.easternWindow(start, null),
          '2026-11-20 04:00 - —');
      expect(MSXCorporateActionApiRecord.easternWindow(null, end),
          '— - 2026-11-20 09:00');
      expect(MSXCorporateActionApiRecord.easternWindow(null, null), '— - —');
      expect(MSXCorporateActionApiRecord.easternWindow(start, end),
          '2026-11-20 04:00 - 09:00');
    });

    test('夏令时快照时间使用 UTC-4', () {
      // 2026-07-01 04:00 美东（夏令时）= 08:00 UTC
      final snapshot = DateTime.utc(2026, 7, 1, 8).millisecondsSinceEpoch;
      final item =
          _item(_detail(type: 'SPLIT', extra: {'snapshotAt': snapshot}));
      expect(item.detail!.snapshotTime, '2026-07-01 04:00');
    });
  });

  group('合股', () {
    test('整股数取合股后持仓，碎股、参考价、补偿金额取接口字段', () {
      final item = _item(_detail(type: 'REVERSE_SPLIT', extra: {
        'ratioText': '10:1',
        'qtyBefore': '15',
        'qtyAfter': '1',
        'fractionQty': '0.5',
        'refPrice': '20.00',
        'cashInLieuUsdt': '10.00',
        'exDate': '2026-10-05',
      }));

      final d = item.detail!;
      expect(item.type, MSXCorporateActionType.reverseSplit);
      expect(item.ratio, '10:1');
      expect(d.sharesBefore, '15');
      expect(d.wholeSharesAfter, '1');
      expect(d.fractionalShares, '0.5');
      expect(d.fractionalReferencePrice, '20.00');
      expect(d.fractionalCompensation, '10.00');
      expect(d.fractionalCompensationCurrency, 'USDT');
      expect(d.exDate, '2026-10-05');
    });

    test('没有碎股补偿时金额和币种都为空，不展示补偿行', () {
      final item = _item(_detail(type: 'REVERSE_SPLIT', extra: {
        'ratioText': '10:1',
        'qtyBefore': '20',
        'qtyAfter': '2',
      }));
      expect(item.detail!.fractionalCompensation, isNull);
      expect(item.detail!.fractionalCompensationCurrency, isNull);
    });
  });

  test('未知类型或状态的详情返回 null，不显示成别的类型', () {
    expect(
        MSXCorporateActionApiDetail.tryParse(_detail(type: 'MERGER'))!.toItem(),
        isNull);
    expect(
        MSXCorporateActionApiDetail.tryParse(_detail(statusUser: 'UNKNOWN'))!
            .toItem(),
        isNull);
  });

  test('服务端 notice 被解析保留，但详情页暂不展示', () {
    final detail = MSXCorporateActionApiDetail.tryParse(
        _detail(extra: {'notice': '资金已发放'}))!;
    expect(detail.notice, '资金已发放');
  });
}
