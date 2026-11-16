import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_index_controller.dart';

import 'support/msx_quota_index_controller_support.dart';

void main() {
  group('MSXQuotaIndexController 启动与刷新', () {
    test('重复启动只订阅、连接一次，每次启动都重新拉概览', () async {
      final socket = FakeIndexSocket();
      final source = FakeIndexSource(() async => indexOverviewFixture());
      final controller = MSXQuotaIndexController(
        source: source,
        socket: socket,
      );
      addTearDown(controller.dispose);

      controller.start();
      controller.start();
      await settleIndexEvents();
      socket.add(indexTickFixture(updatedAt: 20));
      await settleIndexEvents();

      expect(socket.starts, 1);
      expect(source.calls, 2);
      // 只订阅一次：同一条推送只会被合并一次，走势只多一个点。
      expect(controller.quotes.first?.spark, [5, 200]);
    });

    test('销毁后启动不再拉概览也不连接', () async {
      final socket = FakeIndexSocket();
      final source = FakeIndexSource(() async => indexOverviewFixture());
      final controller = MSXQuotaIndexController(
        source: source,
        socket: socket,
      )..dispose();

      controller.start();
      await settleIndexEvents();

      expect(socket.starts, 0);
      expect(source.calls, 0);
    });

    test('已有报价时刷新失败，保留旧报价、不标记失败，但仍上报', () async {
      var fail = false;
      final errors = <String>[];
      final controller = MSXQuotaIndexController(
        source: FakeIndexSource(() async {
          if (fail) {
            throw StateError('network');
          }
          return indexOverviewFixture();
        }),
        onError: (message, _) => errors.add(message),
      );
      addTearDown(controller.dispose);

      await controller.reload();
      fail = true;
      await controller.reload();

      expect(controller.quotes.first?.price, Decimal.parse('100'));
      expect(controller.failed, isFalse);
      expect(controller.loading, isFalse);
      expect(errors, ['三大指数加载失败 type=StateError']);
    });

    test('已有报价时刷新不回到骨架状态', () async {
      final gate = Completer<MSXQuotaIndexOverview>();
      var first = true;
      final controller = MSXQuotaIndexController(
        source: FakeIndexSource(() {
          if (first) {
            first = false;
            return Future.value(indexOverviewFixture());
          }
          return gate.future;
        }),
      );
      addTearDown(controller.dispose);
      await controller.reload();
      final seen = <bool>[];
      controller.addListener(() => seen.add(controller.loading));

      final pending = controller.reload();
      expect(controller.loading, isFalse);
      gate.complete(indexOverviewFixture(name: '新名称'));
      await pending;

      expect(controller.quotes.first?.name, '新名称');
      expect(seen.every((loading) => !loading), isTrue);
    });

    test('首次加载中 loading 为 true，失败后恢复为 false 并标记失败', () async {
      final controller = MSXQuotaIndexController(
        source: FakeIndexSource(() => Future.error(StateError('network'))),
      );
      addTearDown(controller.dispose);
      expect(controller.loading, isTrue);

      await controller.reload();

      expect(controller.loading, isFalse);
      expect(controller.failed, isTrue);
    });
  });
}
