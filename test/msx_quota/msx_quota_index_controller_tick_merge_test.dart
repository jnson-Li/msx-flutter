import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_index_controller.dart';

import 'support/msx_quota_index_controller_support.dart';

/// 已启动并完成首次概览的控制器，附带推送入口和监听通知次数。
class _Started {
  _Started(this.controller, this.socket, this.notes);

  final MSXQuotaIndexController controller;
  final FakeIndexSocket socket;

  /// 每次 notifyListeners 追加一项，用长度断言通知了几次。
  final List<int> notes;
}

/// 启动控制器并等首次概览落地，之后才开始统计通知次数。
Future<_Started> _started({MSXQuotaIndexOverview? overview}) async {
  final socket = FakeIndexSocket();
  final controller = MSXQuotaIndexController(
    source: FakeIndexSource(() async => overview ?? indexOverviewFixture()),
    socket: socket,
  );
  addTearDown(controller.dispose);
  controller.start();
  await settleIndexEvents();
  final notes = <int>[];
  controller.addListener(() => notes.add(notes.length));
  return _Started(controller, socket, notes);
}

void main() {
  group('MSXQuotaIndexController 推送合并与通知', () {
    test('同一时间的相同报价重复推送，不再通知也不改变走势', () async {
      final started = await _started();
      final controller = started.controller;
      final socket = started.socket;
      final notes = started.notes;

      socket.add(indexTickFixture(price: '100', percent: '1', updatedAt: 20));
      await settleIndexEvents();
      // 价格和涨跌幅与快照相同，但走势多了一个点，属于可见变化，先通知一次。
      expect(notes, hasLength(1));
      final first = controller.quotes.first!;
      expect(first.updatedAt, 20);

      socket.add(indexTickFixture(price: '100', percent: '1', updatedAt: 20));
      socket.add(indexTickFixture(price: '100', percent: '1', updatedAt: 20));
      await settleIndexEvents();

      expect(notes, hasLength(1));
      expect(controller.quotes.first?.updatedAt, 20);
      expect(controller.quotes.first?.spark, first.spark);
    });

    test('新时间的同价推送会在走势后追加一个点，并通知一次', () async {
      final started = await _started();
      final controller = started.controller;
      final socket = started.socket;
      final notes = started.notes;
      socket.add(indexTickFixture(price: '100', percent: '1', updatedAt: 20));
      await settleIndexEvents();
      notes.clear();

      // 同一毫秒以外的新时间同价：走势会追加点，所以属于可见变化。
      socket.add(indexTickFixture(price: '100', percent: '1', updatedAt: 30));
      await settleIndexEvents();

      expect(controller.quotes.first?.updatedAt, 30);
      expect(controller.quotes.first?.points, hasLength(3));
      expect(notes, hasLength(1));
    });

    test('只有涨跌幅变化也会通知', () async {
      final started = await _started();
      final controller = started.controller;
      final socket = started.socket;
      final notes = started.notes;

      socket.add(indexTickFixture(price: '100', percent: '1.5', updatedAt: 20));
      await settleIndexEvents();
      notes.clear();
      socket.add(indexTickFixture(price: '100', percent: '2.5', updatedAt: 20));
      await settleIndexEvents();

      expect(controller.quotes.first?.changePercent, Decimal.parse('2.5'));
      expect(notes, hasLength(1));
    });

    test('更旧的推送被忽略，不改变报价也不通知', () async {
      final started = await _started(
        overview: indexOverviewFixture(updatedAt: 50),
      );
      final controller = started.controller;
      final socket = started.socket;
      final notes = started.notes;

      socket.add(indexTickFixture(price: '999', percent: '9', updatedAt: 40));
      await settleIndexEvents();

      expect(controller.quotes.first?.price, Decimal.parse('100'));
      expect(controller.quotes.first?.updatedAt, 50);
      expect(notes, isEmpty);
    });

    test('不属于三大指数的推送被忽略，不创建报价也不通知', () async {
      final started = await _started();
      final controller = started.controller;

      started.socket.add(MSXQuotaIndexTick(
        symbol: 'I:NDX',
        name: '多余',
        price: Decimal.one,
        changeValue: null,
        changePercent: null,
        updatedAt: 99,
      ));
      await settleIndexEvents();

      expect(controller.quotes[1], isNull);
      expect(controller.quotes[2], isNull);
      expect(controller.quotes.first?.price, Decimal.parse('100'));
      expect(started.notes, isEmpty);
    });

    test('推送没有时间戳时更新价格，沿用旧时间且不新增走势点', () async {
      final started = await _started();
      final controller = started.controller;
      final socket = started.socket;
      final notes = started.notes;

      socket.add(indexTickFixture(price: '123', percent: '3'));
      await settleIndexEvents();

      final quote = controller.quotes.first!;
      expect(quote.price, Decimal.parse('123'));
      expect(quote.updatedAt, 10);
      expect(quote.points, hasLength(1));
      expect(notes, hasLength(1));
    });

    test('推送带来价格后，刷新失败不会让卡片变回失败状态', () async {
      final socket = FakeIndexSocket();
      var fail = false;
      final controller = MSXQuotaIndexController(
        source: FakeIndexSource(() async {
          if (fail) {
            throw StateError('network');
          }
          return MSXQuotaIndexOverview.parse({'range': '1d', 'list': []});
        }),
        socket: socket,
      );
      addTearDown(controller.dispose);
      controller.start();
      await settleIndexEvents();
      expect(controller.failed, isFalse);

      socket.add(indexTickFixture(price: '100', updatedAt: 20));
      await settleIndexEvents();
      fail = true;
      await controller.reload();

      expect(controller.quotes.first?.price, Decimal.parse('100'));
      expect(controller.failed, isFalse);
    });
  });
}
