import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('财报详情销毁后忽略在途筛选、失败和语言事件', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = Completer<List<MSXQuotaEarningsEvent>>();
    var calls = 0;
    final source = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      return first.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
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
      ),
    );
    await tester.pump();
    expect(calls, 0);

    await _pick(tester, MSXQuotaEarningsFilterBar.defaultScopeKey, 'favorite');
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();
    expect(calls, 1);

    first.complete(const [
      MSXQuotaEarningsEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('OLD'), findsNothing);
    expect(find.text('WAL'), findsNothing);
    expect(find.text('数据加载失败'), findsNothing);
  });

  testWidgets('派息详情销毁后忽略在途筛选、失败和语言事件', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = Completer<List<MSXQuotaDividendEvent>>();
    var calls = 0;
    final source = _DividendSource((day, scope) {
      calls += 1;
      return first.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'WAL', name: '西部联盟银行'),
          ],
          scope: MSXQuotaEarningsScope.all,
          source: source,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    expect(calls, 0);
    expect(find.text('发布时间'), findsNothing);

    await _pick(tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'holding');
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();
    expect(calls, 1);

    first.completeError(StateError('offline'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('数据加载失败'), findsNothing);
  });

  testWidgets('财报详情语言重拉尚未返回时销毁，新旧结果都丢弃', (tester) async {
    final first = Completer<List<MSXQuotaEarningsEvent>>();
    final second = Completer<List<MSXQuotaEarningsEvent>>();
    var calls = 0;
    final source = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      return calls == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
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
      ),
    );
    await tester.pump();
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    expect(calls, 1);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    expect(calls, 2);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    first.complete(const [
      MSXQuotaEarningsEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    second.complete(const [
      MSXQuotaEarningsEvent(displayName: 'NEW', name: '新数据'),
    ]);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('OLD'), findsNothing);
    expect(find.text('NEW'), findsNothing);
  });

  testWidgets('派息详情语言重拉尚未返回时销毁，新旧结果都丢弃', (tester) async {
    final first = Completer<List<MSXQuotaDividendEvent>>();
    final second = Completer<List<MSXQuotaDividendEvent>>();
    var calls = 0;
    final source = _DividendSource((day, scope) {
      calls += 1;
      return calls == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'WAL', name: '西部联盟银行'),
          ],
          scope: MSXQuotaEarningsScope.all,
          source: source,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    expect(calls, 2);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    first.completeError(StateError('offline'));
    second.complete(const [
      MSXQuotaDividendEvent(displayName: 'NEW', name: '新数据'),
    ]);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('NEW'), findsNothing);
    expect(find.text('数据加载失败'), findsNothing);
  });
}

Future<void> _pick(WidgetTester tester, Key key, String id) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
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
