import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:msx/msx_performance/msx_sentry_home_observer.dart';
import 'package:msx/msx_widgets/msx_image.dart';

import 'msx_sentry_home_performance_test.dart' show RecordingSpan;

void main() {
  testWidgets('移除监控后位图仍使用缩放缓存，保留圆形圆角及尺寸配置', (tester) async {
    const url = 'https://icons.invalid/sentry-pages-cached.png';
    final provider = ResizeImage.resizeIfNeeded(32, 40,
        const CachedNetworkImageProvider(url, maxWidth: 64, maxHeight: 80));
    final key = await provider.obtainKey(ImageConfiguration.empty);
    final completer = ControlledCompleter();
    final image = await tester.runAsync(() => createTestImage());
    completer.deliver(ImageInfo(image: image!));
    PaintingBinding.instance.imageCache.putIfAbsent(key, () => completer);
    final root = RecordingSpan();
    final performance = MSXSentryHomePerformance(
        enabled: () => true,
        pagePath: '/main/market',
        startTransaction: () => root);
    await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(size: Size(400, 800)),
        child: Directionality(
            textDirection: TextDirection.ltr,
            child: MSXSentryHomeObserver(
                active: true,
                performance: performance,
                child: const SizedBox(
                    width: 24,
                    height: 24,
                    child: MSXJCNetWorkImage(url,
                        isCircle: true,
                        borderRadius: 8,
                        enableMemoryOptimization: true,
                        memCacheWidth: 32,
                        memCacheHeight: 40,
                        maxWidth: 64,
                        maxHeight: 80,
                        placeholderWidget: SizedBox()))))));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(ClipOval), findsOneWidget);
    expect(root.children, isEmpty);
    expect(root.data, isNot(contains('resource_count')));
    expect(root.data, isNot(contains('business.resource_load')));
    expect(root.tags['outcome'], 'settled');
    await tester.pumpWidget(const SizedBox());
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SVG 尚未下载也不阻塞页面计时，不再上报图片资源', (tester) async {
    final previous = HttpOverrides.current;
    final http = _IconHttpOverrides();
    HttpOverrides.global = http;
    addTearDown(() => HttpOverrides.global = previous);
    var root = RecordingSpan();
    final performance = MSXSentryHomePerformance(
        enabled: () => true,
        pagePath: '/main/trade',
        startTransaction: () => root);
    Widget page() => Directionality(
        textDirection: TextDirection.ltr,
        child: MSXSentryHomeObserver(
            active: true,
            performance: performance,
            child: const SizedBox(
                width: 24,
                height: 24,
                child: MSXJCNetWorkImage(
                    'https://icons.invalid/sentry-pages-shared.svg',
                    placeholderWidget: SizedBox()))));
    await tester.pumpWidget(page());
    await tester.pump();
    expect(find.byType(MSXJCNetWorkImage), findsOneWidget);
    expect(http.calls, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(root.tags['outcome'], 'settled');
    expect(root.children, isEmpty);
    expect(root.data, isNot(contains('resource_count')));
    expect(root.data, isNot(contains('business.resource_load')));
    http.gate.complete();
    await tester.pumpAndSettle();
    expect(root.finishes, 1);
    root = RecordingSpan();
    performance.reload();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(http.calls, 1);
    expect(root.tags['outcome'], 'settled');
    expect(root.children, isEmpty);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}

class _IconHttpOverrides extends HttpOverrides {
  int calls = 0;
  final gate = Completer<void>();
  @override
  HttpClient createHttpClient(SecurityContext? context) => _IconClient(this);
}

class _IconClient implements HttpClient {
  _IconClient(this.owner);
  final _IconHttpOverrides owner;
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    owner.calls++;
    await owner.gate.future;
    return _IconRequest();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _IconRequest implements HttpClientRequest {
  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  HttpHeaders get headers => _IconHeaders();
  @override
  Future<HttpClientResponse> close() async => _IconResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _IconHeaders implements HttpHeaders {
  @override
  void forEach(void Function(String, List<String>) action) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _IconResponse extends Stream<List<int>> implements HttpClientResponse {
  final bytes = utf8.encode(
      '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24"><rect width="24" height="24"/></svg>');
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpHeaders get headers => _IconHeaders();
  @override
  bool get isRedirect => false;
  @override
  List<RedirectInfo> get redirects => [];
  @override
  bool get persistentConnection => false;
  @override
  String get reasonPhrase => 'OK';
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream.value(bytes).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class ControlledCompleter extends ImageStreamCompleter {
  void deliver(ImageInfo image) => setImage(image);
}
