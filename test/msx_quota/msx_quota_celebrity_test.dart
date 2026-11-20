import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_celebrity_controller.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  group('repository', () {
    test('requests the first page of two from the public celebrity path',
        () async {
      final captured = <String, dynamic>{};
      final repo = MSXQuotaCelebrityRepository(
        get: ({required String path, Map<String, dynamic>? queryParameters}) {
          captured['path'] = path;
          captured['query'] = queryParameters;
          return Future.value(_livePage);
        },
      );

      final items = await repo.fetchTop();

      expect(captured['path'], '/ex/spot/market/public/celebrity/list');
      // 列表只取 status=1 的名人，query 必须带上该参数。
      expect(
        captured['query'],
        {'pageSize': 2, 'pageIndex': 1, 'status': 1},
      );
      expect(items.map((item) => item.id), [28, 33]);
      expect(items.first.avatar, startsWith('https://'));
      expect(items.first.name, 'Buffett Holdings');
      expect(items.first.rate250d, Decimal.parse('64.13'));
      expect(items.last.name, isEmpty);
      expect(items.last.avatar, isEmpty);
      expect(items.last.rate250d, Decimal.zero);
    });

    test(
        'requests holdingChart with id and days=250 and reads date, change_rate',
        () async {
      final calls = <Map<String, dynamic>>[];
      final repo = MSXQuotaCelebrityRepository(
        get: ({required String path, Map<String, dynamic>? queryParameters}) {
          calls.add({'path': path, 'query': queryParameters});
          final id = queryParameters?['id'];
          return Future.value(id == 33 ? _emptyChart : _buffettChart);
        },
      );

      final buffett = await repo.fetchChart(id: 28);
      final empty = await repo.fetchChart(id: 33);

      expect(calls.map((call) => call['path']), [
        '/ex/spot/market/public/celebrity/holdingChart',
        '/ex/spot/market/public/celebrity/holdingChart',
      ]);
      expect(calls[0]['query'], {'id': 28, 'days': 250});
      expect(calls[1]['query'], {'id': 33, 'days': 250});
      expect(buffett.points.map((point) => point.date), ['2025-11', '2025-12']);
      expect(buffett.points.map((point) => point.changeRate), [
        Decimal.parse('63.0500'),
        Decimal.parse('64.1300'),
      ]);
      expect(empty.points, isEmpty);
    });

    test('keeps only two rows when the server returns more', () async {
      final repo = MSXQuotaCelebrityRepository(
        get: ({required String path, Map<String, dynamic>? queryParameters}) {
          return Future.value({
            'list': [
              {'id': 1, 'name': 'a', 'rate_250d': '1'},
              {'id': 2, 'name': 'b', 'rate_250d': '2'},
              {'id': 3, 'name': 'c', 'rate_250d': '3'},
            ],
          });
        },
      );

      expect((await repo.fetchTop()).map((item) => item.id), [1, 2]);
    });

    test('propagates request errors to the caller', () async {
      final repo = MSXQuotaCelebrityRepository(
        get: ({required String path, Map<String, dynamic>? queryParameters}) {
          return Future.error(StateError('network'));
        },
      );

      expect(repo.fetchTop(), throwsStateError);
    });
  });

  test('parses rows, skips invalid ids and keeps the first duplicate', () {
    final items = MSXQuotaCelebrity.parseList({
      'list': [
        {
          'id': '5',
          'avatar': ' https://a/b.png ',
          'name': ' A ',
          'rate_250d': '-3.5'
        },
        {'id': 5, 'name': 'duplicate'},
        {'id': 0, 'name': 'zero'},
        {'name': 'missing id'},
        {'id': 6, 'rate_250d': 'abc'},
        'not-a-row',
      ],
    });

    expect(items.map((item) => item.id), [5, 6]);
    expect(items.first.avatar, 'https://a/b.png');
    expect(items.first.name, 'A');
    expect(items.first.rate250d, Decimal.parse('-3.5'));
    expect(items.last.name, isEmpty);
    expect(items.last.rate250d, isNull);
    final chart = MSXQuotaCelebrityChart.parse({
      'change_rate': '64.1300',
      'points': [
        {'date': '2025-12', 'change_rate': '64.1300', 'profit_rate': '9'},
        {'date': '2025-11', 'period_date': 'ignored'},
        {'change_rate': 'nope', 'date': '2025-10'},
        'bad',
      ],
    });
    expect(chart.points.map((point) => point.date), ['2025-12']);
    expect(chart.points.single.changeRate, Decimal.parse('64.1300'));
    expect(MSXQuotaCelebrityChart.parse(null).points, isEmpty);
    expect(MSXQuotaCelebrityChart.parse({'points': null}).points, isEmpty);
    expect(
      () => MSXQuotaCelebrityChart.parse(['not-an-object']),
      throwsFormatException,
    );
    expect(MSXQuotaCelebrity.parseList(null), isEmpty);
    expect(MSXQuotaCelebrity.parseList({'list': null}), isEmpty);
    expect(
      () => MSXQuotaCelebrity.parseList(['not-an-object']),
      throwsFormatException,
    );
  });

  test('formats rate_250d as a signed percent with two decimals', () {
    expect(msxQuotaCelebrityRateText(Decimal.parse('64.13')), '+64.13%');
    expect(msxQuotaCelebrityRateText(Decimal.parse('218.755')), '+218.76%');
    expect(msxQuotaCelebrityRateText(Decimal.parse('-2.4')), '-2.40%');
    expect(msxQuotaCelebrityRateText(Decimal.zero), '0.00%');
    expect(msxQuotaCelebrityRateText(null), '--');
  });

  group('controller', () {
    test('loads items and clears loading', () async {
      final controller = MSXQuotaCelebrityController(
        source: _ListSource(_twoCelebrities),
      );
      expect(controller.loading, isTrue);

      await controller.reload();

      expect(controller.loading, isFalse);
      expect(controller.failed, isFalse);
      expect(controller.items.map((item) => item.name),
          ['Buffett Holdings', 'Soros Holdings']);
      controller.dispose();
    });

    test('marks failure and reports without leaking the error message',
        () async {
      final reports = <String>[];
      final controller = MSXQuotaCelebrityController(
        source: _ErrorSource(),
        onError: (message, _) => reports.add(message),
      );

      await controller.reload();

      expect(controller.failed, isTrue);
      expect(controller.loading, isFalse);
      expect(controller.items, isEmpty);
      expect(reports, ['名人持仓加载失败 type=StateError']);
      controller.dispose();
    });

    test('drops a slow older response when a newer reload finishes first',
        () async {
      final source = _GateSource();
      final controller = MSXQuotaCelebrityController(source: source);

      final first = controller.reload();
      final second = controller.reload();
      source.complete(1, [_celebrity(2, 'new')]);
      await second;
      source.complete(0, [_celebrity(1, 'old')]);
      await first;

      expect(controller.items.single.name, 'new');
      expect(source.chartIds, [2]);
      controller.dispose();
    });

    test('loads a curve for each celebrity and keeps the other if one fails',
        () async {
      final reports = <String>[];
      final requested = <int>[];
      final controller = MSXQuotaCelebrityController(
        source: _ChartSource(
          items: _twoCelebrities,
          charts: {28: MSXQuotaCelebrityChart.parse(_buffettChart)},
          failing: {31},
          requested: requested,
        ),
        onError: (message, _) => reports.add(message),
      );

      await controller.reload();

      expect(requested, [28, 31]);
      expect(controller.failed, isFalse);
      expect(controller.sparks[28], _buffettSpark);
      expect(controller.sparks[31], isEmpty);
      expect(reports, ['名人持仓曲线加载失败 id=31 type=StateError']);
      controller.dispose();
    });

    test('does not notify after dispose', () async {
      final source = _GateSource();
      final controller = MSXQuotaCelebrityController(source: source);
      var notified = 0;
      controller.addListener(() => notified++);

      final pending = controller.reload();
      final before = notified;
      controller.dispose();
      source.complete(0, _twoCelebrities);
      await pending;

      expect(notified, before);
    });
  });

  group('overview card', () {
    testWidgets('shows avatar, name and rate_250d from the api',
        (tester) async {
      await _pumpOverview(tester, _ListSource(_twoCelebrities));

      expect(find.text('名人持仓'), findsOneWidget);
      expect(find.text('Buffett Holdings'), findsOneWidget);
      expect(find.text('Soros Holdings'), findsOneWidget);
      expect(find.text('+64.13%'), findsOneWidget);
      expect(find.text('-2.40%'), findsOneWidget);
      expect(_textColor(tester, '+64.13%'), MSXColors.light().positive);
      expect(_textColor(tester, '-2.40%'), MSXColors.light().negative);
      // 有地址的卡片下载中显示骨架，没有地址的露出灰色圆，两边都不显示首字母。
      expect(find.text('B'), findsNothing);
      expect(find.text('S'), findsNothing);
      final image = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(image.imageUrl, 'https://example.com/buffett.png');
      final context = tester.element(find.byType(CachedNetworkImage));
      expect(
        image.placeholder!(context, image.imageUrl),
        isA<Skeletonizer>(),
      );
      final error =
          image.errorWidget!(context, image.imageUrl, StateError('load'));
      expect(error, isA<Container>());
      expect(
        ((error as Container).decoration! as BoxDecoration).shape,
        BoxShape.circle,
      );
      expect(_emptyAvatarCount(tester), 1);
    });

    testWidgets('draws each celebrity curve from date and change_rate',
        (tester) async {
      await _pumpOverview(
        tester,
        _ChartSource(
          items: _twoCelebrities,
          charts: {
            28: MSXQuotaCelebrityChart.parse(_buffettChart),
            31: MSXQuotaCelebrityChart.parse(_emptyChart),
          },
        ),
      );

      final lines = tester
          .widgetList<MSXSparklineChartView>(find.byType(MSXSparklineChartView))
          .where((chart) => chart.size == const Size(136, 44))
          .toList();
      expect(lines, hasLength(2));
      expect(lines[0].data, _buffettSpark);
      expect(lines[0].color, MSXColors.light().positive);
      expect(lines[0].flatWhenShort, isTrue);
      // 曲线没有点时仍占住走势图，改用三级色平线，不沿用涨跌色。
      expect(lines[1].data, isEmpty);
      expect(lines[1].color, MSXColors.light().textThird);
      expect(lines[1].flatWhenShort, isTrue);
      expect(lines[1].showEndDot, isTrue);
    });

    testWidgets('empty name and rate fall back to placeholders',
        (tester) async {
      await _pumpOverview(
        tester,
        _ListSource([
          const MSXQuotaCelebrity(id: 9, avatar: '', name: '', rate250d: null),
        ]),
      );

      expect(find.text('名人持仓'), findsOneWidget);
      // 名称和收益都显示 `--`，颜色按持平处理。
      expect(find.text('--'), findsNWidgets(2));
      expect(_textColor(tester, '--'), MSXColors.light().textFirst);
    });

    testWidgets('暗色骨条比卡片深一档', (tester) async {
      await _pumpOverview(tester, _GateSource(), dark: true);

      final bone = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(MSXQuotaCelebrityBone).first,
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (bone.decoration! as BoxDecoration).color,
        MSXJCBaseColor.gray14,
      );
    });

    testWidgets('keeps two placeholder cards while loading', (tester) async {
      final source = _GateSource();
      await _pumpOverview(tester, source);

      expect(find.text('名人持仓'), findsOneWidget);
      // 两张卡各有名称、收益、说明、走势图四条骨条。文案和灰圆都先不出现。
      expect(find.byType(MSXQuotaCelebrityBone), findsNWidgets(8));
      final bone = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(MSXQuotaCelebrityBone).first,
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = bone.decoration! as BoxDecoration;
      expect(decoration.color, MSXJCBaseColor.gray5);
      expect(decoration.borderRadius, BorderRadius.circular(4));
      expect(find.text('--'), findsNothing);
      expect(find.text('250日收益'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is MSXSparklineChartView &&
              widget.size == const Size(136, 44),
        ),
        findsNothing,
      );
      // 名单未到时两张头像都在闪，不出现灰色圆或首字母。
      expect(_shimmerAvatarCount(tester), 2);
      expect(_emptyAvatarCount(tester), 0);

      source.complete(0, _twoCelebrities);
      await tester.pump();
      await tester.pump();
      expect(find.text('Buffett Holdings'), findsOneWidget);
      expect(find.text('--'), findsNothing);
    });

    testWidgets('名单已到时只让还没返回的走势图继续骨架', (tester) async {
      final charts = Completer<void>();
      await _pumpOverview(
        tester,
        _HeldChartSource(items: _twoCelebrities, gate: charts),
      );

      expect(find.text('Buffett Holdings'), findsOneWidget);
      expect(find.text('+64.13%'), findsOneWidget);
      expect(find.text('250日收益'), findsNWidgets(2));
      expect(find.byType(MSXQuotaCelebrityBone), findsNWidgets(2));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is MSXSparklineChartView &&
              widget.size == const Size(136, 44),
        ),
        findsNothing,
      );

      charts.complete();
      await tester.pump();
      await tester.pump();

      expect(find.byType(MSXQuotaCelebrityBone), findsNothing);
      final lines = tester
          .widgetList<MSXSparklineChartView>(find.byType(MSXSparklineChartView))
          .where((chart) => chart.size == const Size(136, 44))
          .toList();
      expect(lines, hasLength(2));
      expect(lines.first.data, _buffettSpark);
    });

    testWidgets('keeps placeholder cards when the request fails',
        (tester) async {
      await _pumpOverview(tester, _ErrorSource());

      expect(find.text('名人持仓'), findsOneWidget);
      expect(find.text('--'), findsNWidgets(4));
      // 请求失败后没有图片可等，头像停在灰色圆，不再闪骨架。
      expect(_avatarSkeletons, findsNothing);
      expect(_emptyAvatarCount(tester), 2);
    });

    testWidgets('标题、箭头和列表按当前语言打开对应 H5', (tester) async {
      final previous = MSXAppInfoManager().appInfo;
      addTearDown(() => MSXAppInfoManager().appInfo = previous);
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      final opened = <String>[];
      await _pumpOverview(
        tester,
        _ListSource(_twoCelebrities),
        onOpenCelebrityPage: opened.add,
      );

      await tester.tap(find.text('名人持仓'));
      await tester.tap(find.byType(SvgPicture).first);
      await tester.tap(find.text('Buffett Holdings'));
      await tester.tap(find.byType(SvgPicture).at(1));
      await tester.tap(find.text('Soros Holdings'));
      await tester.tap(find.text('宏观数据'));

      expect(opened, [
        endsWith('/zh-CN/market/chance-list?hidNav=true'),
        endsWith('/zh-CN/market/chance-list?hidNav=true'),
        endsWith('/zh-CN/market/chance-details/28?hidNav=true'),
        endsWith('/zh-CN/market/chance-details/28?hidNav=true'),
        endsWith('/zh-CN/market/chance-details/31?hidNav=true'),
      ]);
      expect(opened.every((url) => url.startsWith('https://')), isTrue);

      opened.clear();
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      await tester.tap(find.text('Buffett Holdings'));
      expect(opened.single, endsWith('/en/market/chance-details/28?hidNav=true'));

      opened.clear();
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      await tester.tap(find.text('名人持仓'));
      expect(opened.single, endsWith('/zh-HK/market/chance-list?hidNav=true'));
    });

    testWidgets('没有名人 id 的占位卡不打开详情', (tester) async {
      final previous = MSXAppInfoManager().appInfo;
      addTearDown(() => MSXAppInfoManager().appInfo = previous);
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      final opened = <String>[];
      await _pumpOverview(
        tester,
        _GateSource(),
        onOpenCelebrityPage: opened.add,
      );

      // 骨架本身不接点击。点整张占位卡，确认没有 id 时不会打开详情。
      await tester.tap(_holdingCardFinder.first);
      expect(opened, isEmpty);

      await tester.tap(find.text('名人持仓'));
      expect(opened.single, endsWith('/zh-CN/market/chance-list?hidNav=true'));
    });

    test('详情路径把名人 id 拼在语言段后面', () {
      expect(msxQuotaCelebrityListH5Path, 'market/chance-list?hidNav=true');
      expect(msxQuotaCelebrityDetailH5Path(42), 'market/chance-details/42?hidNav=true');
    });

    testWidgets('切换 App 语言后重新请求名人持仓', (tester) async {
      final source = _CountingSource();
      await _pumpOverview(tester, source);
      expect(source.topCalls, 1);

      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();
      await tester.pump();

      expect(source.topCalls, 2);
    });

    testWidgets('hides the whole section when the api returns no rows',
        (tester) async {
      await _pumpOverview(tester, _ListSource(const []));

      expect(find.text('名人持仓'), findsNothing);
      expect(find.text('250日收益'), findsNothing);
      // 名人名单为空只收起持仓，宏观数据仍留在总览里。
      expect(find.text('宏观数据'), findsOneWidget);
      expect(find.text('美国CPI'), findsOneWidget);
    });
  });
}

Future<void> _pumpOverview(
  WidgetTester tester,
  MSXQuotaCelebritySource source, {
  bool dark = false,
  void Function(String url)? onOpenCelebrityPage,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: MSXQuotaOverviewSections(
              celebritySource: source,
              indexSource: _QuietIndexSource(),
              macroSource: const _EmptyMacroSource(),
              onOpenCelebrityPage: onOpenCelebrityPage,
            ),
          ),
        ),
      ),
    ),
  );
  // 第一帧挂本地化，第二帧触发首帧后的请求并刷出结果。
  await tester.pump();
  await tester.pump();
}

Color? _textColor(WidgetTester tester, String text) {
  return tester.widget<Text>(find.text(text).first).style?.color;
}

/// 名人持仓卡片：16 内边距、12 圆角。三大指数卡片内边距是 12。
final Finder _holdingCardFinder = find.byWidgetPredicate((widget) {
  if (widget is! Container) {
    return false;
  }
  final decoration = widget.decoration;
  return widget.padding == const EdgeInsets.all(16) &&
      decoration is BoxDecoration &&
      decoration.borderRadius == BorderRadius.circular(12);
});

/// Skeletonizer 工厂返回私有子类，不能用 byType 精确匹配。
final Finder _avatarSkeletons =
    find.byWidgetPredicate((widget) => widget is Skeletonizer);

/// 圆形头像外面还包着骨架，说明这张头像正在等名单。
int _shimmerAvatarCount(WidgetTester tester) {
  var count = 0;
  for (final element in find.byType(Container).evaluate()) {
    final widget = element.widget as Container;
    final decoration = widget.decoration;
    if (decoration is! BoxDecoration || decoration.shape != BoxShape.circle) {
      continue;
    }
    final ancestorTypes = <String>[];
    element.visitAncestorElements((ancestor) {
      ancestorTypes.add(ancestor.widget.runtimeType.toString());
      return true;
    });
    if (ancestorTypes.contains('_MSXQuotaHoldingAvatar') &&
        ancestorTypes.any((type) => type.contains('Skeletonizer'))) {
      count++;
    }
  }
  return count;
}

/// 没有背景图、也没在闪骨架的圆形容器，就是没有头像时的灰色圆。
int _emptyAvatarCount(WidgetTester tester) {
  var count = 0;
  for (final element in find.byType(Container).evaluate()) {
    final widget = element.widget as Container;
    final decoration = widget.decoration;
    if (decoration is! BoxDecoration ||
        decoration.shape != BoxShape.circle ||
        decoration.image != null) {
      continue;
    }
    final ancestorTypes = <String>[];
    element.visitAncestorElements((ancestor) {
      ancestorTypes.add(ancestor.widget.runtimeType.toString());
      return true;
    });
    final shimmer = ancestorTypes.any((type) => type.contains('Skeletonizer'));
    final isAvatar = ancestorTypes.contains('_MSXQuotaHoldingAvatar');
    if (isAvatar && !shimmer) {
      count++;
    }
  }
  return count;
}

MSXQuotaCelebrity _celebrity(int id, String name) {
  return MSXQuotaCelebrity(
    id: id,
    avatar: '',
    name: name,
    rate250d: Decimal.one,
  );
}

final List<MSXQuotaCelebrity> _twoCelebrities = [
  MSXQuotaCelebrity(
    id: 28,
    avatar: 'https://example.com/buffett.png',
    name: 'Buffett Holdings',
    rate250d: Decimal.parse('64.13'),
  ),
  MSXQuotaCelebrity(
    id: 31,
    avatar: '',
    name: 'Soros Holdings',
    rate250d: Decimal.parse('-2.4'),
  ),
];

class _EmptyMacroSource implements MSXQuotaMacroSource {
  const _EmptyMacroSource();

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse(const {});
  }
}

class _QuietIndexSource implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    return MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': [
        {
          'symbol': 'I:DJI',
          'name': 'Index Dow',
          'price': 1,
          'openPrice': 0,
          'changeValue': 0,
          'changePercent': 1,
          'updatedAt': 1,
          'trend': [
            {'timestamp': 1, 'value': 1},
            {'timestamp': 2, 'value': 2},
          ],
        },
        {
          'symbol': 'I:COMP',
          'name': 'Index Nasdaq',
          'price': 2,
          'openPrice': 0,
          'changeValue': 0,
          'changePercent': 2,
          'updatedAt': 1,
          'trend': [
            {'timestamp': 1, 'value': 1},
            {'timestamp': 2, 'value': 2},
          ],
        },
        {
          'symbol': 'I:SPX',
          'name': 'Index SPX',
          'price': 3,
          'openPrice': 0,
          'changeValue': 0,
          'changePercent': 3,
          'updatedAt': 1,
          'trend': [
            {'timestamp': 1, 'value': 1},
            {'timestamp': 2, 'value': 2},
          ],
        },
      ],
    });
  }
}

/// 统计名单请求次数，用于验证语言切换后是否重新请求。
class _CountingSource implements MSXQuotaCelebritySource {
  int topCalls = 0;

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    topCalls++;
    return const [];
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _ListSource implements MSXQuotaCelebritySource {
  _ListSource(this.items);

  final List<MSXQuotaCelebrity> items;

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async => items;

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _ErrorSource implements MSXQuotaCelebritySource {
  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    throw StateError('secret-token-should-not-leak');
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    throw StateError('unused');
  }
}

/// 名单立即返回，两条曲线一起等到 [gate] 完成。
class _HeldChartSource implements MSXQuotaCelebritySource {
  _HeldChartSource({required this.items, required this.gate});

  final List<MSXQuotaCelebrity> items;
  final Completer<void> gate;

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async => items;

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    await gate.future;
    if (id == 28) {
      return MSXQuotaCelebrityChart.parse(_buffettChart);
    }
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _ChartSource implements MSXQuotaCelebritySource {
  _ChartSource({
    required this.items,
    required this.charts,
    this.failing = const {},
    List<int>? requested,
  }) : requested = requested ?? <int>[];

  final List<MSXQuotaCelebrity> items;
  final Map<int, MSXQuotaCelebrityChart> charts;
  final Set<int> failing;
  final List<int> requested;

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async => items;

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    requested.add(id);
    if (failing.contains(id)) {
      throw StateError('secret-should-not-leak');
    }
    return charts[id] ?? const MSXQuotaCelebrityChart(points: []);
  }
}

/// 名单请求挂起，曲线请求立即返回空数据。
class _GateSource implements MSXQuotaCelebritySource {
  final List<Completer<List<MSXQuotaCelebrity>>> _pending = [];
  final List<int> chartIds = [];

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() {
    final completer = Completer<List<MSXQuotaCelebrity>>();
    _pending.add(completer);
    return completer.future;
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    chartIds.add(id);
    return const MSXQuotaCelebrityChart(points: []);
  }

  void complete(int index, List<MSXQuotaCelebrity> items) {
    _pending[index].complete(items);
  }
}

/// 接口前两条的真实结构，第二条名称和头像都为空。
const Map<String, dynamic> _livePage = {
  'list': [
    {
      'id': 28,
      'celebrity_code': 'buffet',
      'avatar':
          'https://aws-msx-assets.s3.ap-southeast-1.amazonaws.com/uploads/icon/2026-06-22/9769d1d4-53d2-436b-aa4e-2fabae1d1909.png',
      'name': 'Buffett Holdings',
      'rate_250d': '64.13',
      'rate_1y': '24.94',
      'stock_count': 6,
    },
    {
      'id': 33,
      'celebrity_code': 'T_CR_1784513601163',
      'avatar': '',
      'name': '',
      'rate_250d': '0',
      'rate_1y': '0',
      'stock_count': 0,
    },
  ],
  'count': 7,
  'pageIndex': 1,
  'pageSize': 2,
};

/// demo 环境 holdingChart?id=28&days=250。只使用 date 和 change_rate。
const Map<String, dynamic> _buffettChart = {
  'change_rate': '64.1300',
  'period_days': 250,
  'points': [
    {'date': '2025-11', 'change_rate': '63.0500', 'profit_rate': '9'},
    {'date': '2025-12', 'change_rate': '64.1300'},
  ],
};

final List<double> _buffettSpark = [
  Decimal.parse('63.0500').toDouble(),
  Decimal.parse('64.1300').toDouble(),
];

/// demo 环境 holdingChart?id=33&days=250，没有点。
const Map<String, dynamic> _emptyChart = {
  'change_rate': '0.0000',
  'period_days': 250,
  'points': <Map<String, dynamic>>[],
};
