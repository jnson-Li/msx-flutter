import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_phone_calendar.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';
import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  test('多于 5 条只露出前 5 条并保留总数', () {
    final slice = msxQuotaEarningsSlice(
      events: msxQuotaEarningsPreview,
      scope: MSXQuotaEarningsScope.all,
      release: MSXQuotaEarningsRelease.all,
      limit: msxQuotaEarningsPreviewLimit,
    );

    expect(
      slice.visible.map((event) => event.symbol),
      ['WAL', 'CLF', 'STLD', 'FITB', 'WRB'],
    );
    expect(slice.total, 8);
    expect(slice.hasMore, isTrue);

    final favorites = msxQuotaEarningsSlice(
      events: msxQuotaEarningsPreview,
      scope: MSXQuotaEarningsScope.favorite,
      release: MSXQuotaEarningsRelease.all,
      limit: msxQuotaEarningsPreviewLimit,
    );
    expect(favorites.total, 4);
    expect(favorites.hasMore, isFalse);
    expect(
      favorites.visible.map((event) => event.symbol),
      ['WAL', 'STLD', 'WRB', 'ZION'],
    );
  });

  test('day request sends the selected date and filters', () async {
    final captured = <Map<String, dynamic>>[];
    final repo = MSXQuotaEarningsRepository(
      get: ({required String path, Map<String, dynamic>? queryParameters}) {
        captured.add({'path': path, 'query': queryParameters});
        return Future.value({
          'list': [
            {
              'displayName': 'WAL',
              'name': '西部联盟银行',
              'session': 'PRE_MARKET',
              'watched': true,
              'holding': null,
              'predictedRevenue': 9.87,
              'actualRevenue': null,
            },
            {'displayName': ' ', 'name': ' '},
            {
              'name': 'ONLY',
              'session': null,
              'watched': false,
              'holding': null,
            },
          ],
        });
      },
    );

    final items = await repo.fetchDay(
      day: DateTime(2026, 1, 5),
      scope: MSXQuotaEarningsScope.favorite,
      release: MSXQuotaEarningsRelease.preMarket,
    );

    expect(captured.single['path'], msxQuotaEarningsDayPath);
    expect(captured.single['query'], {
      'startTime': '2026-01-05',
      'scope': 'WATCH',
      'session': 'PRE_MARKET',
    });
    expect(items, hasLength(2));
    expect(items.first.symbol, 'WAL');
    expect(items.first.company, '西部联盟银行');
    expect(items.first.session, MSXQuotaEarningsSession.preMarket);
    expect(items.first.showWatched, isTrue);
    expect(items.first.showHolding, isFalse);
    expect(items.first.predictedRevenue, '9.87');
    expect(items.first.actualRevenue, isNull);
    expect(items.last.symbol, 'ONLY');
    expect(items.last.company, isNull);
    expect(items.last.session, isNull);
    expect(items.last.showWatched, isFalse);
    expect(items.last.showHolding, isFalse);
  });

  test('营收按概况金额缩写，没有数值时显示 -', () async {
    final zh = await Lt.load(const Locale('zh', 'CN'));
    final en = await Lt.load(const Locale('en'));
    const apple = MSXQuotaEarningsEvent(
      displayName: 'AAPL',
      name: '苹果',
      predictedRevenue: '113350453600.0',
    );

    expect(msxQuotaEarningsAmountText('14590000000', chinese: true), '145.9亿');
    expect(
      msxQuotaEarningsAmountText('5030000000000', chinese: true),
      '5.03万亿',
    );
    expect(
      msxQuotaEarningsAmountText(
        '46003000',
        chinese: true,
        simplifiedChinese: false,
      ),
      '4,600.3萬',
    );
    expect(
      msxQuotaEarningsAmountText(
        '370000000',
        chinese: true,
        simplifiedChinese: false,
      ),
      '3.7億',
    );
    expect(
      msxQuotaEarningsAmountText(
        '5030000000000',
        chinese: true,
        simplifiedChinese: false,
      ),
      '5.03萬億',
    );
    expect(
      msxQuotaEarningsAmountText('113350453600.0', chinese: true),
      '1,133.5亿',
    );
    expect(msxQuotaEarningsAmountText(null, chinese: true), '-');
    expect(msxQuotaEarningsAmountText('', chinese: true), '-');
    expect(msxQuotaEarningsAmountText('0', chinese: true), '-');
    expect(msxQuotaEarningsAmountText('0.0', chinese: true), '-');
    expect(msxQuotaEarningsAmountText('9.87亿', chinese: true), '9.87亿');
    expect(
      msxQuotaEarningsAmountText('113350453600.0', chinese: false),
      '113.3B',
    );
    expect(
      msxQuotaEarningsAmountText('5030000000000', chinese: false),
      '5.03T',
    );
    expect(
      msxQuotaEarningsRevenueText(zh, apple, chinese: true),
      zh.quota_earnings_revenue('1,133.5亿', '-'),
    );
    expect(
      msxQuotaEarningsRevenueText(en, apple, chinese: false),
      en.quota_earnings_revenue('113.3B', '-'),
    );
  });

  testWidgets('未登录不展示范围和发布时间，退出后两个请求参数都改回 ALL', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var loggedIn = false;
    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add('${scope.requestValue}/${release.requestValue}');
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget page() {
      return MSXQuotaEarningsCalendarPage(
        now: () => DateTime(2026, 11, 2, 12),
        source: source,
        isLoggedIn: () => loggedIn,
      );
    }

    await tester.pumpWidget(earningsTestHost(page()));
    await tester.pumpAndSettle();

    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
    expect(calls, ['ALL/ALL']);

    loggedIn = true;
    await tester.pumpWidget(earningsTestHost(page()));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsOneWidget);

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pumpAndSettle();
    expect(calls.last, 'WATCH/ALL');

    // 登录后选了盘前，再退出登录：筛选框消失，请求回到 ALL/ALL。
    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('preMarket')));
    await tester.pumpAndSettle();
    expect(calls.last, 'WATCH/PRE_MARKET');

    loggedIn = false;
    await tester.pumpWidget(earningsTestHost(page()));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
    expect(calls.last, 'ALL/ALL');
  });

  test('财报代码换成对应的 RWA 现货交易对', () {
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL'), 'aapl_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL.M'), 'aapl_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('aapl_usdt'), 'aapl_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL/USDT'), 'aapl_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('AAPL-USDT'), 'aapl_usdt');
    expect(msxQuotaEarningsRwaSpotSymbol('苹果'), isNull);
    expect(msxQuotaEarningsRwaSpotSymbol(''), isNull);
  });

  testWidgets('点击财报进入对应 RWA 现货 K 线', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const MSXQuotaEarningsCalendarPage(
            events: [
              MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
              MSXQuotaEarningsEvent(displayName: '苹果公司', name: '苹果公司'),
            ],
          ),
        ),
        GoRoute(
          path: MSXRouterManifest.kLineMainPath,
          builder: (context, state) => Text(
            '${state.queryParams['marketType']}:${state.queryParams['symbol']}',
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXQuotaEarningsDayList.eventKey('苹果公司')));
    await tester.pumpAndSettle();
    expect(find.text('苹果公司'), findsOneWidget);
    expect(find.text('11:aapl_usdt'), findsNothing);

    await tester.tap(find.byKey(MSXQuotaEarningsDayList.eventKey('AAPL')));
    await tester.pumpAndSettle();
    expect(
      find.text('${MSXKlineMarketType.stock.value}:aapl_usdt'),
      findsOneWidget,
    );
  });

  test('财报日历事项按北京时间写入，时间待定是全天', () async {
    final zh = await Lt.load(const Locale('zh', 'CN'));
    const apple = MSXQuotaEarningsEvent(
      displayName: 'AAPL',
      name: '苹果',
      session: MSXQuotaEarningsSession.afterHours,
      predictedRevenue: '1亿',
    );
    final winter = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 11, 2),
      event: apple,
    );
    expect(winter.title, 'AAPL 财报');
    expect(winter.description, isNull);
    expect(winter.allDay, isFalse);
    expect(
        winter.start.isAtSameMomentAs(DateTime.utc(2026, 11, 1, 21)), isTrue);
    expect(winter.end.isAtSameMomentAs(DateTime.utc(2026, 11, 1, 22)), isTrue);

    final preMarket = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 11, 2),
      event: const MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.preMarket,
      ),
    );
    expect(
        preMarket.start.isAtSameMomentAs(DateTime.utc(2026, 11, 2, 9)), isTrue);
    expect(
        preMarket.end.isAtSameMomentAs(DateTime.utc(2026, 11, 2, 10)), isTrue);

    final regular = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 11, 2),
      event: const MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.regular,
      ),
    );
    expect(
        regular.start.isAtSameMomentAs(DateTime.utc(2026, 11, 2, 15)), isTrue);
    expect(regular.end.isAtSameMomentAs(DateTime.utc(2026, 11, 2, 21)), isTrue);

    final summer = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 7, 15),
      event: apple,
    );
    expect(
      summer.start.isAtSameMomentAs(DateTime.utc(2026, 7, 14, 21)),
      isTrue,
    );
    expect(summer.end.isAtSameMomentAs(DateTime.utc(2026, 7, 14, 22)), isTrue);

    final pending = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 11, 2, 15, 30),
      event: const MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.pending,
      ),
    );
    expect(pending.allDay, isTrue);
    expect(pending.start, DateTime(2026, 11, 2));
    expect(pending.end, DateTime(2026, 11, 3));
    expect(pending.description, isNull);

    final phone = msxQuotaEarningsPhoneCalendarEvent(winter);
    expect(phone.title, winter.title);
    expect(phone.description, winter.description);
    expect(phone.startDate, winter.start);
    expect(phone.endDate, winter.end);
    expect(phone.allDay, isFalse);
  });

  test('拒绝日历权限时不打开系统日历', () async {
    final draft = earningsCalendarDraft();
    var saved = false;
    final opened = await msxQuotaEarningsAddToPhoneCalendar(
      draft,
      requestAccess: () async => false,
      addEvent: (event) async {
        saved = true;
        return true;
      },
    );
    expect(opened, isFalse);
    expect(saved, isFalse);
  });

  test('同意日历权限后才打开系统日历', () async {
    final draft = earningsCalendarDraft();
    String? title;
    final opened = await msxQuotaEarningsAddToPhoneCalendar(
      draft,
      requestAccess: () async => true,
      addEvent: (event) async {
        title = event.title;
        return true;
      },
    );
    expect(opened, isTrue);
    expect(title, 'AAPL 财报');
  });

  testWidgets('点击日历图标写入手机日历，不进入 K 线', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final drafts = <MSXQuotaEarningsCalendarDraft>[];
    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          events: const [
            MSXQuotaEarningsEvent(
              displayName: 'AAPL',
              name: '苹果',
              session: MSXQuotaEarningsSession.afterHours,
            ),
          ],
          addToCalendar: (draft) async {
            drafts.add(draft);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(MSXQuotaEarningsDayList.calendarAddKey('AAPL')),
    );
    await tester.pumpAndSettle();

    expect(drafts, hasLength(1));
    expect(drafts.single.title, 'AAPL 财报');
    expect(drafts.single.allDay, isFalse);
    expect(
      drafts.single.start.isAtSameMomentAs(DateTime.utc(2026, 11, 1, 21)),
      isTrue,
    );
    expect(find.text('AAPL'), findsOneWidget);
  });

  testWidgets('财报列表把原始营收显示成概况同款缩写', (tester) async {
    await tester.pumpWidget(
      earningsTestHost(
        const MSXQuotaEarningsCalendarPage(
          events: [
            MSXQuotaEarningsEvent(
              displayName: 'AAPL',
              name: '苹果',
              predictedRevenue: '113350453600.0',
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = Lt.of(tester.element(find.text('AAPL')));
    expect(
      find.text(l10n.quota_earnings_revenue('1,133.5亿', '-')),
      findsOneWidget,
    );
  });

  testWidgets('繁体中文营收单位使用萬和億', (tester) async {
    await tester.pumpWidget(
      earningsTestHost(
        const MSXQuotaEarningsCalendarPage(
          events: [
            MSXQuotaEarningsEvent(
              displayName: 'ASTS',
              name: 'AST SpaceMobile',
              predictedRevenue: '46003000',
              actualRevenue: '370000000',
            ),
            MSXQuotaEarningsEvent(
              displayName: 'CEVA',
              name: 'CEVA Inc',
              predictedRevenue: '32709000',
              actualRevenue: '29063000',
            ),
          ],
        ),
        locale: const Locale('zh', 'TW'),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = Lt.of(tester.element(find.text('ASTS')));
    expect(
      find.text(l10n.quota_earnings_revenue('4,600.3萬', '3.7億')),
      findsOneWidget,
    );
    expect(
      find.text(l10n.quota_earnings_revenue('3,270.9萬', '2,906.3萬')),
      findsOneWidget,
    );
    expect(find.textContaining('万'), findsNothing);
    expect(find.textContaining('亿'), findsNothing);
  });

  testWidgets('财报和分红共用按钮沿用已有 reset 文案', (tester) async {
    // 财报、派息的列表和详情共用这个按钮。文案改走已有 reset，各语言不再显示旧的清除翻译。
    const locales = <Locale>[
      Locale('zh', 'CN'),
      Locale('zh', 'TW'),
      Locale('en'),
      Locale('es'),
      Locale('ja'),
      Locale('ko'),
      Locale('id'),
      Locale('ms'),
      Locale('th'),
      Locale('tr'),
      Locale('vi'),
    ];
    for (final locale in locales) {
      await tester.pumpWidget(
        earningsTestHost(
          MSXQuotaEarningsClearButton(onPressed: () {}),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();

      final l10n = Lt.of(
        tester.element(find.byType(MSXQuotaEarningsClearButton)),
      );
      expect(find.text(l10n.reset), findsOneWidget, reason: '$locale');
      expect(
        find.text(l10n.quota_earnings_clear),
        findsNothing,
        reason: '$locale',
      );
    }
  });

  testWidgets('长语言选中发布时间后筛选行不溢出', (tester) async {
    await initializeDateFormatting('tr');
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      earningsTestHost(
        const MSXQuotaEarningsCalendarPage(
          events: [],
          isLoggedIn: earningsLoggedIn,
        ),
        locale: const Locale('tr'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('regular')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final clear = tester.getRect(
      find.byKey(MSXQuotaEarningsClearButton.buttonKey),
    );
    final release = tester.getRect(
      find.byKey(MSXQuotaEarningsCalendarPage.releaseKey),
    );
    expect(clear.right, closeTo(390 - 16, 1));
    expect(clear.left, greaterThanOrEqualTo(16));
    expect(release.right, lessThan(clear.left));
    expect(release.left, greaterThan(16));
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsCalendarPage.releaseKey),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data == 'Normal Çalışma Saatleri' &&
              widget.overflow == TextOverflow.ellipsis,
        ),
      ),
      findsOneWidget,
    );
  });
}
