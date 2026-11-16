import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';

/// 可控的行情连接：记录启动、停止次数，并能让启动、停止失败或向控制器推送报价。
class FakeIndexSocket implements MSXQuotaIndexSocket {
  FakeIndexSocket({this.startError, this.stopError});

  final Object? startError;
  final Object? stopError;
  final StreamController<MSXQuotaIndexTick> _ticks =
      StreamController<MSXQuotaIndexTick>.broadcast();
  int starts = 0;
  int stops = 0;

  @override
  Stream<MSXQuotaIndexTick> get ticks => _ticks.stream;

  @override
  Future<void> start() async {
    starts++;
    if (startError != null) {
      throw startError!;
    }
  }

  @override
  Future<void> stop() async {
    stops++;
    if (stopError != null) {
      throw stopError!;
    }
  }

  void add(MSXQuotaIndexTick tick) => _ticks.add(tick);

  void addError(Object error) => _ticks.addError(error);
}

class FakeIndexSource implements MSXQuotaIndexSource {
  FakeIndexSource(this._next);

  final Future<MSXQuotaIndexOverview> Function() _next;
  int calls = 0;

  @override
  Future<MSXQuotaIndexOverview> fetchOverview() {
    calls++;
    return _next();
  }
}

MSXQuotaIndexOverview indexOverviewFixture({
  String name = '道琼斯',
  String price = '100',
  String percent = '1',
  int updatedAt = 10,
}) {
  return MSXQuotaIndexOverview.parse({
    'range': '1d',
    'list': [
      {
        'symbol': 'I:DJI',
        'name': name,
        'price': price,
        'changePercent': percent,
        'updatedAt': updatedAt,
        'trend': [
          {'timestamp': 1, 'value': 5},
        ],
      },
    ],
  });
}

MSXQuotaIndexTick indexTickFixture({
  String price = '200',
  String percent = '2',
  int? updatedAt,
}) {
  return MSXQuotaIndexTick(
    symbol: 'I:DJI',
    name: '',
    price: Decimal.parse(price),
    changeValue: null,
    changePercent: Decimal.parse(percent),
    updatedAt: updatedAt,
  );
}

/// 让真实事件队列跑几轮，等待推送和异步回调落地。
Future<void> settleIndexEvents() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// 启动一直挂起、之后才失败的连接，用来模拟页面销毁之后才返回的启动错误。
class SlowStartIndexSocket implements MSXQuotaIndexSocket {
  SlowStartIndexSocket(this._start);

  final Future<void> _start;

  @override
  Stream<MSXQuotaIndexTick> get ticks =>
      const Stream<MSXQuotaIndexTick>.empty();

  @override
  Future<void> start() => _start;

  @override
  Future<void> stop() async {}
}
