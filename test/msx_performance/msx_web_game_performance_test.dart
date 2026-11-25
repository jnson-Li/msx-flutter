import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_controller.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';

import '../msx_biz/msx_web_game/web_game_test_support.dart';
import 'page_performance_fakes.dart';

void main() {
  test('WebGame 实际加载回调、重试与控制器销毁分别结束独立 Trace', () async {
    final fake = FakePagePerformance();
    final controller = MSXWebGameController(
      appId: 'fixture',
      texts: const FakeWebGameTexts(),
      repository: StubOpenPlatformRepository(),
      languageId: () => 'en',
      appUserTheme: () => 'dark',
      getSession: () => '',
      pageLoadTracker:
          MSXWebLoadTracker(performance: fake.performance, webGame: true),
    );
    const url = 'https://example.com/game?token=fixture';
    controller.onWebLoadStart(url: url);
    expect(controller.webLoading.value, isTrue);
    controller.onWebLoadEnd(url: url);
    expect(controller.webLoading.value, isFalse);
    expect(controller.initialLoadDone.value, isTrue);

    controller.onWebLoadStart(url: url);
    controller.pageLoadTracker.failed(url: url, mainFrame: true);
    controller.onWebLoadEnd();
    controller.onWebLoadStart(url: url);
    controller.onWebLoadEnd(url: url);
    controller.onWebLoadStart(url: url);
    controller.onClose();
    await flushPerformance();
    expect(fake.traces.map((t) => t.attributes['outcome']),
        ['success', 'error', 'success', 'cancelled']);
    expect(
        fake.traces
            .every((t) => t.name == MSXPageLoad.traceName('/game', 'web')),
        isTrue);
    expect(fake.traces.every((t) => t.attributes['page'] == '/game'), isTrue);
    controller.pageLoadTracker.started(url);
    expect(fake.traces, hasLength(4));
  });
}
