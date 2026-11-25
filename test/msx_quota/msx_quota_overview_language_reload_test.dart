import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'support/msx_quota_earnings_test_support.dart';

/// 总览三个模块在失败和切换语言后的恢复：
/// 名人和指数会重新请求，宏观数据目前不会。

class _People implements MSXQuotaCelebritySource {
  int calls = 0;

  /// 前几次请求失败，之后返回一位名人。
  int failCount = 0;

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    calls++;
    if (calls <= failCount) {
      throw StateError('celebrity');
    }
    return MSXQuotaCelebrity.parseList({
      'list': [
        {'id': 1, 'avatar': '', 'name': 'Recovered', 'rate_250d': '1'},
      ],
    });
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _Indexes implements MSXQuotaIndexSource {
  int calls = 0;

  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    calls++;
    return const MSXQuotaIndexOverview(range: '1d', quotes: []);
  }
}

class _Macro implements MSXQuotaMacroSource {
  int calls = 0;
  bool fail = false;

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    calls++;
    if (fail) {
      throw StateError('macro');
    }
    return MSXQuotaMacroGroup.parse(const {});
  }
}

void main() {
  setUpEarningsTests();

  Future<void> mount(
    WidgetTester tester, {
    required _People people,
    required _Indexes indexes,
    required _Macro macro,
  }) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(earningsTestHost(SingleChildScrollView(
      child: MSXQuotaOverviewSections(
        celebritySource: people,
        indexSource: indexes,
        macroSource: macro,
      ),
    )));
    await tester.pump();
    await tester.pump();
  }

  Future<void> changeLanguage(WidgetTester tester) async {
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();
  }

  testWidgets('切换语言会重新请求名人和指数，不重新请求宏观', (tester) async {
    final people = _People();
    final indexes = _Indexes();
    final macro = _Macro();
    await mount(tester, people: people, indexes: indexes, macro: macro);
    expect(people.calls, 1);
    expect(indexes.calls, 1);
    expect(macro.calls, 1);

    await changeLanguage(tester);

    expect(people.calls, 2);
    expect(indexes.calls, 2);
    expect(macro.calls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('名人持仓失败后，切换语言会再请求并展示新数据', (tester) async {
    final people = _People()..failCount = 1;
    await mount(
      tester,
      people: people,
      indexes: _Indexes(),
      macro: _Macro(),
    );
    expect(find.text('Recovered'), findsNothing);

    await changeLanguage(tester);

    expect(people.calls, 2);
    expect(find.text('Recovered'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('宏观数据失败后，切换语言不会重试，仍显示暂无数据', (tester) async {
    final macro = _Macro()..fail = true;
    await mount(
      tester,
      people: _People(),
      indexes: _Indexes(),
      macro: macro,
    );
    expect(find.text('暂无数据'), findsOneWidget);
    expect(macro.calls, 1);

    await changeLanguage(tester);

    expect(macro.calls, 1);
    expect(find.text('暂无数据'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('页面销毁后切换语言不再请求', (tester) async {
    final people = _People();
    final indexes = _Indexes();
    final macro = _Macro();
    await mount(tester, people: people, indexes: indexes, macro: macro);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();

    expect(people.calls, 1);
    expect(indexes.calls, 1);
    expect(macro.calls, 1);
  });
}
