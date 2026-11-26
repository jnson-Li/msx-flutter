import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// 加密货币行情外壳：自选、币币现货、币币合约。
/// 子页换成占位，只验证懒创建、跳转、语言切换和监听释放，不访问网络。

void main() {
  late MSXEventBus previousBus;

  setUpAll(() async => Lokalise.initMock());

  setUp(() {
    previousBus = eventBus;
    eventBus = MSXEventBus();
    final previous = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(() {
      VisibilityDetectorController.instance.updateInterval = previous;
      eventBus = previousBus;
    });
  });

  final built = <String>[];
  var sequence = 0;

  Widget page() {
    return MSXCryptoQuotaPage(
      tabBuilder: (_, index) {
        final id = '$index-$sequence';
        sequence++;
        built.add(id);
        return Text('page-$id', key: ValueKey('page-$id'));
      },
    );
  }

  Widget host(Widget child) {
    return MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: SizedBox(width: 390, height: 700, child: child)),
      ),
    );
  }

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    built.clear();
    sequence = 0;
    await tester.pumpWidget(host(page()));
  }

  /// 可见性回调在帧结束后才建子页。建完再泵一帧，让 setState 真正挂上占位。
  Future<void> reveal(WidgetTester tester) async {
    for (var i = 0; i < 5 && built.isEmpty; i++) {
      await tester.pump();
    }
    await tester.pump();
  }

  TabController tabs(WidgetTester tester) {
    return tester
        .widget<ExtendedTabBarView>(find.byType(ExtendedTabBarView))
        .controller!;
  }

  Future<void> fireOpen(
    WidgetTester tester, {
    required String firstTab,
    String? secondTab,
  }) async {
    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: firstTab, secondTab: secondTab),
      sticky: true,
    );
    WidgetsBinding.instance.scheduleFrame();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  group('懒创建', () {
    testWidgets('露出前当前页是骨架，露出后只创建自选', (tester) async {
      await mount(tester);
      // 本地化下一帧才挂上页面。这一帧还没处理可见性回调。
      // TabBarView 只挂当前页，所以这时只能看到一个骨架。
      await tester.pump();

      expect(built, isEmpty);
      expect(find.byType(MSXSpotListSkeleton), findsOneWidget);

      await reveal(tester);

      expect(built, ['0-0']);
      expect(find.text('page-0-0'), findsOneWidget);
      expect(find.byType(MSXSpotListSkeleton), findsNothing);
      expect(tabs(tester).index, 0);
      expect(find.text('自选'), findsOneWidget);
      expect(find.text('币币现货'), findsOneWidget);
      expect(find.text('币币合约'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('点到现货和合约才创建对应页，再次露出不重复创建', (tester) async {
      await mount(tester);
      await reveal(tester);

      await tester.tap(find.text('币币现货'));
      await tester.pumpAndSettle();
      expect(tabs(tester).index, 1);
      expect(built, ['0-0', '1-1']);

      await tester.tap(find.text('币币合约'));
      await tester.pumpAndSettle();
      expect(tabs(tester).index, 2);
      expect(built, ['0-0', '1-1', '2-2']);

      await tester.tap(find.text('自选'));
      await tester.pumpAndSettle();
      expect(built, ['0-0', '1-1', '2-2']);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('跳转和语言切换', () {
    testWidgets('现货、合约和自选事件落到对应子页，美股事件忽略', (tester) async {
      await mount(tester);
      await reveal(tester);

      await fireOpen(tester, firstTab: 'spot');
      expect(tabs(tester).index, 1);
      expect(find.text('page-1-1'), findsOneWidget);

      await fireOpen(tester, firstTab: 'futures');
      expect(tabs(tester).index, 2);
      expect(find.text('page-2-2'), findsOneWidget);

      await fireOpen(tester, firstTab: 'usStock');
      expect(tabs(tester).index, 2);

      await fireOpen(tester, firstTab: 'quota', secondTab: 'rwaSpot');
      expect(tabs(tester).index, 2);

      await fireOpen(tester, firstTab: 'quota', secondTab: 'spot');
      expect(tabs(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('停在自选时切换语言会换一个新的自选页', (tester) async {
      await mount(tester);
      await reveal(tester);

      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();

      expect(find.text('page-0-0'), findsNothing);
      expect(find.text('page-0-1'), findsOneWidget);
      expect(tabs(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('停在现货时切换语言保留现货页，回到自选才重建', (tester) async {
      await mount(tester);
      await reveal(tester);
      await tester.tap(find.text('币币现货'));
      await tester.pumpAndSettle();

      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();

      expect(find.text('page-1-1'), findsOneWidget);
      expect(find.text('page-0-0'), findsNothing);
      expect(built, ['0-0', '1-1']);

      await tester.tap(find.text('自选'));
      await tester.pumpAndSettle();
      expect(find.text('page-0-2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('释放', () {
    testWidgets('页面销毁后，跳转和语言事件不再创建子页', (tester) async {
      await mount(tester);
      await reveal(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final before = built.length;

      eventBus.fire(
        MSXMarketTabSelectEvent(firstTab: 'futures'),
        sticky: true,
      );
      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(built.length, before);
      expect(tester.takeException(), isNull);
    });

    testWidgets('切到别的市场再回来，自选页不会重建', (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      built.clear();
      sequence = 0;
      await tester.pumpWidget(host(_KeepAliveHost(child: page())));
      await reveal(tester);
      final before = List<String>.of(built);

      await tester.tap(find.text('其他市场'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('加密货币'));
      await tester.pumpAndSettle();

      expect(built, before);
      expect(find.text('page-${before.first}'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}

/// 外层市场切换。用来确认加密货币外壳切走后还留着，回来不会重建子页。
class _KeepAliveHost extends StatefulWidget {
  const _KeepAliveHost({required this.child});

  final Widget child;

  @override
  State<_KeepAliveHost> createState() => _KeepAliveHostState();
}

class _KeepAliveHostState extends State<_KeepAliveHost>
    with TickerProviderStateMixin {
  late final TabController _controller = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _controller,
          tabs: const [
            Tab(text: '加密货币'),
            Tab(text: '其他市场'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _controller,
            children: [
              widget.child,
              const Text('other-market'),
            ],
          ),
        ),
      ],
    );
  }
}
