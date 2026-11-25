// 测试原生插件边界，直接导入宿主已有的传递依赖接口。
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_performance/msx_web_load_history.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'page_performance_fakes.dart';

/// 保留真实 DWebViewController 的创建、回调绑定与销毁时序，仅隔离平台通道。
class _Platform extends WebViewPlatform {
  late _Navigation navigation;
  late _Controller controller;
  @override
  PlatformWebViewController createPlatformWebViewController(
          PlatformWebViewControllerCreationParams params) =>
      controller = _Controller(params);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
          PlatformNavigationDelegateCreationParams params) =>
      navigation = _Navigation(params);
}

class _Navigation extends PlatformNavigationDelegate {
  _Navigation(super.params) : super.implementation();
  late PageEventCallback started;
  late PageEventCallback finished;
  late WebResourceErrorCallback error;
  late HttpResponseErrorCallback httpError;
  @override
  Future<void> setOnPageStarted(PageEventCallback callback) async =>
      started = callback;
  @override
  Future<void> setOnPageFinished(PageEventCallback callback) async =>
      finished = callback;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async =>
      error = callback;
  @override
  Future<void> setOnHttpError(HttpResponseErrorCallback callback) async =>
      httpError = callback;
  @override
  Future<void> setOnNavigationRequest(
      NavigationRequestCallback callback) async {}
  @override
  Future<void> setOnProgress(ProgressCallback callback) async {}
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();
  int clearCacheCalls = 0;
  String? visibleUrl;
  Future<String?>? visibleUrlResponse;
  Future<Object> Function()? readDomTiming;
  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {}
  @override
  Future<void> setOnJavaScriptAlertDialog(
      Future<void> Function(JavaScriptAlertDialogRequest) callback) async {}
  @override
  Future<void> setOnJavaScriptConfirmDialog(
      Future<bool> Function(JavaScriptConfirmDialogRequest) callback) async {}
  @override
  Future<void> setOnJavaScriptTextInputDialog(
      Future<String> Function(JavaScriptTextInputDialogRequest)
          callback) async {}
  @override
  Future<void> setUserAgent(String? userAgent) async {}
  @override
  Future<void> clearCache() async => clearCacheCalls++;
  @override
  Future<void> setVerticalScrollBarEnabled(bool enabled) async {}
  @override
  Future<void> setHorizontalScrollBarEnabled(bool enabled) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
      PlatformNavigationDelegate handler) async {}
  @override
  Future<void> runJavaScript(String javaScript) async {}
  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async =>
      readDomTiming == null ? '' : await readDomTiming!();
  @override
  Future<bool> canGoBack() async => false;
  @override
  Future<String?> currentUrl() async {
    final response = visibleUrlResponse;
    return response == null
        ? visibleUrl ?? 'https://example.com/preipo'
        : await response;
  }
  @override
  Future<String?> getTitle() async => 'fixture';
}

class _Stopwatch extends Fake implements Stopwatch {
  int milliseconds = 0;

  @override
  int get elapsedMilliseconds => milliseconds;
  @override
  void start() {}
  @override
  void stop() {}
}

JavaScriptMessage _domReady(String url, {int deliveryDelayMs = 0}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return JavaScriptMessage(message: jsonEncode({
    'url': url,
    'startedAt': now - deliveryDelayMs - 1,
    'readyAt': now - deliveryDelayMs,
  }));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Platform platform;
  late FakePagePerformance fake;
  late MSXWebViewController controller;
  late _Stopwatch clock;
  final history = MSXWebLoadHistory.instance;
  setUp(() {
    final previous = WebViewPlatform.instance;
    platform = _Platform();
    WebViewPlatform.instance = platform;
    addTearDown(() {
      // 平台接口禁止恢复为 null；没有原平台时保留隔离实现。
      if (previous != null) WebViewPlatform.instance = previous;
    });
    history.clear();
    addTearDown(history.clear);
    final devOpen = MSXDevToolConfig.devOpen;
    MSXDevToolConfig.setDevOpenForCurrentRun(true);
    addTearDown(() => MSXDevToolConfig.setDevOpenForCurrentRun(devOpen));
    fake = FakePagePerformance(stopwatchFactory: () => clock = _Stopwatch());
    controller = MSXWebViewController(
      sourceUrl: 'https://example.com/preipo',
      platformCreationParams: const PlatformWebViewControllerCreationParams(),
      pageLoadTracker: MSXWebLoadTracker(performance: fake.performance),
    );
  });

  test('通用 WebView 初始化时不清理平台缓存', () {
    expect(platform.controller.clearCacheCalls, 0);
    controller.onClose();
  });

  test('重定向只收到最终 URL 的完成回调，页面关闭后仍为成功', () async {
    const entry = 'https://example.com/preipo?hidNav=true';
    const target = 'https://example.com/preipo?redirected=1&hidNav=true';
    platform.navigation.started(entry);
    platform.controller.visibleUrl = target;
    platform.navigation.finished(target);
    await flushPerformance();
    expect(controller.showLoadingOverlay, isFalse);

    controller.onClose();
    await flushPerformance();
    expect(fake.traces.single.attributes['outcome'], 'success');
  });

  test('确认重定向期间的新导航不会被旧完成回调收尾', () async {
    const entry = 'https://example.com/preipo';
    const redirect = 'https://example.com/preipo?redirected=1';
    const next = 'https://example.com/benefit-center';
    final lookup = Completer<String?>();
    platform.controller.visibleUrlResponse = lookup.future;
    platform.navigation.started(entry);
    platform.navigation.finished(redirect);
    platform.navigation.started(next);
    lookup.complete(redirect);
    await flushPerformance();
    expect(fake.traces.single.events, isNot(contains('stop')));

    platform.navigation.finished(next);
    await flushPerformance();
    expect(fake.traces.single.attributes['outcome'], 'success');
    controller.onClose();
  });

  test('DOM 就绪和导航完成使用同一起点，DOM 不提前移除遮罩', () async {
    const url = 'https://example.com/preipo?hidNav=true';
    platform.navigation.started(url);
    clock.milliseconds = 400;
    await controller.handleDomTiming(_domReady(url));
    expect(controller.showLoadingOverlay, isTrue);
    expect(history.newestFirst, isEmpty);

    clock.milliseconds = 500;
    await controller.handleDomTiming(_domReady(url));
    clock.milliseconds = 900;
    platform.navigation.finished(url);
    await flushPerformance();
    final sample = history.newestFirst.single;
    expect(sample.domReadyMs, inInclusiveRange(390, 400));
    expect(sample.pageFinishedMs, 900);
    expect(controller.showLoadingOverlay, isFalse);
    controller.onClose();
  });

  test('DOM 就绪后退出，只记录 DOM 和取消时长', () async {
    const url = 'https://example.com/benefit-center';
    platform.navigation.started(url);
    clock.milliseconds = 400;
    await controller.handleDomTiming(_domReady(url));
    clock.milliseconds = 1500;
    controller.onClose();
    await flushPerformance();
    final sample = history.newestFirst.single;
    expect(sample.domReadyMs, inInclusiveRange(390, 400));
    expect(sample.elapsedMs, 1500);
    expect(sample.pageFinishedMs, isNull);
    expect(sample.outcome, MSXLoadOutcome.cancelled);
  });

  test('福利中心完成时没有 DOM 消息，从当前文档补回且不延迟成功', () async {
    const url = 'https://example.com/benefit-center?hidNav=true';
    platform.navigation.started(url);
    clock.milliseconds = 1053;
    final reading = Completer<Object>();
    platform.controller.readDomTiming = () => reading.future;
    final timing = jsonDecode(_domReady(url, deliveryDelayMs: 650).message)
        as Map<String, dynamic>;
    timing['navigationUrl'] = url;
    timing['url'] = 'https://example.com/benefit-center#/home';
    platform.navigation.finished(url);
    expect(controller.showLoadingOverlay, isFalse);
    expect(history.newestFirst.single.pageFinishedMs, 1053);
    expect(history.newestFirst.single.domReadyMs, isNull);

    clock.milliseconds = 1700;
    reading.complete(jsonEncode(timing));
    await flushPerformance();
    expect(history.newestFirst.single.domReadyMs, inInclusiveRange(350, 403));
    expect(history.newestFirst.single.pageFinishedMs, 1053);
    expect(fake.traces.single.metrics['load_time_ms'], 1053);
    controller.onClose();
  });

  test('补读过程中已开始新文档，结果不会写回旧记录或新记录', () async {
    const url = 'https://example.com/benefit-center';
    const next = 'https://example.com/preipo';
    platform.navigation.started(url);
    clock.milliseconds = 1000;
    final timing = _domReady(url, deliveryDelayMs: 650).message;
    final reading = Completer<Object>();
    platform.controller.readDomTiming = () => reading.future;
    platform.navigation.finished(url);
    platform.navigation.started(next);
    reading.complete(timing);
    await flushPerformance();
    expect(history.newestFirst.single.domReadyMs, isNull);

    platform.controller.readDomTiming = () async => '';
    platform.navigation.finished(next);
    await flushPerformance();
    expect(history.newestFirst.map((sample) => sample.domReadyMs), [null, null]);
    controller.onClose();
  });

  test('没有可用的文档计时，或 DOM 晚于完成时间时保留空值', () async {
    const url = 'https://example.com/benefit-center';
    for (final payload in [
      '',
      _domReady(
        'https://example.com/preipo',
        deliveryDelayMs: 200,
      ).message,
      _domReady(url, deliveryDelayMs: -300).message,
    ]) {
      platform.navigation.started(url);
      clock.milliseconds = 1000;
      platform.controller.readDomTiming = () async => payload;
      platform.navigation.finished(url);
      await flushPerformance();
      expect(history.newestFirst.first.domReadyMs, isNull);
      expect(history.newestFirst.first.pageFinishedMs, 1000);
    }
    controller.onClose();
  });

  test('重定向先收到 DOM，完成时间不含平台 URL 校验等待', () async {
    const entry = 'https://example.com/preipo';
    const target = 'https://example.com/preipo?redirected=1';
    final lookup = Completer<String?>();
    platform.controller.visibleUrlResponse = lookup.future;
    platform.navigation.started(entry);
    clock.milliseconds = 350;
    final dom = controller.handleDomTiming(_domReady(target));
    clock.milliseconds = 700;
    platform.navigation.finished(target);
    clock.milliseconds = 1200;
    lookup.complete(target);
    await dom;
    await flushPerformance();

    final sample = history.newestFirst.single;
    expect(sample.domReadyMs, inInclusiveRange(340, 350));
    expect(sample.pageFinishedMs, 700);
    expect(fake.traces.single.metrics['load_time_ms'], 700);
    controller.onClose();
  });

  test('上一文档与早于计时开始的 DOM 消息不记到本次加载', () async {
    const entry = 'https://example.com/preipo';
    const current = 'https://example.com/preipo?current=1';
    platform.navigation.started(entry);
    platform.navigation.started(current);
    platform.controller.visibleUrl = current;
    clock.milliseconds = 400;
    await controller.handleDomTiming(_domReady(entry));
    await controller.handleDomTiming(_domReady(current, deliveryDelayMs: 1000));
    await controller.handleDomTiming(const JavaScriptMessage(message: '{'));
    clock.milliseconds = 900;
    platform.navigation.finished(current);
    await flushPerformance();

    final sample = history.newestFirst.single;
    expect(sample.domReadyMs, isNull);
    expect(sample.pageFinishedMs, 900);
    controller.onClose();
  });

  test('实际 NavigationDelegate 完成时上报脱敏路径，关闭后旧回调不再采集', () async {
    const url = 'https://example.com/preipo?token=fixture';
    platform.navigation.started(url);
    platform.navigation.finished(url);
    await flushPerformance();
    expect(fake.traces.single.name, MSXPageLoad.traceName('/preipo', 'web'));
    expect(fake.traces.single.attributes['page'], '/preipo');
    expect(fake.traces.single.attributes['outcome'], 'success');
    controller.onClose();
    platform.navigation.started(url);
    await flushPerformance();
    expect(fake.traces, hasLength(1));
  });

  test('实际导航按脱敏路径分组，动态标识不进入五个属性或 Trace 名', () async {
    for (final path in ['detail', 'list']) {
      final suffix = path == 'detail' ? '/fixture-private-id' : '';
      final url =
          'https://h5.example/zh-CN/preipo/$path$suffix?token=fixture-secret';
      platform.navigation.started(url);
      platform.navigation.finished(url);
    }
    await flushPerformance();
    expect(fake.traces, hasLength(2));
    expect(fake.traces.map((t) => t.attributes['page']),
        ['/zh-CN/preipo/detail/:id', '/zh-CN/preipo/list']);
    expect(fake.traces.first.name, isNot(fake.traces.last.name));
    for (final trace in fake.traces) {
      expect(trace.attributes.keys.toSet(),
          {'page', 'kind', 'outcome', 'build_mode', 'app_env'});
      expect(trace.attributes['kind'], 'web');
      expect(trace.attributes['outcome'], 'success');
      expect(trace.attributes['build_mode'], 'debug');
      expect(trace.attributes['app_env'], isNotEmpty);
      expect(trace.metrics.keys, ['load_time_ms']);
      expect(trace.name, isNot(contains('fixture')));
    }
    controller.onClose();
  });

  const publicDetails = {
    'market/chance-details/30': 'market_chance_details_30',
    'community/post/42': 'community_post_42',
    'preipo/detail/123': 'preipo_detail_123',
  };
  for (final detail in publicDetails.entries) {
    test('${detail.key} 的公开编号保留在 Firebase', () async {
      final url = 'https://example.com/zh-CN/${detail.key}?token=fixture';
      platform.navigation.started(url);
      platform.navigation.finished(url);
      await flushPerformance();

      expect(fake.traces.single.attributes['page'], '/zh-CN/${detail.key}');
      expect(fake.traces.single.name, 'page_web_${detail.value}');
      controller.onClose();
    });
  }

  test('真实导航的帮助中心使用简洁名称，page 保留语言路径用于筛选', () async {
    for (final locale in ['zh-CN', 'en']) {
      final url = 'https://qa.example/$locale/help-center?token=fixture';
      platform.navigation.started(url);
      platform.navigation.finished(url);
    }
    await flushPerformance();
    expect(fake.traces.map((t) => t.name),
        ['page_web_help_center', 'page_web_help_center']);
    expect(fake.traces.map((t) => t.attributes['page']),
        ['/zh-CN/help-center', '/en/help-center']);
    expect(fake.traces.every((t) => t.attributes.length == 5), isTrue);
    controller.onClose();
  });

  test('真实导航回调保留 community 命名，同源未知页回退入口，跨域隔离', () async {
    controller.onClose();
    const entry = 'https://example.com/zh-CN/community';
    controller = MSXWebViewController(
      sourceUrl: entry,
      platformCreationParams: const PlatformWebViewControllerCreationParams(),
      pageLoadTracker:
          MSXWebLoadTracker(performance: fake.performance, entryUrl: entry),
    );
    for (final url in [
      entry,
      'https://example.com/private-route',
      'https://external.example/community'
    ]) {
      platform.navigation.started(url);
      platform.navigation.finished(url);
    }
    await flushPerformance();
    expect(fake.traces.map((trace) => trace.name), [
      'page_web_community',
      'page_web_community',
      'page_web_external',
    ]);
    expect(fake.traces.every((trace) => trace.attributes.length == 5), isTrue);
    expect(
        fake.traces.every((trace) =>
            trace.attributes['outcome'] == 'success' &&
            trace.metrics.keys.single == 'load_time_ms'),
        isTrue);
    controller.onClose();
  });

  test('实际错误回调只结束主文档；销毁终止在途加载', () async {
    const url = 'https://example.com/preipo';
    platform.navigation.started(url);
    platform.navigation.error(const WebResourceError(
      errorCode: -1009,
      description: 'fixture',
      isForMainFrame: false,
      url: url,
    ));
    await flushPerformance();
    expect(fake.traces.single.events, isNot(contains('stop')));
    platform.navigation.error(const WebResourceError(
      errorCode: -1009,
      description: 'fixture',
      isForMainFrame: true,
      url: url,
    ));
    platform.navigation.finished(url);
    await flushPerformance();
    expect(fake.traces.single.attributes['outcome'], 'error');
    platform.navigation.started(url);
    controller.onClose();
    await flushPerformance();
    expect(fake.traces.last.attributes['outcome'], 'cancelled');
  });

  test('实际 HTTP 回调过滤子资源地址，主文档 HTTP 错误不记为成功', () async {
    const url = 'https://example.com/preipo';
    platform.navigation.started(url);
    platform.navigation.httpError(HttpResponseError(
      request: WebResourceRequest(uri: Uri.parse('$url/image.png')),
    ));
    await flushPerformance();
    expect(fake.traces.single.events, isNot(contains('stop')));
    platform.navigation.httpError(HttpResponseError(
      request: WebResourceRequest(uri: Uri.parse(url)),
    ));
    platform.navigation.finished(url);
    await flushPerformance();
    expect(fake.traces.single.attributes['outcome'], 'error');
    controller.onClose();
  });
}
