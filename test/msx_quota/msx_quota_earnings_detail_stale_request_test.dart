import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('财报详情后返回的旧筛选结果不能盖住新结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = Completer<List<MSXQuotaEarningsEvent>>();
    final second = Completer<List<MSXQuotaEarningsEvent>>();
    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add('${scope.requestValue}/${release.requestValue}');
      return calls.length == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(_page(source));
    await tester.pump();
    await _pick(tester, MSXQuotaEarningsFilterBar.defaultScopeKey, 'favorite');
    await _pickFast(
      tester,
      MSXQuotaEarningsFilterBar.defaultScopeKey,
      'holding',
    );
    expect(calls, ['WATCH/ALL', 'POSITION/ALL']);
    expect(find.text('WAL'), findsNothing);

    first.complete(const [
      MSXQuotaEarningsEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    await tester.pump();
    expect(find.text('OLD'), findsNothing);
    expect(find.byKey(MSXQuotaEarningsSkeleton.skeletonKey), findsOneWidget);

    second.complete(const [
      MSXQuotaEarningsEvent(displayName: 'NEW', name: '新数据'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);
    expect(find.text('数据加载失败'), findsNothing);
  });

  testWidgets('财报详情旧请求失败或成功都不能改写更新的结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = Completer<List<MSXQuotaEarningsEvent>>();
    final second = Completer<List<MSXQuotaEarningsEvent>>();
    var calls = 0;
    final source = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      return calls == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(_page(source));
    await tester.pump();
    await _pick(
        tester, MSXQuotaEarningsFilterBar.defaultReleaseKey, 'preMarket');
    await _pickFast(
      tester,
      MSXQuotaEarningsFilterBar.defaultReleaseKey,
      'regular',
    );

    second.complete(const [
      MSXQuotaEarningsEvent(displayName: 'NEW', name: '新数据'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);

    first.completeError(StateError('offline'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('数据加载失败'), findsNothing);

    final older = Completer<List<MSXQuotaEarningsEvent>>();
    final newer = Completer<List<MSXQuotaEarningsEvent>>();
    calls = 0;
    final next = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      return calls == 1 ? older.future : newer.future;
    });
    await tester.pumpWidget(_page(next));
    await tester.pump();
    await _pick(tester, MSXQuotaEarningsFilterBar.defaultScopeKey, 'favorite');
    await _pickFast(
      tester,
      MSXQuotaEarningsFilterBar.defaultScopeKey,
      'holding',
    );
    newer.completeError(StateError('offline'));
    await tester.pump();
    expect(find.text('数据加载失败'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsDayList.dayKey), findsNothing);

    older.complete(const [
      MSXQuotaEarningsEvent(displayName: 'STALE', name: '过期'),
    ]);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('STALE'), findsNothing);
    expect(find.text('数据加载失败'), findsOneWidget);
    expect(find.byKey(MSXEmpty.buttonKey), findsOneWidget);
  });

  testWidgets('财报详情语言重拉后，旧筛选结果不能盖住新语言结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = Completer<List<MSXQuotaEarningsEvent>>();
    final second = Completer<List<MSXQuotaEarningsEvent>>();
    var calls = 0;
    final source = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      return calls == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(_page(source));
    await tester.pump();
    await _pick(tester, MSXQuotaEarningsFilterBar.defaultScopeKey, 'favorite');
    expect(calls, 1);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    expect(calls, 2);

    first.complete(const [
      MSXQuotaEarningsEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    await tester.pump();
    expect(find.text('OLD'), findsNothing);

    second.complete(const [
      MSXQuotaEarningsEvent(displayName: 'NEW', name: '新数据'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);
  });
}

Widget _page(MSXQuotaEarningsSource source) {
  return earningsTestHost(
    MSXQuotaEarningsDetailPage(
      day: DateTime(2026, 11, 2),
      events: const [
        MSXQuotaEarningsEvent(displayName: 'WAL', name: '西部联盟银行'),
      ],
      scope: MSXQuotaEarningsScope.all,
      release: MSXQuotaEarningsRelease.all,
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
