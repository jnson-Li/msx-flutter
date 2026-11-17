import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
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

  testWidgets('切换宏观指标后销毁页面，不抛异常', (tester) async {
    await _pump(tester, _RetailSource());
    await tester.tap(find.text('美国零售销售'));
    await tester.pump();
    expect(find.text('零售销售环比'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('切换语言、登录和退出都不重新请求宏观数据', (tester) async {
    final source = _CountingMacro();
    await _pump(tester, source);
    expect(source.calls, 1);
    expect(find.text('暂无数据'), findsOneWidget);

    eventBus.fire(MSXLanChangeNotify());
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pump();
    await tester.pump();

    expect(source.calls, 1);
    expect(find.text('暂无数据'), findsOneWidget);
  });

  testWidgets('只有一个日期时横轴文字居中', (tester) async {
    await _pump(tester, _OnePointSource());

    final fitted = tester.widget<FittedBox>(
      find
          .ancestor(of: find.text('2024'), matching: find.byType(FittedBox))
          .first,
    );
    expect(fitted.alignment, Alignment.center);
  });

  testWidgets('按住曲线左侧弹窗在右上，右侧弹窗在左上，取消手势后消失', (tester) async {
    await _pump(tester, _RetailSource());
    await tester.ensureVisible(find.text('美国零售销售'));
    await tester.tap(find.text('美国零售销售'));
    await tester.pump();

    final first = tester.getTopLeft(find.text('2016'));
    final last = tester.getTopRight(find.text('2026'));
    final y = first.dy - 60;

    final gesture = await tester.startGesture(Offset(first.dx + 1, y));
    await tester.pump();
    expect(find.text('2016-07'), findsOneWidget);
    expect(_tipAlign(tester, '2016-07'), Alignment.topRight);

    await gesture.moveTo(Offset(last.dx - 1, y));
    await tester.pump();
    expect(find.text('2026-09'), findsOneWidget);
    expect(_tipAlign(tester, '2026-09'), Alignment.topLeft);

    await gesture.cancel();
    await tester.pump();
    expect(find.text('2026-09'), findsNothing);
    expect(find.text('2016-07'), findsNothing);
  });
}

AlignmentGeometry _tipAlign(WidgetTester tester, String date) {
  return tester
      .widget<Align>(
        find.ancestor(of: find.text(date), matching: find.byType(Align)).first,
      )
      .alignment;
}

Future<void> _pump(WidgetTester tester, MSXQuotaMacroSource source) async {
  tester.view.physicalSize = const Size(390, 1400);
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
              celebritySource: _EmptyCelebrity(),
              indexSource: _EmptyIndex(),
              macroSource: source,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

class _CountingMacro implements MSXQuotaMacroSource {
  int calls = 0;

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    calls++;
    return MSXQuotaMacroGroup.parse(const {});
  }
}

class _OnePointSource implements MSXQuotaMacroSource {
  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse({
      'cpi': [
        {'date': '2024-06', 'previous_amout': 3.2, 'forecast_amout': 3.1},
      ],
    });
  }
}

class _RetailSource implements MSXQuotaMacroSource {
  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse({
      'us_retail_sales': [
        {'date': '2016-07', 'retail_sales': 449789000000, 'mom': -0.1},
        {'date': '2021-01', 'retail_sales': 500000000000, 'mom': 1.11},
        {'date': '2026-09', 'retail_sales': 745021000000, 'mom': 0.77},
      ],
    });
  }
}

class _EmptyCelebrity implements MSXQuotaCelebritySource {
  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async => const [];

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _EmptyIndex implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    return MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': const <Map<String, dynamic>>[],
    });
  }
}
