import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_index_controller.dart';

import 'support/msx_quota_index_controller_support.dart';

void main() {
  group('MSXQuotaIndexController 行情连接异常', () {
    test('推送流出错时上报，不影响已有报价和失败状态', () async {
      final socket = FakeIndexSocket();
      final errors = <String>[];
      final controller = MSXQuotaIndexController(
        source: FakeIndexSource(() async => indexOverviewFixture()),
        socket: socket,
        onError: (message, _) => errors.add(message),
      );
      addTearDown(controller.dispose);

      controller.start();
      await settleIndexEvents();
      socket.addError(StateError('push'));
      await settleIndexEvents();

      expect(errors, ['三大指数行情推送失败 type=StateError']);
      expect(controller.failed, isFalse);
      expect(controller.quotes.first?.price, Decimal.parse('100'));
    });

    test('启动行情连接失败时上报，概览照常加载', () async {
      final errors = <String>[];
      final controller = MSXQuotaIndexController(
        source: FakeIndexSource(() async => indexOverviewFixture()),
        socket: FakeIndexSocket(startError: StateError('connect')),
        onError: (message, _) => errors.add(message),
      );
      addTearDown(controller.dispose);

      controller.start();
      await settleIndexEvents();

      expect(errors, ['三大指数行情连接失败 type=StateError']);
      expect(controller.quotes.first?.name, '道琼斯');
      expect(controller.failed, isFalse);
      expect(controller.loading, isFalse);
    });

    test('销毁时停止行情连接，停止失败只上报', () async {
      final socket = FakeIndexSocket(stopError: StateError('stop'));
      final errors = <String>[];
      final controller = MSXQuotaIndexController(
        source: FakeIndexSource(() async => indexOverviewFixture()),
        socket: socket,
        onError: (message, _) => errors.add(message),
      );

      controller.start();
      await settleIndexEvents();
      controller.dispose();
      await settleIndexEvents();

      expect(socket.stops, 1);
      expect(errors, ['三大指数行情关闭失败 type=StateError']);
    });

    test('销毁后行情连接才出错或启动失败，不再上报', () async {
      final socket = FakeIndexSocket();
      final errors = <String>[];
      final controller = MSXQuotaIndexController(
        source: FakeIndexSource(() async => indexOverviewFixture()),
        socket: socket,
        onError: (message, _) => errors.add(message),
      );

      controller.start();
      await settleIndexEvents();
      controller.dispose();
      socket.addError(StateError('late push'));
      await settleIndexEvents();

      expect(errors, isEmpty);

      final lateStart = Completer<void>();
      final slow = SlowStartIndexSocket(lateStart.future);
      final other = MSXQuotaIndexController(
        source: FakeIndexSource(() async => indexOverviewFixture()),
        socket: slow,
        onError: (message, _) => errors.add(message),
      );
      other.start();
      other.dispose();
      lateStart.completeError(StateError('late start'));
      await settleIndexEvents();

      expect(errors, isEmpty);
    });
  });
}
