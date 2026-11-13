import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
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

  testWidgets('派息详情后返回的旧范围结果不能盖住新结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = Completer<List<MSXQuotaDividendEvent>>();
    final second = Completer<List<MSXQuotaDividendEvent>>();
    final calls = <String>[];
    final source = _DividendSource((day, scope) {
      calls.add('${msxQuotaEarningsStartTime(day)}/${scope.requestValue}');
      return calls.length == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(_page(source));
    await tester.pump();
    await _pick(tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'favorite');
    await _pickFast(
        tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'holding');
    expect(calls, ['2026-11-02/WATCH', '2026-11-02/POSITION']);
    expect(find.text('WAL'), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    first.complete(const [
      MSXQuotaDividendEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    await tester.pump();
    expect(find.text('OLD'), findsNothing);
    expect(find.byKey(MSXQuotaEarningsSkeleton.skeletonKey), findsOneWidget);

    second.complete(const [
      MSXQuotaDividendEvent(displayName: 'NEW', name: '新数据'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);
    expect(find.text('数据加载失败'), findsNothing);
    expect(find.text('发布时间'), findsNothing);
  });

  testWidgets('派息详情旧请求失败或成功都不能改写更新的结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = Completer<List<MSXQuotaDividendEvent>>();
    final second = Completer<List<MSXQuotaDividendEvent>>();
    var calls = 0;
    final source = _DividendSource((day, scope) {
      calls += 1;
      return calls == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(_page(source));
    await tester.pump();
    await _pick(tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'favorite');
    await _pickFast(
        tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'holding');

    second.complete(const [
      MSXQuotaDividendEvent(displayName: 'NEW', name: '新数据'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);

    first.completeError(StateError('offline'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('数据加载失败'), findsNothing);

    final older = Completer<List<MSXQuotaDividendEvent>>();
    final newer = Completer<List<MSXQuotaDividendEvent>>();
    calls = 0;
    final next = _DividendSource((day, scope) {
      calls += 1;
      return calls == 1 ? older.future : newer.future;
    });
    await tester.pumpWidget(_page(next));
    await tester.pump();
    await _pick(tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'favorite');
    await tester.tap(find.byKey(MSXQuotaEarningsClearButton.buttonKey));
    await tester.pump();
    expect(calls, 2);

    newer.completeError(StateError('offline'));
    await tester.pump();
    expect(find.text('数据加载失败'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsDayList.dayKey), findsNothing);

    older.complete(const [
      MSXQuotaDividendEvent(displayName: 'STALE', name: '过期'),
    ]);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('STALE'), findsNothing);
    expect(find.text('数据加载失败'), findsOneWidget);
    expect(find.byKey(MSXEmpty.buttonKey), findsOneWidget);
    expect(find.text('发布时间'), findsNothing);
  });

  testWidgets('派息详情语言重拉后，旧范围结果不能盖住新语言结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = Completer<List<MSXQuotaDividendEvent>>();
    final second = Completer<List<MSXQuotaDividendEvent>>();
    var calls = 0;
    final source = _DividendSource((day, scope) {
      calls += 1;
      return calls == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(_page(source));
    await tester.pump();
    await _pick(tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'favorite');
    expect(calls, 1);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    expect(calls, 2);

    first.complete(const [
      MSXQuotaDividendEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    await tester.pump();
    expect(find.text('OLD'), findsNothing);

    second.complete(const [
      MSXQuotaDividendEvent(displayName: 'NEW', name: '新数据'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);
    expect(find.text('发布时间'), findsNothing);
  });
}

Widget _page(MSXQuotaDividendSource source) {
  return earningsTestHost(
    MSXQuotaDividendDetailPage(
      day: DateTime(2026, 11, 2),
      events: const [
        MSXQuotaDividendEvent(displayName: 'WAL', name: '西部联盟银行'),
      ],
      scope: MSXQuotaEarningsScope.all,
      source: source,
      isLoggedIn: () => true,
    ),
  );
}

Future<void> _pick(WidgetTester tester, Key key, String id) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(MSXPopupFilter.itemKey(id)));
  await tester.pump();
}

Future<void> _pickFast(WidgetTester tester, Key key, String id) async {
  await tester.tap(find.byKey(key));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.byKey(MSXPopupFilter.itemKey(id)));
  await tester.pump();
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
