import 'dart:io';

import 'package:get/get.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_spot/msx_fav_spot_list_item.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import '../msx_widgets/msx_duo_main_tabs_test.dart' show host;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_duo_market_browser.dart';
import 'package:msx/msx_k_line/msx_widget/msx_mini_k_line_widget.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_k_line_market_controller.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _TitleCase {
  const _TitleCase(this.type, this.symbol, this.title);
  final MSXKlineMarketType type;
  final String symbol;
  final String title;
}

class _OfflineFavorites extends GetxController implements MSXFavSpotController {
  @override
  String convertCoinUnit = '';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Preview extends StatefulWidget {
  const _Preview({required this.disposed});
  final VoidCallback disposed;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  @override
  void dispose() {
    widget.disposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('live preview');
}

// 隔离网络和原生持久化，仅在图表边界模拟默认 24+204 的迷你图表；
// 接到真实面板约束后填满视口，并用周期状态验证调整高度不会重新挂载。
class _HeightPreview extends StatefulWidget {
  const _HeightPreview({required this.onInit, required this.onDispose});
  final VoidCallback onInit;
  final VoidCallback onDispose;
  @override
  State<_HeightPreview> createState() => _HeightPreviewState();
}

class _HeightPreviewState extends State<_HeightPreview> {
  var period = 15;
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) => SizedBox(
            key: const ValueKey('measured-preview'),
            height: constraints.hasBoundedHeight ? constraints.maxHeight : 228,
            child: Column(children: [
              SizedBox(
                  height: 24,
                  child: GestureDetector(
                      onTap: () => setState(() => period = 60),
                      child: Text('period-$period'))),
              const Expanded(child: SizedBox.expand()),
              const SizedBox(
                  key: ValueKey('plot-bottom'),
                  height: 1,
                  width: double.infinity,
                  child: ColoredBox(color: Colors.black)),
            ]),
          ));
}

void main() {
  setUpAll(() async => Lokalise.initMock());
  testWidgets('未选交易对显示文字引导且无伪按钮，选择后显示预览', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 800);
    addTearDown(tester.view.reset);
    final oldInterval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(() =>
        VisibilityDetectorController.instance.updateInterval = oldInterval);
    await tester.pumpWidget(host(MSXDuoMarketBrowser(
      previewChartBuilder: (_) => const Text('selected-chart'),
      child: Builder(
          builder: (context) => TextButton(
              onPressed: () => msxOpenQuotaDetail(context,
                  type: MSXKlineMarketType.spot, symbol: 'btc_usdt'),
              child: const Text('choose-empty-pair'))),
    )));
    await tester.pumpAndSettle();
    expect(find.text('选择交易对'), findsOneWidget);
    expect(find.text('从左侧选择交易对，查看 K 线'), findsOneWidget);
    expect(find.byIcon(Icons.touch_app_outlined), findsNothing);
    final empty = find.byKey(const ValueKey('market-preview-empty'));
    expect(empty, findsOneWidget);
    expect(
        find.descendant(
            of: empty,
            matching: find.byWidgetPredicate((widget) =>
                widget is TextButton ||
                widget is InkWell ||
                widget is IconButton)),
        findsNothing);
    await tester.tap(find.text('choose-empty-pair'));
    await tester.pumpAndSettle();
    expect(empty, findsNothing);
    expect(find.text('selected-chart'), findsOneWidget);
    expect(find.text('BTC/USDT'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('右侧预览按可用高度铺满，键盘下保留最小图高且不重建周期状态', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);
    addTearDown(tester.view.reset);
    final oldInterval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(() =>
        VisibilityDetectorController.instance.updateInterval = oldInterval);
    var height = 640.0;
    var keyboard = 0.0;
    var created = 0;
    var disposed = 0;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: StatefulBuilder(builder: (context, setState) {
          update = setState;
          return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.fromLTRB(64, 24, 84, 34),
                viewInsets: EdgeInsets.only(bottom: keyboard),
              ),
              child: Scaffold(
                  resizeToAvoidBottomInset: false,
                  body: SafeArea(
                      child: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                        height: height,
                        child: MSXDuoMarketBrowser(
                          previewChartBuilder: (_) => _HeightPreview(
                              onInit: () => created++,
                              onDispose: () => disposed++),
                          child: Builder(
                              builder: (context) => TextButton(
                                  onPressed: () => msxOpenQuotaDetail(context,
                                      type: MSXKlineMarketType.spot,
                                      symbol: 'btc_usdt'),
                                  child: const Text('select-height-pair'))),
                        )),
                  ))));
        })));
    await tester.pumpAndSettle();
    await tester.tap(find.text('select-height-pair'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('period-15'));
    await tester.pump();
    final original = tester.state(find.byType(_HeightPreview));
    for (final available in [480.0, 640.0, 800.0]) {
      update(() => height = available);
      await tester.pumpAndSettle();
      final panel = tester.getRect(find.byType(MSXDuoMarketBrowser));
      final header = tester.getRect(find.byType(MSXDuoMarketPreviewHeader));
      final plot =
          tester.getRect(find.byKey(const ValueKey('measured-preview')));
      // 右栏从共同内容区顶部开始，不能额外下移；标题保留完整 44 高点击区。
      expect(header.top, panel.top);
      expect(header.height, 44);
      expect(plot.top, header.bottom);
      expect(plot.bottom, closeTo(panel.bottom - 16, .001));
      expect(plot.height, greaterThan(300));
      expect(identical(tester.state(find.byType(_HeightPreview)), original),
          isTrue);
      expect(find.text('period-60'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    update(() {
      height = 200;
      keyboard = 300;
    });
    await tester.pumpAndSettle();
    expect(
        tester.getSize(find.byKey(const ValueKey('measured-preview'))).height,
        228);
    await tester.ensureVisible(find.byKey(const ValueKey('plot-bottom')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('plot-bottom')).hitTestable(),
        findsOneWidget);
    expect(find.text('period-60'), findsOneWidget);
    expect(created, 1);
    expect(disposed, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    expect(disposed, 1);
  });

  testWidgets('无高度约束的复用容器保持原迷你图高度', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 800);
    addTearDown(tester.view.reset);
    final oldInterval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(() =>
        VisibilityDetectorController.instance.updateInterval = oldInterval);
    await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
              child: MSXDuoMarketBrowser(
            previewChartBuilder: (_) =>
                _HeightPreview(onInit: () {}, onDispose: () {}),
            child: Builder(
                builder: (context) => TextButton(
                    onPressed: () => msxOpenQuotaDetail(context,
                        type: MSXKlineMarketType.spot, symbol: 'btc_usdt'),
                    child: const Text('unbounded-pair'))),
          )),
        )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('unbounded-pair'));
    await tester.pumpAndSettle();
    expect(
        tester.getSize(find.byKey(const ValueKey('measured-preview'))).height,
        228);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('预览动态高度转交真实图表，原迷你图调用默认仍为204', () {
    final controller = MSXMiniKlineMarketController();
    addTearDown(controller.dispose);
    MSXMiniKlineWidget mini({double? height}) => height == null
        ? MSXMiniKlineWidget(
            controller: controller, marketType: '1', symbol: 'btc_usdt')
        : MSXMiniKlineWidget(
            controller: controller,
            marketType: '1',
            symbol: 'btc_usdt',
            mainChartHeight: height);
    expect(mini().mainChartHeight, 204);
    expect(mini(height: 480).mainChartHeight, 480);
    expect(() => mini(height: 0), throwsAssertionError);
    // 补充保护生产接线：高度测试仅隔离了网络图表，不能让真实子图仍写死 204。
    final browser = File('lib/msx_quota/msx_duo_market_browser.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'\s+'), '');
    final renderer =
        File('lib/msx_k_line/msx_widget/msx_mini_k_line_widget.dart')
            .readAsStringSync()
            .replaceAll(RegExp(r'\s+'), '');
    expect(browser, contains('mainChartHeight:mainHeight,'));
    expect(renderer, contains('mainChartHeight:widget.mainChartHeight,'));
  });

  testWidgets('真实行情预览标题按类型格式化，点击详情仍传原始小写symbol', (tester) async {
    await Lokalise.initMock();
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 800);
    addTearDown(tester.view.reset);
    for (final entry in const [
      _TitleCase(MSXKlineMarketType.spot, 'aster_usdt', 'ASTER/USDT'),
      _TitleCase(MSXKlineMarketType.uType, 'aster_usdt', 'ASTERUSDT'),
      _TitleCase(MSXKlineMarketType.stock, 'gld_usdt', 'GLD.M/USDT'),
      _TitleCase(MSXKlineMarketType.rwaFutures, 'aapl_usdt', 'AAPLUSDT'),
    ]) {
      String? routedSymbol;
      String? routedMarket;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: MSXDuoMarketBrowser(
                previewChartBuilder: (selection) => const SizedBox(height: 200),
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => msxOpenQuotaDetail(
                      context,
                      type: entry.type,
                      symbol: entry.symbol,
                    ),
                    child: const Text('select-pair'),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: MSXRouterManifest.kLineMainPath,
            builder: (context, state) {
              routedSymbol = state.queryParams['symbol'];
              routedMarket = state.queryParams['marketType'];
              return const Scaffold(body: Text('real-detail-route'));
            },
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        routerConfig: router,
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('select-pair'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(MSXDuoMarketPreviewHeader),
          matching: find.text(entry.title),
        ),
        findsOneWidget,
      );
      expect(find.text(entry.symbol), findsNothing);
      await tester.tap(find.text(entry.title));
      await tester.pumpAndSettle();
      expect(routedSymbol, entry.symbol);
      expect(routedMarket, entry.type.value);
      expect(find.text('real-detail-route'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
    }
  });

  testWidgets('真实自选行接入内屏预览，行情Tab离屏释放预览资源', (tester) async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.put<MSXFavSpotController>(_OfflineFavorites());
    addTearDown(Get.reset);
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final oldInterval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(
      () => VisibilityDetectorController.instance.updateInterval = oldInterval,
    );
    var visible = true;
    var disposed = 0;
    MSXDuoMarketSelection? selected;
    late StateSetter update;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return IndexedStack(
              index: visible ? 0 : 1,
              children: [
                MSXDuoMarketBrowser(
                  detailBuilder: (context, selection) {
                    selected = selection;
                    return _Preview(disposed: () => disposed++);
                  },
                  child: Column(
                    children: [
                      MSXFavSpotListItem(
                        index: 0,
                        bean: MSXSpotQuotaListModel(
                          symbol: 'btc_usdt',
                          baseCurrency: 'BTC',
                          quoteCurrency: 'USDT',
                          close: '158.0001',
                          isOnLine: true,
                          cr: '0.01',
                        ),
                      ),
                    ],
                  ),
                ),
                const Text('other tab'),
              ],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MSXFavSpotListItem));
    await tester.pumpAndSettle();
    expect(selected?.type, MSXKlineMarketType.spot);
    expect(selected?.symbol, 'btc_usdt');
    expect(selected?.initPrice, '158.0001');
    expect(find.text('live preview'), findsOneWidget);
    update(() => visible = false);
    await tester.pumpAndSettle();
    expect(disposed, 1);
    update(() => visible = true);
    await tester.pumpAndSettle();
    expect(find.text('live preview'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('行情宽屏选择就地预览，窄屏进入原路由并保留选择', (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final oldInterval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(
      () => VisibilityDetectorController.instance.updateInterval = oldInterval,
    );
    var width = 900.0;
    late StateSetter update;
    final route = MSXRouterManifest.kLineMainPage(
      type: MSXKlineMarketType.stock,
      symbol: 'AAPL_USDT',
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: width,
                    child: MSXDuoMarketBrowser(
                      detailBuilder: (context, selection) => Text(
                        'preview:${selection.type.value}:${selection.symbol}',
                      ),
                      child: Builder(
                        builder: (context) => Column(
                          children: [
                            const TextField(),
                            TextButton(
                              onPressed: () => msxOpenQuotaDetail(
                                context,
                                type: MSXKlineMarketType.stock,
                                symbol: 'AAPL_USDT',
                              ),
                              child: const Text('AAPL'),
                            ),
                            TextButton(
                              onPressed: () => msxOpenQuotaDetail(
                                context,
                                type: MSXKlineMarketType.rwaFutures,
                                symbol: 'AAPLUSDT',
                              ),
                              child: const Text('contract'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        GoRoute(
          path: Uri.parse(route).path,
          builder: (context, state) =>
              const Scaffold(body: Text('full detail')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        routerConfig: router,
      ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'filter');
    await tester.tap(find.text('AAPL'));
    await tester.pump();
    expect(find.text('preview:11:AAPL_USDT'), findsOneWidget);
    await tester.tap(find.text('contract'));
    await tester.pump();
    expect(find.text('preview:12:AAPLUSDT'), findsOneWidget);
    expect(find.text('preview:11:AAPL_USDT'), findsNothing);
    update(() => width = 390);
    await tester.pumpAndSettle();
    expect(find.text('filter'), findsOneWidget);
    expect(find.text('preview:12:AAPLUSDT'), findsNothing);
    update(() => width = 900);
    await tester.pumpAndSettle();
    expect(find.text('preview:12:AAPLUSDT'), findsOneWidget);
    update(() => width = 390);
    await tester.pumpAndSettle();
    await tester.tap(find.text('AAPL'));
    await tester.pumpAndSettle();
    expect(find.text('full detail'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
