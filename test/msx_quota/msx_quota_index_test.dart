import 'dart:async';
import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_index_controller.dart';
import 'package:msx/msx_quota/msx_quota_index_socket.dart';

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

  test('parses the first packet and the live packet, ignores ack and pong', () {
    final first = MSXQuotaIndexTick.tryParseMessage({
      'type': '',
      'message': '',
      'event': 'index_ticker',
      'channel': 'index_ticker',
      'data': {
        'symbol': 'I:DJI',
        'name': '道琼斯',
        'price': 40200.12,
        'changeValue': 200.12,
        'changePercent': 0.5003,
        'updatedAt': 1793367000010,
        'updatedTime': '2026-10-30T13:30:00.01Z',
      },
      'time': 1793367000010,
    });
    final live = MSXQuotaIndexTick.tryParseMessage({
      'event': 'index_ticker',
      'channel': 'index_ticker',
      'symbol': 'I:COMP',
      'data': {
        'symbol': '',
        'name': '纳斯达克',
        'price': 26430.89,
        'changeValue': 10,
        'changePercent': 1.11,
        'updatedAt': 20,
        'updatedTime': '2026-10-30T13:30:00.01Z',
      },
      'time': 20,
    });

    expect(first?.name, '道琼斯');
    expect(first?.symbol, 'I:DJI');
    expect(msxQuotaIndexPriceText(first?.price), '40,200.12');
    expect(msxQuotaCelebrityRateText(first?.changePercent), '+0.50%');
    expect(live?.symbol, 'I:COMP');
    expect(
      MSXQuotaIndexTick.tryParseMessage({
        'type': '',
        'message': '订阅成功: I:DJI@index_ticker',
        'event': 'subscribed',
        'channel': 'index_ticker',
        'time': 1,
      }),
      isNull,
    );
    expect(
      MSXQuotaIndexTick.tryParseMessage({
        'type': 'success',
        'message': 'pong',
      }),
      isNull,
    );
  });

  test('same sample time updates the last point and a later time is appended',
      () {
    final base = [
      const MSXQuotaIndexPoint(timestamp: 100, value: 1),
      const MSXQuotaIndexPoint(timestamp: 400, value: 2),
    ];
    final same = msxQuotaIndexAppendPoint(base, timestamp: 400, value: 2.5);
    final next = msxQuotaIndexAppendPoint(same, timestamp: 700, value: 3);
    final older = msxQuotaIndexAppendPoint(next, timestamp: 100, value: 9);

    expect(same.map((point) => point.value), [1, 2.5]);
    expect(next.map((point) => point.value), [1, 2.5, 3]);
    expect(older.map((point) => point.value), [1, 2.5, 3]);
  });

  test('newer tick keeps its quote and takes the snapshot spark', () async {
    final gate = Completer<MSXQuotaIndexOverview>();
    final socket = _ScriptedSocket();
    final controller = MSXQuotaIndexController(
      source: _ScriptedIndexSource(() => gate.future),
      socket: socket,
    );
    addTearDown(controller.dispose);

    controller.start();
    socket.add(MSXQuotaIndexTick(
      symbol: 'I:DJI',
      name: '道琼斯',
      price: Decimal.parse('40200.12'),
      changeValue: Decimal.parse('200.12'),
      changePercent: Decimal.parse('0.5003'),
      updatedAt: 200,
    ));
    socket.add(MSXQuotaIndexTick(
      symbol: 'I:NDX',
      name: '多余',
      price: Decimal.one,
      changeValue: Decimal.one,
      changePercent: Decimal.one,
      updatedAt: 300,
    ));
    socket.add(MSXQuotaIndexTick(
      symbol: 'I:DJI',
      name: '旧',
      price: Decimal.one,
      changeValue: Decimal.one,
      changePercent: Decimal.one,
      updatedAt: 100,
    ));
    await Future<void>.delayed(Duration.zero);

    expect(controller.quotes[0]?.name, isEmpty);
    expect(controller.quotes[0]?.spark, [40200.12]);
    expect(socket.starts, 1);

    gate.complete(MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': [
        {
          'symbol': 'I:DJI',
          'name': '快照',
          'price': 1,
          'changePercent': 0,
          'updatedAt': 150,
          'trend': [
            {'timestamp': 1, 'value': 5},
            {'timestamp': 2, 'value': 6},
          ],
        },
      ],
    }));
    await Future<void>.delayed(Duration.zero);

    expect(controller.quotes[0]?.name, '快照');
    expect(controller.quotes[0]?.price, Decimal.parse('40200.12'));
    expect(controller.quotes[0]?.spark, [5, 6, 40200.12]);
    expect(controller.quotes[1], isNull);
  });

  test('builds the public kline url from the app host', () {
    expect(
      msxQuotaIndexWsUrlForHost('demo.msxzcun.click'),
      'wss://demo.msxzcun.click/ex/spot/market/public/ws/kline',
    );
    expect(
      msxQuotaIndexWsUrlForHost('wss://demo.msxzcun.click/market'),
      'wss://demo.msxzcun.click/ex/spot/market/public/ws/kline',
    );
    expect(msxQuotaIndexWsUrlForHost(''), '');
  });

  test('subscribes, pings, ignores junk, then unsubscribes', () {
    fakeAsync((async) {
      final transports = <_FakeTransport>[];
      final ticks = <MSXQuotaIndexTick>[];
      final errors = <String>[];
      final session = MSXQuotaIndexWsSession(
        url: () => 'wss://demo.msxzcun.click/ex/spot/market/public/ws/kline',
        connect: (url) async {
          expect(
            url,
            'wss://demo.msxzcun.click/ex/spot/market/public/ws/kline',
          );
          final transport = _FakeTransport();
          transports.add(transport);
          return transport;
        },
        pingEvery: const Duration(seconds: 30),
        reconnectAfter: const Duration(seconds: 2),
        onError: (message, _) => errors.add(message),
      );
      session.ticks.listen(ticks.add);
      session.start();
      async.flushMicrotasks();

      expect(jsonDecode(transports.single.sent.single), {
        'action': 'subscribe',
        'streams': msxQuotaIndexStreams,
      });
      transports.single.add(jsonEncode({
        'type': '',
        'message': '订阅成功: I:DJI@index_ticker',
        'event': 'subscribed',
        'channel': 'index_ticker',
      }));
      transports.single.add('not-json');
      async.flushMicrotasks();
      expect(ticks, isEmpty);
      expect(errors.single, contains('无法解析'));

      transports.single.add(jsonEncode({
        'type': '',
        'message': '',
        'event': 'index_ticker',
        'channel': 'index_ticker',
        'data': {
          'symbol': 'I:DJI',
          'name': '道琼斯',
          'price': 40200.12,
          'changeValue': 200.12,
          'changePercent': 0.5003,
          'updatedAt': 11,
          'updatedTime': '2026-10-30T13:30:00.01Z',
        },
      }));
      async.flushMicrotasks();
      expect(ticks.single.name, '道琼斯');

      async.elapse(const Duration(seconds: 30));
      expect(jsonDecode(transports.single.sent[1]), {'action': 'ping'});

      transports.single.close();
      async.elapse(const Duration(seconds: 2));
      async.flushMicrotasks();
      expect(transports, hasLength(2));
      expect(jsonDecode(transports.last.sent.single)['action'], 'subscribe');

      session.stop();
      async.flushMicrotasks();
      expect(jsonDecode(transports.last.sent.last), {
        'action': 'unsubscribe',
        'streams': msxQuotaIndexStreams,
      });
    });
  });
}

class _ScriptedSocket implements MSXQuotaIndexSocket {
  final StreamController<MSXQuotaIndexTick> _ticks =
      StreamController<MSXQuotaIndexTick>.broadcast();
  int starts = 0;

  @override
  Stream<MSXQuotaIndexTick> get ticks => _ticks.stream;

  @override
  Future<void> start() async {
    starts++;
  }

  @override
  Future<void> stop() async {
    if (!_ticks.isClosed) {
      await _ticks.close();
    }
  }

  void add(MSXQuotaIndexTick tick) {
    if (!_ticks.isClosed) {
      _ticks.add(tick);
    }
  }
}

class _FakeTransport implements MSXQuotaIndexTransport {
  final StreamController<String> _incoming = StreamController<String>();
  final sent = <String>[];

  @override
  Stream<String> get incoming => _incoming.stream;

  @override
  void send(String data) {
    sent.add(data);
  }

  @override
  Future<void> close() async {
    if (!_incoming.isClosed) {
      await _incoming.close();
    }
  }

  void add(String raw) {
    if (!_incoming.isClosed) {
      _incoming.add(raw);
    }
  }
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
