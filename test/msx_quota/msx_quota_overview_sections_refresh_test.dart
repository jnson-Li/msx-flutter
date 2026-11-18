import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_hot_rank_scroll.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  testWidgets('登录和退出不刷新三个模块，切换语言只刷新指数和名人持仓', (tester) async {
    final index = _SwitchingIndex();
    final celebrity = _SwitchingCelebrity();
    final macro = _CountingMacro();
    await _pump(tester, index: index, celebrity: celebrity, macro: macro);

    expect(find.text('Dow'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('+5%'), findsOneWidget);
    expect(index.calls, 1);
    expect(celebrity.topCalls, 1);
    expect(macro.calls, 1);

    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pump();
    await tester.pump();

    expect(index.calls, 1);
    expect(celebrity.topCalls, 1);
    expect(macro.calls, 1);
    expect(find.text('Dow'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();

    expect(index.calls, 2);
    expect(celebrity.topCalls, 2);
    expect(macro.calls, 1);
    expect(find.text('道指'), findsOneWidget);
    expect(find.text('艾达'), findsOneWidget);
    expect(find.text('Dow'), findsNothing);
    expect(find.text('+5%'), findsOneWidget);
  });

  testWidgets('页面销毁后两个语言订阅都取消，不再刷新指数和名人持仓', (tester) async {
    final previousBus = eventBus;
    eventBus = MSXEventBus();
    addTearDown(() => eventBus = previousBus);
    final index = _SwitchingIndex();
    final celebrity = _SwitchingCelebrity();
    final macro = _CountingMacro();
    await _pump(tester, index: index, celebrity: celebrity, macro: macro);
    expect(eventBus.publishSubject.hasListener, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(eventBus.publishSubject.hasListener, isFalse);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();

    expect(index.calls, 1);
    expect(celebrity.topCalls, 1);
    expect(macro.calls, 1);
  });

  testWidgets('列表下拉刷新不重新请求总览的三个模块', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    final refreshController = RefreshController();
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      tester.view.reset();
      refreshController.dispose();
    });
    final index = _SwitchingIndex();
    final celebrity = _SwitchingCelebrity();
    final macro = _CountingMacro();
    var refreshes = 0;

    try {
      await tester.pumpWidget(
        _app(
          MSXQuotaHotRankScroll(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: MSXQuotaOverviewSections(
                    indexSource: index,
                    celebritySource: celebrity,
                    macroSource: macro,
                  ),
                ),
              ];
            },
            body: SmartRefresher(
              controller: refreshController,
              enablePullDown: true,
              onRefresh: () async {
                refreshes++;
                refreshController.refreshCompleted();
              },
              child: ListView.builder(
                itemExtent: 60,
                itemCount: 30,
                itemBuilder: (context, index) => Text('row-$index'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(index.calls, 1);
      expect(celebrity.topCalls, 1);
      expect(macro.calls, 1);

      final overviewHeight =
          tester.getSize(find.byType(MSXQuotaOverviewSections)).height;
      await tester.drag(find.text('row-0'), Offset(0, -(overviewHeight + 40)));
      await tester.pump();
      await tester.drag(find.text('row-0'), const Offset(0, 280));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(refreshes, 1);
      expect(index.calls, 1);
      expect(celebrity.topCalls, 1);
      expect(macro.calls, 1);
      expect(find.text('Dow'), findsNothing);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required MSXQuotaIndexSource index,
  required MSXQuotaCelebritySource celebrity,
  required MSXQuotaMacroSource macro,
}) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _app(
      SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          indexSource: index,
          celebritySource: celebrity,
          macroSource: macro,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Widget _app(Widget child) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

class _SwitchingIndex implements MSXQuotaIndexSource {
  int calls = 0;

  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    calls++;
    final name = calls == 1 ? 'Dow' : '道指';
    return MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': [
        {'symbol': 'I:DJI', 'name': name, 'price': 10, 'trend': []},
      ],
    });
  }
}

class _SwitchingCelebrity implements MSXQuotaCelebritySource {
  int topCalls = 0;

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    topCalls++;
    return [
      MSXQuotaCelebrity(
        id: 3,
        avatar: '',
        name: topCalls == 1 ? 'Ada' : '艾达',
        rate250d: null,
      ),
    ];
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _CountingMacro implements MSXQuotaMacroSource {
  int calls = 0;

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    calls++;
    return MSXQuotaMacroGroup.parse({
      'cpi': [
        {'date': '2024-06', 'previous_amout': 3.2, 'forecast_amout': 3.1},
      ],
    });
  }
}
