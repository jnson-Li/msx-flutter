import 'dart:async';
import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_index_controller.dart';

void main() {
  test('requests index_overview with range=1d', () async {
    final captured = <String, dynamic>{};
    final repo = MSXQuotaIndexRepository(
      get: ({required String path, Map<String, dynamic>? queryParameters}) {
        captured['path'] = path;
        captured['query'] = queryParameters;
        return Future.value(jsonDecode(_overviewJson));
      },
    );

    final overview = await repo.fetchOverview();
    final slots = msxQuotaIndexPlace(overview);

    expect(captured['path'], msxQuotaIndexOverviewPath);
    expect(captured['query'], {'range': '1d'});
    expect(overview.range, '1d');
    expect(slots.map((quote) => quote?.symbol), ['I:DJI', 'I:COMP', 'I:SPX']);
    expect(slots.map((quote) => quote?.name), ['道琼斯', '纳斯达克', '标普500']);
    expect(slots[0]?.price, Decimal.parse('51966.03'));
    expect(slots[0]?.openPrice, Decimal.zero);
    expect(slots[0]?.changePercent, Decimal.parse('-0.07'));
    expect(slots[0]?.spark, [8, 7]);
    // 走势保持返回顺序，不按 timestamp 从小到大重排。
    expect(slots[2]?.spark, [3, 4]);
    expect(msxQuotaIndexPriceText(slots[0]?.price), '51,966.03');
    expect(msxQuotaCelebrityRateText(slots[0]?.changePercent), '-0.07%');
    expect(msxQuotaCelebrityRateText(slots[1]?.changePercent), '+1.11%');
  });

  test('skips rows without a price and keeps the first duplicate', () {
    final overview = MSXQuotaIndexOverview.parse({
      'range': '5d',
      'list': [
        {'symbol': 'I:DJI', 'name': '第一', 'price': 10, 'trend': []},
        {'symbol': 'I:DJI', 'name': '重复', 'price': 11, 'trend': []},
        {'symbol': 'I:COMP', 'name': '缺价格'},
        {'symbol': 'I:NDX', 'name': '多余', 'price': 9, 'trend': []},
        'not-a-row',
      ],
    });

    final slots = msxQuotaIndexPlace(overview);

    expect(overview.range, '5d');
    expect(slots[0]?.name, '第一');
    expect(slots[1], isNull);
    expect(slots[2], isNull);
    expect(slots, hasLength(3));
  });

  test('rejects a payload that is not an object', () {
    expect(() => MSXQuotaIndexOverview.parse(['nope']), throwsFormatException);
  });

  test('drops an older reload when a newer one finishes first', () async {
    final first = Completer<MSXQuotaIndexOverview>();
    final second = Completer<MSXQuotaIndexOverview>();
    var calls = 0;
    final controller = MSXQuotaIndexController(
      source: _ScriptedIndexSource(() {
        calls++;
        return calls == 1 ? first.future : second.future;
      }),
    );
    addTearDown(controller.dispose);

    final firstLoad = controller.reload();
    final secondLoad = controller.reload();
    second.complete(MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': [
        {'symbol': 'I:DJI', 'name': '新', 'price': 2, 'trend': []},
      ],
    }));
    await secondLoad;
    first.complete(MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': [
        {'symbol': 'I:DJI', 'name': '旧', 'price': 1, 'trend': []},
      ],
    }));
    await firstLoad;

    expect(controller.quotes.first?.name, '新');
    expect(controller.failed, isFalse);
  });

  test(
      'marks failure when the first request throws and ignores it after dispose',
      () async {
    final gate = Completer<MSXQuotaIndexOverview>();
    final errors = <String>[];
    final controller = MSXQuotaIndexController(
      source: _ScriptedIndexSource(() => gate.future),
      onError: (message, _) => errors.add(message),
    );
    var notes = 0;
    controller.addListener(() => notes++);

    final pending = controller.reload();
    controller.dispose();
    final notesAfterDispose = notes;
    gate.completeError(StateError('network'));
    await pending;

    expect(controller.quotes.every((quote) => quote == null), isTrue);
    expect(notes, notesAfterDispose);
    expect(errors, isEmpty);
  });

  test('reports a failed first load without a quote', () async {
    final errors = <String>[];
    final controller = MSXQuotaIndexController(
      source: _ScriptedIndexSource(() => Future.error(StateError('network'))),
      onError: (message, _) => errors.add(message),
    );
    addTearDown(controller.dispose);

    await controller.reload();

    expect(controller.failed, isTrue);
    expect(controller.loading, isFalse);
    expect(controller.quotes.every((quote) => quote == null), isTrue);
    expect(errors.single, '三大指数加载失败 type=StateError');
  });
}

class _ScriptedIndexSource implements MSXQuotaIndexSource {
  _ScriptedIndexSource(this._next);

  final Future<MSXQuotaIndexOverview> Function() _next;

  @override
  Future<MSXQuotaIndexOverview> fetchOverview() => _next();
}

const String _overviewJson = '''
{
  "range": "1d",
  "list": [
    {
      "symbol": "I:SPX",
      "name": "标普500",
      "price": 7690.73,
      "openPrice": 0,
      "changeValue": 31.4,
      "changePercent": 0.41,
      "updatedAt": 100,
      "trend": [
        {"timestamp": 2, "value": 3},
        {"timestamp": 1, "value": 4}
      ]
    },
    {
      "symbol": "I:DJI",
      "name": "道琼斯",
      "price": 51966.03,
      "openPrice": 0,
      "changeValue": -36.4,
      "changePercent": -0.07,
      "updatedAt": 100,
      "trend": [
        {"timestamp": 1, "value": 8},
        {"timestamp": 2, "value": 7}
      ]
    },
    {
      "symbol": "I:DJI",
      "name": "重复",
      "price": 1,
      "openPrice": 0,
      "changeValue": 0,
      "changePercent": 0,
      "updatedAt": 1,
      "trend": []
    },
    {
      "symbol": "I:COMP",
      "name": "纳斯达克",
      "price": "26430.89",
      "openPrice": 0,
      "changeValue": 290.2,
      "changePercent": 1.11,
      "updatedAt": 100,
      "trend": [
        {"timestamp": 1, "value": 2},
        {"value": "bad"},
        {"timestamp": 2, "value": 3}
      ]
    }
  ]
}
''';
