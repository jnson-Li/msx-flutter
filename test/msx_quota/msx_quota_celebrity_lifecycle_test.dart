import 'dart:async';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  test('名人持仓两个公开接口都不带登录参数', () async {
    final calls = <Map<String, dynamic>>[];
    final repo = MSXQuotaCelebrityRepository(
      get: ({required String path, Map<String, dynamic>? queryParameters}) {
        calls.add({'path': path, 'query': queryParameters});
        if (path == msxQuotaCelebrityChartPath) {
          return Future.value({'points': <dynamic>[]});
        }
        return Future.value({
          'list': [
            {'id': 1, 'name': 'a', 'rate_250d': '1'},
          ],
        });
      },
    );

    await repo.fetchTop();
    await repo.fetchChart(id: 1);

    expect(calls[0]['path'], contains('/public/celebrity/list'));
    expect(calls[1]['path'], contains('/public/celebrity/holdingChart'));
    for (final call in calls) {
      final query = call['query'] as Map<String, dynamic>;
      expect(query.keys, isNot(contains('token')));
      expect(query.keys, isNot(contains('userId')));
    }
  });

  testWidgets('页面销毁后取消语言订阅，再切换语言或登录态不再请求', (tester) async {
    final previousBus = eventBus;
    eventBus = MSXEventBus();
    addTearDown(() => eventBus = previousBus);
    final source = _CountingSource();
    await _pump(tester, source);
    expect(source.topCalls, 1);
    expect(eventBus.publishSubject.hasListener, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(eventBus.publishSubject.hasListener, isFalse);
    eventBus.fire(MSXLanChangeNotify());
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pump();

    expect(source.topCalls, 1);
    expect(source.chartCalls, 0);
  });

  testWidgets('登录和退出不触发名人持仓刷新', (tester) async {
    final source = _CountingSource(
      items: [
        const MSXQuotaCelebrity(
          id: 7,
          avatar: '',
          name: 'Held',
          rate250d: null,
        ),
      ],
    );
    await _pump(tester, source);
    expect(find.text('Held'), findsOneWidget);
    final calls = source.topCalls;

    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true, toLoginPage: true));
    await tester.pump();
    await tester.pump();

    expect(source.topCalls, calls);
    expect(find.text('Held'), findsOneWidget);
  });

  testWidgets('再次刷新时名单已到、曲线未到，走势图回到骨架', (tester) async {
    final source = _SecondChartHeld();
    await _pump(tester, source);
    expect(find.text('+1.00%'), findsOneWidget);
    expect(_celebrityLines(tester), hasLength(1));

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();

    expect(find.text('Ada'), findsOneWidget);
    expect(find.byType(MSXQuotaCelebrityBone), findsOneWidget);
    expect(_celebrityLines(tester), isEmpty);

    source.release.complete();
    await tester.pump();
    await tester.pump();
    expect(_celebrityLines(tester).single.data, [1, 2]);
  });

  testWidgets('头像加载成功后画进圆形背景', (tester) async {
    await _pump(
      tester,
      _CountingSource(
        items: [
          const MSXQuotaCelebrity(
            id: 3,
            avatar: 'https://example.com/a.png',
            name: 'Ada',
            rate250d: null,
          ),
        ],
      ),
    );
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    final context = tester.element(find.byType(CachedNetworkImage));
    final built = image.imageBuilder!(
      context,
      MemoryImage(Uint8List.fromList(const [0])),
    );

    expect(built, isA<Container>());
    final decoration = (built as Container).decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.image, isNotNull);
    expect(decoration.image!.fit, BoxFit.cover);
  });
}

List<MSXSparklineChartView> _celebrityLines(WidgetTester tester) {
  return tester
      .widgetList<MSXSparklineChartView>(find.byType(MSXSparklineChartView))
      .where((chart) => chart.size == const Size(136, 44))
      .toList();
}

class _CountingSource implements MSXQuotaCelebritySource {
  _CountingSource({this.items = const []});

  final List<MSXQuotaCelebrity> items;
  int topCalls = 0;
  int chartCalls = 0;

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    topCalls++;
    return items;
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    chartCalls++;
    return const MSXQuotaCelebrityChart(points: []);
  }
}

/// 第一次曲线立即返回，语言切换触发的第二次曲线挂起。
class _SecondChartHeld implements MSXQuotaCelebritySource {
  int tops = 0;
  final Completer<void> release = Completer<void>();

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    tops++;
    return [
      MSXQuotaCelebrity(
        id: 3,
        avatar: '',
        name: 'Ada',
        rate250d: Decimal.one,
      ),
    ];
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    if (tops > 1) {
      await release.future;
    }
    return MSXQuotaCelebrityChart.parse({
      'points': [
        {'date': '2025-01', 'change_rate': '1'},
        {'date': '2025-02', 'change_rate': '2'},
      ],
    });
  }
}

class _QuietIndex implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    return MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': const <Map<String, dynamic>>[],
    });
  }
}

class _EmptyMacro implements MSXQuotaMacroSource {
  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse(const {});
  }
}

Future<void> _pump(
  WidgetTester tester,
  MSXQuotaCelebritySource source,
) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: MSXQuotaOverviewSections(
              celebritySource: source,
              indexSource: _QuietIndex(),
              macroSource: _EmptyMacro(),
              onOpenCelebrityPage: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}
