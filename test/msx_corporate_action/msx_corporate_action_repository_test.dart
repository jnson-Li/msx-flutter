import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_api_record.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_filter_sheet.dart';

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

Map<String, dynamic> _json({
  String id = '2001',
  String symbol = 'aapl_usdt',
  String symbolCode = 'AAPL.M',
  String type = 'SPLIT',
  String statusUser = 'HALTING',
  Map<String, dynamic> extra = const {},
}) =>
    {
      'id': id,
      'symbol': symbol,
      'symbolCode': symbolCode,
      'type': type,
      'statusUser': statusUser,
      ...extra,
    };

MSXCorporateActionItem _item(Map<String, dynamic> json) =>
    MSXCorporateActionApiRecord.tryParse(json)!.toItem()!;

void main() {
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

  group('C-1 请求参数', () {
    test('默认请求进行中 Tab，带分页，不传 user/account/symbol', () async {
      adapter.data = {'total': 0, 'page': 1, 'size': 20, 'list': []};
      await repository.getRecords(tab: MSXCorporateActionTab.ongoing);

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/ex/spot/order/rwa/corporate-actions/records');
      expect(request.queryParameters,
          {'tab': 'ONGOING', 'type': 'ALL', 'page': 1, 'size': 20});
    });

    test('已结束 Tab、类型与日期范围原样传给接口', () async {
      adapter.data = {'total': 0, 'list': []};
      await repository.getRecords(
        tab: MSXCorporateActionTab.finished,
        type: 'DIVIDEND',
        startDate: '2026-11-01',
        endDate: '2026-11-24',
        page: 2,
      );
      expect(adapter.requests.single.queryParameters, {
        'tab': 'FINISHED',
        'type': 'DIVIDEND',
        'startDate': '2026-11-01',
        'endDate': '2026-11-24',
        'page': 2,
        'size': 20,
      });
    });

    test('size 超过接口上限 50 时夹紧', () async {
      adapter.data = {'total': 0, 'list': []};
      await repository.getRecords(
          tab: MSXCorporateActionTab.ongoing, size: 200);
      expect(adapter.requests.single.queryParameters['size'], 50);
    });

    test('筛选事件类型映射为接口枚举', () {
      expect(
        {
          for (final e in MSXCorporateActionEventFilter.values)
            e: MSXCorporateActionRepository.typeParam(e)
        },
        {
          MSXCorporateActionEventFilter.all: 'ALL',
          MSXCorporateActionEventFilter.split: 'SPLIT',
          MSXCorporateActionEventFilter.reverseSplit: 'REVERSE_SPLIT',
          MSXCorporateActionEventFilter.dividend: 'DIVIDEND',
        },
      );
    });

    test('时间范围按美东自然日换算成 yyyy-MM-dd，近 N 天恰好 N 个自然日，全部不传', () {
      // 2026-11-24 02:30 UTC = 美东（冬令时）11-23 21:30：美东今天是 11-23，不是 11-24
      final now = DateTime.utc(2026, 11, 24, 2, 30);
      final all = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.all,
          now: now);
      expect(all.startDate, isNull);
      expect(all.endDate, isNull);

      final cases = {
        MSXCorporateActionTimeFilter.last7Days: '2026-11-17',
        MSXCorporateActionTimeFilter.last30Days: '2026-10-25',
        MSXCorporateActionTimeFilter.last90Days: '2026-08-26',
      };
      for (final entry in cases.entries) {
        final range =
            MSXCorporateActionRepository.dateRange(entry.key, now: now);
        expect(range.endDate, '2026-11-23', reason: '${entry.key}');
        expect(range.startDate, entry.value, reason: '${entry.key}');
      }
    });

    test('近 7 天含今天正好 7 个自然日：起始是 6 天前，结束是美东今天', () {
      // 美东 2026-11-24 12:00（冬令时 = 17:00 UTC）
      final range = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last7Days,
          now: DateTime.utc(2026, 11, 24, 17));
      expect(range.endDate, '2026-11-24');
      expect(range.startDate, '2026-11-18');
      final days = DateTime.parse(range.endDate!)
          .difference(DateTime.parse(range.startDate!))
          .inDays;
      expect(days + 1, 7);
    });

    test('美东日期与 UTC、北京时间的日期不同时，按美东取：同一时刻不同时区的结果一致', () {
      // 同一个时刻用 UTC 和本地构造，结果必须一样
      final utc = DateTime.utc(2026, 11, 24, 2, 30);
      final local = DateTime.fromMillisecondsSinceEpoch(
          utc.millisecondsSinceEpoch,
          isUtc: false);
      final a = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last7Days,
          now: utc);
      final b = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last7Days,
          now: local);
      expect(a.startDate, b.startDate);
      expect(a.endDate, b.endDate);
    });

    test('夏令时按 UTC-4：美东日期换日点在 UTC 04:00，而不是 05:00', () {
      // 2026-07-01 03:59 UTC = 美东 06-30 23:59；04:00 UTC = 美东 07-01 00:00
      final before = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last7Days,
          now: DateTime.utc(2026, 7, 1, 3, 59));
      final after = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last7Days,
          now: DateTime.utc(2026, 7, 1, 4, 0));
      expect(before.endDate, '2026-06-30');
      expect(after.endDate, '2026-07-01');
    });

    test('跨月、跨年、闰年按日历推算，不会出现非法日期', () {
      final year = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last30Days,
          now: DateTime.utc(2027, 1, 10, 17));
      expect(year.startDate, '2026-12-12');
      expect(year.endDate, '2027-01-10');
      final leap = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last7Days,
          now: DateTime.utc(2028, 3, 2, 17));
      expect(leap.startDate, '2028-02-25');
      expect(leap.endDate, '2028-03-02');
    });

    test('请求带的是 startDate / endDate 字符串，不再带 startTime / endTime', () async {
      adapter.data = {'total': 0, 'list': []};
      final range = MSXCorporateActionRepository.dateRange(
          MSXCorporateActionTimeFilter.last7Days,
          now: DateTime.utc(2026, 11, 24, 17));
      await repository.getRecords(
        tab: MSXCorporateActionTab.ongoing,
        startDate: range.startDate,
        endDate: range.endDate,
      );
      final request = adapter.requests.single;
      expect(request.queryParameters['startDate'], '2026-11-18');
      expect(request.queryParameters['endDate'], '2026-11-24');
      expect(request.queryParameters.containsKey('startTime'), isFalse);
      expect(request.queryParameters.containsKey('endTime'), isFalse);
    });

    test('完整查询串：tab、type、page、size、startDate、endDate', () async {
      adapter.data = {'total': 0, 'list': []};
      await repository.getRecords(
        tab: MSXCorporateActionTab.ongoing,
        startDate: '2026-11-18',
        endDate: '2026-11-24',
      );
      expect(
        adapter.requests.single.uri.query,
        'tab=ONGOING&type=ALL&page=1&size=20&startDate=2026-11-18&endDate=2026-11-24',
      );
    });
  });

  group('C-1 响应解析', () {
    test('拆股执行中：停牌窗口按美东换算，持仓变动取拆前拆后，补公司名', () async {
      // 2026-11-20 04:00 美东（冬令时 UTC-5）= 09:00 UTC；窗口 04:00-09:00
      final start = DateTime.utc(2026, 11, 20, 9).millisecondsSinceEpoch;
      final end = DateTime.utc(2026, 11, 20, 14).millisecondsSinceEpoch;
      adapter.data = {
        'total': 1,
        'page': 1,
        'size': 20,
        'list': [
          _json(extra: {
            'ratioText': '1:4',
            'haltStartAt': start,
            'haltEndAt': end,
            'qtyBefore': '10',
            'qtyAfter': '40',
          })
        ],
      };
      final result =
          await repository.getRecords(tab: MSXCorporateActionTab.ongoing);

      final item = result!.items.single;
      expect(item.id, '2001');
      expect(item.companyName, '苹果');
      expect(item.symbol, 'AAPL');
      expect(item.type, MSXCorporateActionType.split);
      expect(item.status, MSXCorporateActionStatus.executing);
      expect(item.ratio, '1:4');
      expect(item.suspendWindow, '2026-11-20 04:00 - 09:00');
      expect(item.positionBefore, '10');
      expect(item.positionAfter, '40');
      expect(item.noteTone, MSXCorporateActionNoteTone.warning);
    });

    test('夏令时的停牌窗口使用 UTC-4', () {
      // 2026-07-01 04:00 美东（夏令时 UTC-4）= 08:00 UTC
      final start = DateTime.utc(2026, 7, 1, 8).millisecondsSinceEpoch;
      final end = DateTime.utc(2026, 7, 1, 13).millisecondsSinceEpoch;
      final item = _item(_json(extra: {
        'haltStartAt': start,
        'haltEndAt': end,
      }));
      expect(item.suspendWindow, '2026-07-01 04:00 - 09:00');
    });

    test('停牌结束时间缺失时，结束端显示 —', () {
      final start = DateTime.utc(2026, 11, 20, 9).millisecondsSinceEpoch;
      final item = _item(_json(extra: {'haltStartAt': start}));
      expect(item.suspendWindow, '2026-11-20 04:00 - —');
    });

    test('停牌开始时间缺失时，开始端显示 —，结束端带日期', () {
      final end = DateTime.utc(2026, 11, 20, 14).millisecondsSinceEpoch;
      final item = _item(_json(extra: {'haltEndAt': end}));
      expect(item.suspendWindow, '— - 2026-11-20 09:00');
    });

    test('停牌开始、结束时间都缺失时两端都显示 —，而不是不展示', () {
      final item = _item(_json());
      expect(item.suspendWindow, '— - —');
    });

    test('后端实际返回：只有 haltStartAt、haltEndAt 为 null，显示「开始 - —」', () {
      // dev 环境实际数据：2026-11-24 15:23:10 UTC = 美东 10:23
      final item = _item(_json(extra: {
        'haltStartAt': 1795533790076,
        'haltEndAt': null,
      }));
      expect(item.suspendWindow, '2026-11-24 10:23 - —');
    });

    test('停牌跨美东自然日：结束端也带日期，不省略', () {
      // 2026-11-20 20:00 美东 = 2026-11-21 01:00 UTC
      final start = DateTime.utc(2026, 11, 21, 1).millisecondsSinceEpoch;
      // 2026-11-21 04:00 美东 = 09:00 UTC
      final end = DateTime.utc(2026, 11, 21, 9).millisecondsSinceEpoch;
      final item =
          _item(_json(extra: {'haltStartAt': start, 'haltEndAt': end}));
      expect(item.suspendWindow, '2026-11-20 20:00 - 2026-11-21 04:00');
    });

    test('日期按美东自然日比较而不是 UTC：UTC 跨天但美东同一天仍只写一次日期', () {
      // 2026-11-20 19:00 美东 = 2026-11-21 00:00 UTC（UTC 已是 21 日）
      final start = DateTime.utc(2026, 11, 21, 0).millisecondsSinceEpoch;
      // 2026-11-20 23:30 美东 = 2026-11-21 04:30 UTC
      final end = DateTime.utc(2026, 11, 21, 4, 30).millisecondsSinceEpoch;
      final item =
          _item(_json(extra: {'haltStartAt': start, 'haltEndAt': end}));
      expect(item.suspendWindow, '2026-11-20 19:00 - 23:30');
    });

    test('已结束记录不展示停牌窗口', () {
      final start = DateTime.utc(2026, 11, 20, 9).millisecondsSinceEpoch;
      final item =
          _item(_json(statusUser: 'COMPLETED', extra: {'haltStartAt': start}));
      expect(item.suspendWindow, isNull);
    });

    test('现金派息没有停牌窗口：即使接口带了停牌时间，也不展示这一行', () {
      final start = DateTime.utc(2026, 11, 20, 9).millisecondsSinceEpoch;
      final end = DateTime.utc(2026, 11, 20, 14).millisecondsSinceEpoch;
      for (final status in ['HALTING', 'PENDING_PAYOUT', 'PAYOUT_DELAYED']) {
        final item = _item(_json(
          type: 'DIVIDEND',
          statusUser: status,
          extra: {'haltStartAt': start, 'haltEndAt': end},
        ));
        expect(item.suspendWindow, isNull, reason: status);
      }
      // 没有停牌时间的派息同样不展示，而不是显示占位 -
      final plain = _item(_json(type: 'DIVIDEND', statusUser: 'HALTING'));
      expect(plain.suspendWindow, isNull);
    });

    test('合股执行中与拆股一样展示停牌窗口', () {
      final start = DateTime.utc(2026, 11, 20, 9).millisecondsSinceEpoch;
      final end = DateTime.utc(2026, 11, 20, 14).millisecondsSinceEpoch;
      final item = _item(_json(
        type: 'REVERSE_SPLIT',
        extra: {'haltStartAt': start, 'haltEndAt': end},
      ));
      expect(item.suspendWindow, '2026-11-20 04:00 - 09:00');
    });

    test('待派息：预计实发取 netAmountUsdt 原始字符串，到账日取 payDate 的 MM-dd', () {
      final item = _item(_json(
        id: '2002',
        type: 'DIVIDEND',
        statusUser: 'PENDING_PAYOUT',
        extra: {
          'snapshotQty': '1000',
          'dividendPerShare': '0.175',
          'netAmountUsdt': '175.00',
          'payDate': '2026-10-15',
        },
      ));
      expect(item.status, MSXCorporateActionStatus.pendingDividend);
      expect(item.snapshotShares, '1000');
      expect(item.dividendPerShare, '0.175');
      expect(item.expectedPayout, '175.00');
      expect(item.expectedPayoutCurrency, 'USDT');
      expect(item.expectedArrivalDate, '10-15');
    });

    test('待派息缺少 netAmountUsdt 或 payDate 时对应字段为空，由卡片显示 -', () {
      final noAmount = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'PENDING_PAYOUT',
        extra: {'payDate': '2026-10-15'},
      ));
      expect(noAmount.expectedPayout, isNull);
      expect(noAmount.expectedArrivalDate, '10-15');

      final noDate = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'PENDING_PAYOUT',
        extra: {'netAmountUsdt': '175'},
      ));
      expect(noDate.expectedPayout, '175');
      expect(noDate.expectedArrivalDate, isNull);

      // payDate 格式不是 yyyy-MM-dd 时不截取，避免显示错位的日期
      final badDate = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'PENDING_PAYOUT',
        extra: {'payDate': '10/15'},
      ));
      expect(badDate.expectedArrivalDate, isNull);
    });

    test('非待派息状态不带预计实发字段', () {
      for (final status in ['PAYOUT_DELAYED', 'COMPLETED', 'CANCELLED']) {
        final item = _item(_json(
          type: 'DIVIDEND',
          statusUser: status,
          extra: {'netAmountUsdt': '175', 'payDate': '2026-10-15'},
        ));
        expect(item.expectedPayout, isNull, reason: status);
        expect(item.expectedArrivalDate, isNull, reason: status);
      }
    });

    test('派息延迟处理中：展示原定派息日，红色提示', () {
      final item = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'PAYOUT_DELAYED',
        extra: {'payDate': '2026-10-06'},
      ));
      expect(item.status, MSXCorporateActionStatus.processing);
      expect(item.originalPayDate, '2026-10-06');
      expect(item.noteTone, MSXCorporateActionNoteTone.error);
    });

    test('只有已完成的派息带预扣税说明，待派息、已取消和拆股不带', () {
      for (final status in ['PENDING_PAYOUT', 'PAYOUT_DELAYED', 'CANCELLED']) {
        final item = _item(_json(
          type: 'DIVIDEND',
          statusUser: status,
          extra: {'netAmountUsdt': '175'},
        ));
        expect(item.withholdingTaxPercent, isNull, reason: status);
      }
      final split = _item(_json(type: 'SPLIT', statusUser: 'COMPLETED'));
      expect(split.withholdingTaxPercent, isNull);
    });

    test('派息延迟处理中：即使接口带了快照股数和每股派息，也不展示这两行', () {
      final item = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'PAYOUT_DELAYED',
        extra: {
          'snapshotQty': '50',
          'dividendPerShare': '0.04',
          'payDate': '2026-10-06',
        },
      ));
      expect(item.snapshotShares, isNull);
      expect(item.dividendPerShare, isNull);
      expect(item.originalPayDate, '2026-10-06');
    });

    test('已完成现金派息：实发金额与币种，结束日期取更新时间的美东日期', () {
      // 2026-10-16 01:00 UTC = 美东（夏令时）10-15 21:00
      final updated = DateTime.utc(2026, 10, 16, 1).millisecondsSinceEpoch;
      final item = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'COMPLETED',
        extra: {
          'netAmountUsdt': '175',
          'updatedAt': updated,
          'taxRate': '0.3'
        },
      ));
      expect(item.status, MSXCorporateActionStatus.completed);
      expect(item.actualPayout, '175');
      expect(item.actualPayoutCurrency, 'USDT');
      expect(item.endDate, '2026-10-15');
      // 预扣税百分比读取接口 taxRate（0.3 → 30）
      expect(item.withholdingTaxPercent, '30');
      expect(item.expectedPayout, isNull);
      expect(item.snapshotShares, isNull);
    });

    test('已完成现金派息：税率按接口值换算，为空或 0 时不展示预扣税说明', () {
      final rated = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'COMPLETED',
        extra: {'netAmountUsdt': '175', 'taxRate': '0.125'},
      ));
      expect(rated.withholdingTaxPercent, '12.5');
      for (final rate in [null, '', '0', '0.0']) {
        final item = _item(_json(
          type: 'DIVIDEND',
          statusUser: 'COMPLETED',
          extra: {'netAmountUsdt': '175', 'taxRate': rate},
        ));
        expect(item.withholdingTaxPercent, isNull, reason: '$rate');
      }
    });

    test('已完成合股：变动结果与碎股补偿', () {
      final item = _item(_json(
        type: 'REVERSE_SPLIT',
        statusUser: 'COMPLETED',
        extra: {
          'ratioText': '10:1',
          'qtyBefore': '15',
          'qtyAfter': '1',
          'cashInLieuUsdt': '10.00',
        },
      ));
      expect(item.type, MSXCorporateActionType.reverseSplit);
      expect(item.resultSharesBefore, '15');
      expect(item.resultSharesAfter, '1');
      expect(item.fractionalCompensation, '10.00');
      expect(item.fractionalCompensationCurrency, 'USDT');
    });

    test('已取消：展示上游取消说明，不展示金额', () {
      final item = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'CANCELLED',
        extra: {'netAmountUsdt': '175'},
      ));
      expect(item.status, MSXCorporateActionStatus.cancelled);
      expect(
          item.cancelReason, MSXCorporateActionCancelReason.upstreamCancelled);
      expect(item.actualPayout, isNull);
    });

    test('金额不转为 double，保留原始小数位', () {
      final item = _item(_json(
        type: 'DIVIDEND',
        statusUser: 'COMPLETED',
        extra: {'netAmountUsdt': '0.00005000'},
      ));
      expect(item.actualPayout, '0.00005000');
    });

    test('未知类型或状态的记录被丢弃，total 保留服务端值', () async {
      adapter.data = {
        'total': 3,
        'page': 1,
        'size': 20,
        'list': [
          _json(id: '1', type: 'MERGER'),
          _json(id: '2', statusUser: 'UNKNOWN'),
          {'symbol': 'aapl_usdt'},
          _json(id: '4'),
        ],
      };
      final result =
          await repository.getRecords(tab: MSXCorporateActionTab.ongoing);
      expect(result!.items.map((e) => e.id), ['4']);
      expect(result.total, 3);
    });

    test('展示码缺失时由交易对名推导', () {
      final item = _item(_json(symbol: 'tsla_usdt', symbolCode: ''));
      expect(item.symbol, 'TSLA');
    });

    test('公司名查不到时为空，不影响其他字段', () async {
      adapter.data = {
        'total': 1,
        'list': [_json(symbol: 'tsla_usdt', symbolCode: 'TSLA.M')],
      };
      final result =
          await repository.getRecords(tab: MSXCorporateActionTab.ongoing);
      expect(result!.items.single.companyName, '');
      expect(result.items.single.symbol, 'TSLA');
    });

    test('空列表 total=0 不是错误', () async {
      adapter.data = {'total': 0, 'page': 1, 'size': 20, 'list': []};
      final result =
          await repository.getRecords(tab: MSXCorporateActionTab.finished);
      expect(result!.items, isEmpty);
      expect(result.total, 0);
      expect(result.hasMore, isFalse);
    });

    test('响应体缺失返回 null，由调用方按失败处理', () async {
      adapter.data = null;
      expect(await repository.getRecords(tab: MSXCorporateActionTab.ongoing),
          isNull);
    });

    test('是否有下一页按服务端 total 判断', () {
      final page1 = MSXCorporateActionRepository.parseRecords(
        {'total': 45, 'page': 1, 'size': 20, 'list': []},
        page: 1,
        size: 20,
      )!;
      final page3 = MSXCorporateActionRepository.parseRecords(
        {'total': 45, 'page': 3, 'size': 20, 'list': []},
        page: 3,
        size: 20,
      )!;
      expect(page1.hasMore, isTrue);
      expect(page3.hasMore, isFalse);
    });
  });
}
