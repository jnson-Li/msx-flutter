import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_futures_config_recovery.dart';

void main() {
  // 页面加载器会把超时转为无配置结果；恢复器自身也支持抛错的加载器。
  // 两种失败都应保留旧请求期间的恢复信号，并在新配置就绪前禁止行情加载。
  for (final throwsFailure in [false, true]) {
    test('网络恢复和下拉在旧请求期间发生，失败后补发一次：抛错=$throwsFailure', () async {
      final recovery = MSXFuturesConfigRecovery();
      final oldResponse = Completer<void>();
      final retryResponse = Completer<void>();
      var loads = 0;
      var symbol = '';
      final marketRequests = <String>[];
      Future<void> refresh() => recovery.run(
            isActive: () => true,
            hasUsableConfig: () => symbol.isNotEmpty,
            loadConfig: () async {
              loads++;
              if (loads == 1) {
                await oldResponse.future;
                if (throwsFailure) throw TimeoutException('offline');
                return;
              }
              await retryResponse.future;
              symbol = 'aapl_usdt';
            },
            onReady: () => marketRequests.add(symbol),
          );
      final initial = refresh();
      await Future<void>.delayed(Duration.zero);
      final signals = List.generate(10, (_) => refresh());
      oldResponse.complete();
      await Future<void>.delayed(Duration.zero);
      expect(loads, 2);
      expect(marketRequests, isEmpty);
      retryResponse.complete();
      await Future.wait([initial, ...signals]);
      expect(loads, 2);
      expect(marketRequests, ['aapl_usdt']);
    });
  }

  test('补发期间重复信号不会无限重试，后续独立重试仍可恢复', () async {
    final recovery = MSXFuturesConfigRecovery();
    final oldResponse = Completer<void>();
    final retryResponse = Completer<void>();
    var loads = 0;
    var ready = false;
    var marketLoads = 0;
    Future<void> refresh() => recovery.run(
          isActive: () => true,
          hasUsableConfig: () => ready,
          loadConfig: () async {
            loads++;
            if (loads == 1) await oldResponse.future;
            if (loads == 2) await retryResponse.future;
            if (loads <= 2) throw TimeoutException('offline');
            ready = true;
          },
          onReady: () => marketLoads++,
        );
    final initial = refresh();
    await Future<void>.delayed(Duration.zero);
    expect(identical(initial, refresh()), isTrue);
    oldResponse.complete();
    await Future<void>.delayed(Duration.zero);
    expect(loads, 2);
    expect(identical(initial, refresh()), isTrue);
    final failure = expectLater(initial, throwsA(isA<TimeoutException>()));
    retryResponse.complete();
    await failure;
    expect(loads, 2);
    expect(marketLoads, 0);
    await refresh();
    expect(loads, 3);
    expect(marketLoads, 1);
  });

  test('页面销毁后不执行排队的补发', () async {
    final recovery = MSXFuturesConfigRecovery();
    final oldResponse = Completer<void>();
    var active = true;
    var loads = 0;
    var marketLoads = 0;
    Future<void> refresh() => recovery.run(
          isActive: () => active,
          hasUsableConfig: () => false,
          loadConfig: () async {
            loads++;
            await oldResponse.future;
          },
          onReady: () => marketLoads++,
        );
    final initial = refresh();
    await Future<void>.delayed(Duration.zero);
    final restored = refresh();
    active = false;
    oldResponse.complete();
    await Future.wait([initial, restored]);
    expect(loads, 1);
    expect(marketLoads, 0);
  });
}
