import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('派息详情改范围带上日期，清除后回到 ALL', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <Map<String, String>>[];
    final source = _DividendSource((day, scope) {
      calls.add({
        'startTime': msxQuotaEarningsStartTime(day),
        'scope': scope.requestValue,
      });
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });

    await tester.pumpWidget(_page(source));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('发布时间'), findsNothing);

    await _pick(tester, 'favorite');
    expect(calls, [
      {'startTime': '2026-10-19', 'scope': 'WATCH'},
    ]);
    expect(find.text('WAL'), findsNothing);
    expect(find.text('AAPL'), findsOneWidget);
    expect(_chipText(tester), '自选');

    await _pick(tester, 'holding');
    expect(calls.last, {'startTime': '2026-10-19', 'scope': 'POSITION'});
    expect(_chipText(tester), '持仓');

    await tester.tap(find.byKey(MSXQuotaEarningsClearButton.buttonKey));
    await tester.pump();
    await tester.pump();
    expect(calls.last, {'startTime': '2026-10-19', 'scope': 'ALL'});
    expect(_chipText(tester), '范围');
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);
    expect(calls.every((call) => !call.containsKey('session')), isTrue);
  });

  testWidgets('派息详情改范围失败后可重试，空结果不保留旧列表', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <String>[];
    final source = _DividendSource((day, scope) {
      calls.add(scope.requestValue);
      if (calls.length == 1) {
        return Future<List<MSXQuotaDividendEvent>>.error(StateError('offline'));
      }
      return Future.value(const []);
    });

    await tester.pumpWidget(_page(source));
    await tester.pumpAndSettle();
    expect(find.text('WAL'), findsOneWidget);
    expect(calls, isEmpty);

    await _pick(tester, 'favorite');
    expect(calls, ['WATCH']);
    expect(find.text('WAL'), findsNothing);
    expect(find.text('数据加载失败'), findsOneWidget);
    expect(find.text('请检查网络后重试'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsDayList.dayKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);
    expect(
      tester.getSize(find.byKey(MSXQuotaDividendListFeedback.failedKey)).height,
      260,
    );

    await tester.tap(find.byKey(MSXEmpty.buttonKey));
    await tester.pump();
    await tester.pump();

    expect(calls, ['WATCH', 'WATCH']);
    expect(find.text('10/19 星期一'), findsOneWidget);
    expect(find.text('当日暂无派息安排'), findsOneWidget);
    expect(find.text('WAL'), findsNothing);
    expect(find.text('AAPL'), findsNothing);
    expect(find.byKey(MSXEmpty.buttonKey), findsNothing);
    expect(_chipText(tester), '自选');
    expect(find.text('发布时间'), findsNothing);
  });
}

Widget _page(MSXQuotaDividendSource source) {
  return earningsTestHost(
    MSXQuotaDividendDetailPage(
      day: DateTime(2026, 10, 19),
      events: const [
        MSXQuotaDividendEvent(displayName: 'WAL', name: '西部联盟银行'),
      ],
      scope: MSXQuotaEarningsScope.all,
      source: source,
      isLoggedIn: () => true,
    ),
  );
}

Future<void> _pick(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(MSXPopupFilter.itemKey(id)));
  await tester.pump();
  await tester.pump();
}

String _chipText(WidgetTester tester) {
  return tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey),
          matching: find.byType(Text),
        ),
      )
      .data!;
}

class _DividendSource implements MSXQuotaDividendSource {
  _DividendSource(this._onFetch);

  final Future<List<MSXQuotaDividendEvent>> Function(
    DateTime day,
    MSXQuotaEarningsScope scope,
  ) _onFetch;

  @override
  Future<List<MSXQuotaDividendEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
  }) {
    return _onFetch(day, scope);
  }
}
