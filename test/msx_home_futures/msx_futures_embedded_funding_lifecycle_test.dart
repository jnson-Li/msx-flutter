import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_page_lifecycle_host.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';

void main() {
  for (final market in ['ordinary', 'rwa']) {
    testWidgets('$market 嵌入外层非零索引分页，首次加载后倒计时启动且隐藏时暂停', (tester) async {
      final observer = LifecycleObserver();
      addTearDown(observer.dispose);
      final controller = PageController();
      addTearDown(controller.dispose);
      final loaded = ValueNotifier(false);
      addTearDown(loaded.dispose);
      final started = tester.binding.clock.now();
      int elapsed() =>
          tester.binding.clock.now().difference(started).inMilliseconds;
      var requests = 0;
      await tester.pumpWidget(MaterialApp(
        navigatorObservers: [observer],
        home: PageViewLifecycleWrapper(
            child: PageView(
          controller: controller,
          children: [
            const ChildPageLifecycleWrapper(index: 0, child: Text('spot')),
            ChildPageLifecycleWrapper(
              index: 1,
              wantKeepAlive: true,
              child: MSXFuturesPageLifecycleHost(
                embedded: true,
                child: ChildPageLifecycleWrapper(
                  index: 0,
                  wantKeepAlive: true,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: loaded,
                    builder: (_, ready, __) => ready
                        ? MSXPerpetualFundingCountdown(
                            symbol: market,
                            nextCollectionTime: 1800000010000,
                            now: () => DateTime.fromMillisecondsSinceEpoch(
                                1800000000000 + elapsed()),
                            elapsedMilliseconds: elapsed,
                            refresh: () async {
                              requests++;
                            },
                            builder: (_, text) => Text('$market:$text'))
                        : const Text('loading'),
                  ),
                ),
              ),
            ),
          ],
        )),
      ));
      await tester.pump();
      controller.jumpToPage(1);
      await tester.pump();
      await tester.pump();
      expect(find.text('loading'), findsOneWidget);
      expect(tester.takeException(), isNull);
      loaded.value = true;
      await tester.pump();
      final seconds = (10000 - elapsed() + 999) ~/ 1000;
      expect(find.text('$market:00:00:${seconds.toString().padLeft(2, '0')}'),
          findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(
          find.text(
              '$market:00:00:${(seconds - 1).toString().padLeft(2, '0')}'),
          findsOneWidget);
      controller.jumpToPage(0);
      await tester.pump();
      await tester.pump(const Duration(seconds: 15));
      expect(requests, 0);
      controller.jumpToPage(1);
      await tester.pump();
      expect(requests, 1);
      expect(find.text('$market:00:00:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('独立入口仍为真实内层分页分发生命周期', (tester) async {
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    final started = tester.binding.clock.now();
    final controller = PageController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [observer],
      home: MSXFuturesPageLifecycleHost(
        embedded: false,
        child: PageView(controller: controller, children: [
          ChildPageLifecycleWrapper(
            index: 0,
            child: MSXPerpetualFundingCountdown(
                symbol: 'btc_usdt',
                nextCollectionTime: 1800000010000,
                now: () => DateTime.fromMillisecondsSinceEpoch(1800000000000 +
                    tester.binding.clock
                        .now()
                        .difference(started)
                        .inMilliseconds),
                refresh: () async {},
                builder: (_, text) => Text(text)),
          )
        ]),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00:09'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
