import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    await initializeDateFormatting('zh_CN');
    await initializeDateFormatting('en');
    // 日历行会加载 RWA 币种表，默认测试不走真实网络。
    MSXQuotaRwaCurrencyDirectory.instance = MSXQuotaRwaCurrencyDirectory(
      fetch: () async => const {},
      sharedCurrencies: () => null,
    );
  });

  test('多于 5 条只露出前 5 条，范围不含发布时间', () {
    final slice = msxQuotaDividendSlice(
      events: _sampleEvents,
      scope: MSXQuotaEarningsScope.all,
      limit: msxQuotaDividendPreviewLimit,
    );

    expect(
      slice.visible.map((event) => event.symbol),
      ['WAL', 'CLF', 'STLD', 'FITB', 'WRB'],
    );
    expect(slice.total, 8);
    expect(slice.hasMore, isTrue);

    final favorites = msxQuotaDividendSlice(
      events: _sampleEvents,
      scope: MSXQuotaEarningsScope.favorite,
      limit: msxQuotaDividendPreviewLimit,
    );
    expect(favorites.total, 4);
    expect(favorites.hasMore, isFalse);
    expect(
      favorites.visible.map((event) => event.symbol),
      ['WAL', 'STLD', 'WRB', 'ZION'],
    );
  });

  test('day request sends the selected date and scope', () async {
    final captured = <Map<String, dynamic>>[];
    final repo = MSXQuotaDividendRepository(
      get: ({required String path, Map<String, dynamic>? queryParameters}) {
        captured.add({'path': path, 'query': queryParameters});
        return Future.value({
          'list': [
            {
              'symbol': 'wal_usdt',
              'displayName': 'WAL',
              'name': '西部联盟银行',
              'regularDividendPerShare': 1.02,
              'specialDividendPerShare': 0.15,
              'currency': 'USD',
              'watched': true,
              'holding': null,
            },
            {'displayName': ' ', 'name': ' '},
            {
              'name': 'ONLY',
              'watched': false,
            },
            {
              'symbol': 'aapl_usdt',
              'displayName': 'AAPL',
              'name': '',
              'specialDividendPerShare': 0,
              'currency': '',
            },
            {
              'regularDividendPerShare': 'not-a-number',
            },
          ],
        });
      },
    );

    final items = await repo.fetchDay(
      day: DateTime(2026, 1, 5),
      scope: MSXQuotaEarningsScope.favorite,
    );

    expect(captured.single['path'], msxQuotaDividendDayPath);
    expect(captured.single['query'], {
      'startTime': '2026-01-05',
      'scope': 'WATCH',
    });
    expect(items, hasLength(3));
    expect(items.first.symbol, 'WAL');
    expect(items.first.pair, 'wal_usdt');
    expect(items.first.spotSymbol, 'wal_usdt');
    expect(items.first.company, '西部联盟银行');
    expect(items.first.regularDividendPerShare, '1.02');
    expect(items.first.specialDividendPerShare, '0.15');
    expect(items.first.currencyLabel, 'USD');
    expect(items.first.showWatched, isTrue);
    expect(items.first.showHolding, isFalse);
    expect(items[1].symbol, 'ONLY');
    expect(items[1].company, isNull);
    expect(items[1].regularDividendPerShare, isNull);
    expect(items[1].specialDividendPerShare, isNull);
    expect(items[1].showWatched, isFalse);
    expect(items[1].showHolding, isFalse);
    expect(items.last.symbol, 'AAPL');
    expect(items.last.pair, 'aapl_usdt');
    expect(items.last.nameLabel, '-');
    expect(items.last.regularDividendPerShare, isNull);
    expect(items.last.specialDividendPerShare, '0');
    expect(items.last.currencyLabel, '-');
  });

  test('没有现金金额时不生成派息说明，交易对优先用于跳转', () {
    const missing = MSXQuotaDividendEvent(displayName: 'EOG', name: 'EOG');
    const blank = MSXQuotaDividendEvent(
      displayName: 'EOG',
      name: 'EOG',
      regularDividendPerShare: '  ',
      currency: ' ',
    );
    const paired = MSXQuotaDividendEvent(
      displayName: 'AAPL',
      name: '苹果',
      pair: 'aapl_usdt',
    );

    expect(missing.regularDividendPerShare, isNull);
    expect(missing.spotSymbol, 'eog_usdt');
    expect(blank.currencyLabel, '-');
    expect(paired.spotSymbol, 'aapl_usdt');
    expect(paired.symbol, 'AAPL');
  });

  testWidgets('分红日历只有范围筛选，列表不展示盘前盘后盘中', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        const MSXQuotaDividendCalendarPage(
          events: _sampleEvents,
          isLoggedIn: _loggedIn,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaDividendCalendarPage.scopeKey),
        matching: find.text('范围'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('msx_quota_earnings_release')), findsNothing);
    expect(find.text('发布时间'), findsNothing);
    expect(find.text('盘前'), findsNothing);
    expect(find.text('盘中'), findsNothing);
    expect(find.text('盘后'), findsNothing);
    expect(find.text('时间待定'), findsNothing);
    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('西部联盟银行'), findsOneWidget);
    final wal = find.byKey(MSXQuotaDividendDayList.eventKey('WAL'));
    final walLogo = tester.getRect(
      find.descendant(of: wal, matching: find.byType(MSXQuotaCoinIcon)),
    );
    final walSymbol = tester.getRect(
      find.descendant(of: wal, matching: find.text('WAL')),
    );
    final walRow = tester.getRect(wal);
    final walCalendar = tester.getRect(
      find.descendant(
        of: wal,
        matching: find.byKey(MSXQuotaDividendDayList.calendarAddKey('WAL')),
      ),
    );
    expect(walLogo.top, closeTo(walSymbol.top, 1));
    expect(walSymbol.left - walLogo.right, closeTo(10, 0.5));
    expect(walLogo.size, const Size(32, 32));
    expect(walCalendar.center.dy, closeTo(walRow.center.dy, 1));
    expect(find.text('普通分红  每股 1.02 USD'), findsOneWidget);
    expect(find.text('特别分红  每股 0.5 USD'), findsOneWidget);
    expect(find.text('普通分红  每股 -- USD'), findsNothing);
    expect(find.text('自选'), findsWidgets);
    final colors = MSXColors.light();
    _expectDividendTag(
      tester,
      '自选',
      background: colors.bgGray,
      foreground: colors.textFirst,
    );
    _expectDividendTag(
      tester,
      '持仓',
      background: colors.bgBrand,
      foreground: colors.textBrand,
    );
    expect(find.textContaining('营收'), findsNothing);
    expect(find.text('WTFC'), findsNothing);
    expect(find.text('查看全部（8）'), findsOneWidget);

    await tester
        .ensureVisible(find.byKey(MSXQuotaDividendCalendarPage.scopeKey));
    await tester.tap(find.byKey(MSXQuotaDividendCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    expect(find.text('范围'), findsNWidgets(2));
    expect(find.byKey(MSXPopupFilter.itemKey('preMarket')), findsNothing);
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pumpAndSettle();

    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('CLF'), findsNothing);
    expect(find.text('查看全部（8）'), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);

    await tester.tap(find.byKey(MSXQuotaEarningsClearButton.buttonKey));
    await tester.pumpAndSettle();
    expect(find.text('CLF'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
  });

  testWidgets('未登录不展示范围，空列表显示分红空态', (tester) async {
    await tester.pumpWidget(
      _host(
        MSXQuotaDividendCalendarPage(
          events: const [],
          now: () => DateTime(2026, 11, 4, 12),
          isLoggedIn: _loggedOut,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);
    expect(find.text('11/4 星期三'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(MSXQuotaEarningsDayList.dayKey)).dy,
      lessThan(
        tester.getTopLeft(find.byKey(MSXQuotaDividendListFeedback.emptyKey)).dy,
      ),
    );
    expect(find.text('当日暂无派息安排'), findsOneWidget);
    expect(find.text('可以切换日期继续查看'), findsOneWidget);
    expect(find.byKey(MSXEmpty.buttonKey), findsNothing);
    expect(
      tester.getSize(find.byKey(MSXQuotaDividendListFeedback.emptyKey)).height,
      240,
    );
  });

  testWidgets('查看更多进入详情并展示全部，详情也没有发布时间', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        const MSXQuotaDividendCalendarPage(
          events: _sampleEvents,
          isLoggedIn: _loggedIn,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(MSXQuotaDividendDayList.viewMoreKey));
    await tester.tap(find.byKey(MSXQuotaDividendDayList.viewMoreKey));
    await tester.pumpAndSettle();

    expect(find.text('日历详情'), findsOneWidget);
    expect(find.text('WTFC'), findsOneWidget);
    expect(find.text('锡安银行'), findsOneWidget);
    expect(find.text('发布时间'), findsNothing);
    expect(find.text('盘前'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(MSXQuotaDividendDetailPage),
        matching: find.byKey(MSXQuotaDividendDayList.viewMoreKey),
      ),
      findsNothing,
    );
    expect(
      tester
          .getRect(
            find.descendant(
              of: find.byType(MSXQuotaDividendDetailPage),
              matching: find.byKey(MSXQuotaEarningsDayList.dayKey),
            ),
          )
          .left,
      16,
    );
  });

  testWidgets('点击日历图标写入全天分红，标题不写成财报', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final drafts = <MSXQuotaEarningsCalendarDraft>[];
    await tester.pumpWidget(
      _host(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          isLoggedIn: _loggedOut,
          addToCalendar: (draft) async {
            drafts.add(draft);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(MSXQuotaDividendDayList.calendarAddKey('AAPL')),
    );
    await tester
        .tap(find.byKey(MSXQuotaDividendDayList.calendarAddKey('AAPL')));
    await tester.pumpAndSettle();

    expect(drafts, hasLength(1));
    expect(drafts.single.title, 'AAPL 派息');
    expect(drafts.single.allDay, isTrue);
    expect(drafts.single.start, DateTime(2026, 11, 2));
    expect(find.text('AAPL'), findsOneWidget);
  });

  testWidgets('按选中日期和范围请求派息，缺省标签不展示', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <Map<String, String>>[];
    final first = Completer<List<MSXQuotaDividendEvent>>();
    final later = Completer<List<MSXQuotaDividendEvent>>();
    var count = 0;
    final source = _ScriptedDividendSource((day, scope) {
      calls.add({
        'startTime': msxQuotaEarningsStartTime(day),
        'scope': scope.requestValue,
      });
      count += 1;
      return count == 1 ? first.future : later.future;
    });

    await tester.pumpWidget(
      _host(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 10, 19, 12),
          source: source,
          isLoggedIn: _loggedIn,
        ),
      ),
    );
    await tester.pump();

    expect(calls, [
      {'startTime': '2026-10-19', 'scope': 'ALL'},
    ]);
    expect(find.byKey(const Key('msx_quota_earnings_release')), findsNothing);

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 10, 20))));
    await tester.pump();
    expect(calls.last['startTime'], '2026-10-20');

    first.complete([
      const MSXQuotaDividendEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    later.complete(const [
      MSXQuotaDividendEvent(
        displayName: 'WAL',
        name: '西部联盟银行',
        regularDividendPerShare: '1.02',
        specialDividendPerShare: '0.15',
        currency: 'USD',
      ),
      MSXQuotaDividendEvent(
        displayName: 'AAPL',
        name: '',
        specialDividendPerShare: '0.25',
        currency: 'HKD',
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('OLD'), findsNothing);
    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('西部联盟银行'), findsOneWidget);
    expect(find.text('-'), findsOneWidget);
    expect(find.text('普通分红  每股 1.02 USD'), findsOneWidget);
    expect(find.text('特别分红  每股 0.15 USD'), findsOneWidget);
    expect(find.text('特别分红  每股 0.25 HKD'), findsOneWidget);
    expect(find.text('自选'), findsNothing);
    expect(find.text('持仓'), findsNothing);
    expect(find.textContaining('营收'), findsNothing);

    await tester.tap(find.byKey(MSXQuotaDividendCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pump();

    expect(calls.last['scope'], 'WATCH');
    expect(calls.last['startTime'], '2026-10-20');
    expect(calls.last.containsKey('session'), isFalse);
  });

  testWidgets('加载失败后可重试，空结果展示派息空态', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var calls = 0;
    final source = _ScriptedDividendSource((day, scope) {
      calls += 1;
      if (calls == 1) {
        return Future<List<MSXQuotaDividendEvent>>.error(StateError('offline'));
      }
      return Future.value(const []);
    });

    await tester.pumpWidget(
      _host(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: _loggedOut,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('数据加载失败'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsDayList.dayKey), findsNothing);
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(
      tester.getSize(find.byKey(MSXQuotaDividendListFeedback.failedKey)).height,
      260,
    );

    await tester.tap(find.byKey(MSXEmpty.buttonKey));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('11/2 星期一'), findsOneWidget);
    expect(find.text('当日暂无派息安排'), findsOneWidget);
    expect(find.byKey(MSXEmpty.buttonKey), findsNothing);
  });

  testWidgets('切换语言后派息日历和详情都换成新语言的公司名', (tester) async {
    var calls = 0;
    final source = _ScriptedDividendSource((day, scope) {
      calls += 1;
      return Future.value([
        MSXQuotaDividendEvent(
          displayName: 'WAL',
          name: calls == 1 ? '西部联盟银行' : 'Western Alliance',
        ),
      ]);
    });

    await tester.pumpWidget(
      _host(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 10, 19, 12),
          source: source,
          isLoggedIn: _loggedIn,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(calls, 1);
    expect(find.text('西部联盟银行'), findsOneWidget);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('Western Alliance'), findsOneWidget);
    expect(find.text('西部联盟银行'), findsNothing);

    await tester.pumpWidget(
      _host(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 10, 19),
          events: const [
            MSXQuotaDividendEvent(displayName: 'WAL', name: '西部联盟银行'),
          ],
          scope: MSXQuotaEarningsScope.all,
          source: source,
          isLoggedIn: _loggedIn,
        ),
      ),
    );
    await tester.pump();

    expect(calls, 2);
    expect(find.text('西部联盟银行'), findsOneWidget);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();

    expect(calls, 3);
    expect(find.text('Western Alliance'), findsOneWidget);
    expect(find.text('西部联盟银行'), findsNothing);
  });
}

const List<MSXQuotaDividendEvent> _sampleEvents = [
  MSXQuotaDividendEvent(
    displayName: 'WAL',
    name: '西部联盟银行',
    pair: 'wal_usdt',
    watched: true,
    regularDividendPerShare: '1.02',
    currency: 'USD',
  ),
  MSXQuotaDividendEvent(
    displayName: 'CLF',
    name: '克利夫兰克里夫斯',
    holding: true,
    specialDividendPerShare: '0.5',
    currency: 'USD',
  ),
  MSXQuotaDividendEvent(
    displayName: 'STLD',
    name: '钢铁动力',
    watched: true,
    holding: true,
  ),
  MSXQuotaDividendEvent(displayName: 'FITB', name: '五三银行'),
  MSXQuotaDividendEvent(
    displayName: 'WRB',
    name: '伯克利保险',
    watched: true,
  ),
  MSXQuotaDividendEvent(
    displayName: 'CCK',
    name: '皇冠控股',
    holding: true,
  ),
  MSXQuotaDividendEvent(
    displayName: 'ZION',
    name: '锡安银行',
    watched: true,
    holding: true,
  ),
  MSXQuotaDividendEvent(displayName: 'WTFC', name: '赢信金融'),
];

bool _loggedOut() => false;

class _ScriptedDividendSource implements MSXQuotaDividendSource {
  _ScriptedDividendSource(this._onFetch);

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

bool _loggedIn() => true;

void _expectDividendTag(
  WidgetTester tester,
  String label, {
  required Color background,
  required Color foreground,
}) {
  final textFinder = find.text(label).first;
  final box = find
      .ancestor(
        of: textFinder,
        matching: find.byWidgetPredicate((widget) {
          final decoration = widget is Container ? widget.decoration : null;
          return decoration is BoxDecoration && decoration.color != null;
        }),
      )
      .first;
  final decoration =
      tester.widget<Container>(box).decoration! as BoxDecoration;
  final text = tester.widget<Text>(textFinder);
  expect(tester.getSize(box).height, 16);
  expect(decoration.color, background);
  expect(decoration.borderRadius, BorderRadius.circular(2));
  expect(text.style?.color, foreground);
  expect(text.style?.fontSize, 10);
  expect(text.style?.fontWeight, FontWeight.w400);
}

Widget _host(Widget child) {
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
