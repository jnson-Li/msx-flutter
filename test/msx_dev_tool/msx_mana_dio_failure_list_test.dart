import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_mana/src/plugins/mana_dio/dio_failure_list_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_dev_tool/msx_mana_dio_localization.dart';

// UI 只需要采集通知，完整 Dio 错误传播由采集测试中的无网络适配器覆盖。
class _ErrorHandler extends ErrorInterceptorHandler {
  DioException? forwarded;

  @override
  void next(DioException error) => forwarded = error;
}

void _record(String path, DateTime time) {
  ManaDioCollector().onError(
    DioException(
      requestOptions: RequestOptions(
        path: 'https://fixture.invalid$path',
        extra: {'manaDioRequestStartTime': time},
      ),
      type: DioExceptionType.connectionError,
    ),
    _ErrorHandler(),
  );
}

Future<void> _mount(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: const Scaffold(
      body: ManaDio(
        failureLabelsBuilder: msxManaDioFailureLabels,
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

List<String> _visibleEndpoints(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data ?? '')
    .where((text) => text.startsWith('GET https://fixture.invalid/'))
    .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final collector = ManaDioCollector();
  setUp(() async {
    collector.clear();
    await Lokalise.initMock();
  });
  tearDown(collector.clear);

  test('无响应升降序稳定，同毫秒及缺失开始时间有确定顺序', () {
    final older = DateTime(2026, 1, 1, 10);
    final newer = DateTime(2026, 1, 1, 11);
    ManaDioFailure item(String endpoint, DateTime? start, DateTime end) =>
        ManaDioFailure(
          method: 'GET',
          endpoint: endpoint,
          type: DioExceptionType.cancel,
          errorClass: null,
          startedAt: start,
          failedAt: end,
        );
    final input = [
      item('/new', newer, newer),
      item('/old', older, older),
      item('/same', older, older),
      item('/no-start', null, newer.add(const Duration(hours: 1))),
    ];
    expect(sortManaDioFailures(input, ascending: true).map((e) => e.endpoint),
        ['/old', '/same', '/new', '/no-start']);
    expect(sortManaDioFailures(input, ascending: false).map((e) => e.endpoint),
        ['/no-start', '/new', '/old', '/same']);
  });

  // 使用真实 ARB 生成文案挂载完整检查器，确保分类入口、独立数据源和实时数量一致。
  for (final entry in {
    const Locale('zh', 'CN'): '无响应',
    const Locale('zh', 'TW'): '無回應',
    const Locale('en'): 'No response',
    const Locale('ja'): '応答なし',
    const Locale('ko'): '응답 없음',
  }.entries) {
    testWidgets('独立入口和清空使用 ${entry.key} 文案', (tester) async {
      _record('/failure', DateTime(2026, 1, 1));
      collector.addResponse(Response(
          requestOptions: RequestOptions(path: '/http-response'),
          statusCode: 200));
      await _mount(tester, entry.key);
      expect(find.widgetWithText(FilterChip, 'Put'), findsNothing);
      expect(find.widgetWithText(FilterChip, 'Delete'), findsNothing);
      expect(find.text('connectionError'), findsNothing);
      final category = find.widgetWithText(FilterChip, '${entry.value} (1)');
      await tester.ensureVisible(category);
      await tester.tap(category);
      await tester.pumpAndSettle();
      expect(find.text('connectionError'), findsOneWidget);
      expect(
          _visibleEndpoints(tester), ['GET https://fixture.invalid/failure']);
      expect(find.text('/http-response'), findsNothing);
      _record('/second', DateTime(2026, 1, 2));
      await tester.pumpAndSettle();
      expect(find.text('${entry.value} (2)'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.block_flipped));
      await tester.pumpAndSettle();
      expect(find.text('${entry.value} (0)'), findsOneWidget);
      expect(collector.responses.value, isEmpty);
      expect(collector.failures.value, isEmpty);
      expect(find.text('connectionError'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }

  testWidgets('独立列表支持升降序和忽略大小写的端点搜索', (tester) async {
    _record('/new', DateTime(2026, 1, 2));
    _record('/old', DateTime(2026, 1, 1));
    await _mount(tester, const Locale('zh', 'CN'));
    final category = find.widgetWithText(FilterChip, '无响应 (2)');
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(_visibleEndpoints(tester),
        ['GET https://fixture.invalid/old', 'GET https://fixture.invalid/new']);
    await tester.tap(find.byTooltip('时间升序'));
    await tester.pumpAndSettle();
    expect(_visibleEndpoints(tester),
        ['GET https://fixture.invalid/new', 'GET https://fixture.invalid/old']);
    await tester.tap(find.byIcon(Icons.filter_alt_off_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'FIXTURE.INVALID/OLD');
    await tester.pump(const Duration(milliseconds: 600));
    expect(_visibleEndpoints(tester), ['GET https://fixture.invalid/old']);
    await tester.enterText(find.byType(TextField), '/missing');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('暂无匹配的无响应记录'), findsOneWidget);
    expect(find.text('无响应 (2)'), findsOneWidget);
    // 分类切换后迟到的列表绘制回调不能访问已经脱离 ScrollController 的位置。
    await tester.tap(find.widgetWithText(FilterChip, 'All'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  // 真实列表展开后复制内容必须来自采集快照；平台剪贴板用 mock 隔离。
  testWidgets('无响应展开显示完整请求并复制 cURL 和错误信息', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    collector.onError(
      DioException(
        requestOptions: RequestOptions(
          path: 'https://fixture.invalid/user/123?filter=all',
          method: 'POST',
          headers: {'X-Fixture': 'fixture-header'},
          data: {'value': 'fixture-body'},
        ),
        type: DioExceptionType.connectionError,
        message: 'fixture-message',
        error: 'fixture-cause',
      ),
      _ErrorHandler(),
    );
    final item = collector.failures.value.single;
    await _mount(tester, const Locale('zh', 'CN'));
    final category = find.widgetWithText(FilterChip, '无响应 (1)');
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(find.text('复制 cURL'), findsNothing);
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    expect(find.text(item.requestDetails), findsOneWidget);
    expect(find.text(item.errorDetails), findsOneWidget);
    await tester.ensureVisible(find.text('复制 cURL'));
    await tester.tap(find.text('复制 cURL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('复制错误信息'));
    await tester.pumpAndSettle();
    expect(copied, [item.curl, item.errorDetails]);
    expect(copied.first, contains('fixture-body'));
    expect(copied.last, contains('fixture-cause'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('窄屏分类可横向滚动，无响应内容不溢出', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    _record('/ex/future-u/market/public/symbol/list', DateTime(2026, 1, 1));
    await _mount(tester, const Locale('zh', 'CN'));
    final category = find.widgetWithText(FilterChip, '无响应 (1)');
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(find.text('connectionError'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('真实 Mana Overlay 不含 Lt，仍从宿主导航树显示中文', (tester) async {
    final key = GlobalKey<NavigatorState>();
    final plugin = ManaDio(
      failureLabelsBuilder: (context) =>
          msxManaDioFailureLabels(key.currentContext ?? context),
    );
    final manager = ManaPluginManager.instance;
    manager.register(plugin);
    addTearDown(() {
      manager.deactivateManaPluggable(plugin);
      manager.pluginsMap.remove(plugin.name);
    });
    _record('/overlay-failure', DateTime(2026, 1, 1));
    await tester.pumpWidget(ManaWidget(
      child: MaterialApp(
        navigatorKey: key,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: const Scaffold(body: SizedBox()),
      ),
    ));
    await tester.pumpAndSettle();
    manager.activateManaPluggable(plugin);
    await tester.pumpAndSettle();
    final category = find.widgetWithText(FilterChip, '无响应 (1)');
    expect(category, findsOneWidget);
    final overlayContext = tester.element(find.byType(ManaDio));
    expect(Localizations.of<Lt>(overlayContext, Lt), isNull);
    expect(msxManaDioFailureLabels(overlayContext).category, 'No response');
    expect(msxManaDioFailureLabels(null).category, 'No response');
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(find.text('connectionError'), findsOneWidget);
    expect(tester.takeException(), isNull);
    manager.deactivateManaPluggable(plugin);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
