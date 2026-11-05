import 'dart:async';

import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';
import 'package:msx/msx_quota/msx_quota_earnings_phone_calendar.dart';
import 'package:msx/msx_quota/msx_quota_dividend_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';
import 'package:skeletonizer/skeletonizer.dart';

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

  testWidgets('美股行情挂上财报日历和分红日历', (tester) async {
    await tester.pumpWidget(
      _host(
        const MSXUsStockQuotaPage(
          celebritySource: _IdleCelebritySource(),
          indexSource: _IdleIndexSource(),
          macroSource: _IdleMacroSource(),
        ),
      ),
    );
    // 只刷一帧。总览的自选和名人持仓请求都留在下一帧，这里只看 Tab 挂载关系。
    await tester.pump();

    final section = tester.widget<ExtendedTabBarView>(
      find.byWidgetPredicate((widget) {
        return widget is ExtendedTabBarView &&
            widget.children
                .any((child) => child is MSXQuotaEarningsCalendarPage);
      }),
    );
    expect(section.children[1], isA<MSXQuotaEarningsCalendarPage>());
    expect(section.children[2], isA<MSXQuotaDividendCalendarPage>());

    await tester.pumpWidget(const SizedBox.shrink());
  });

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

  testWidgets('自选和持仓标签与代码、时段同一行', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        const MSXQuotaEarningsCalendarPage(
          events: [
            MSXQuotaEarningsEvent(
              displayName: 'AAPL',
              name: '苹果',
              session: MSXQuotaEarningsSession.afterHours,
              watched: true,
              holding: true,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final symbol = tester.getRect(find.text('AAPL'));
    final session = tester.getRect(find.text('盘后'));
    final favorite = tester.getRect(find.text('自选'));
    final holding = tester.getRect(find.text('持仓'));

    expect(session.center.dy, closeTo(symbol.center.dy, 2));
    expect(favorite.center.dy, closeTo(symbol.center.dy, 2));
    expect(holding.center.dy, closeTo(symbol.center.dy, 2));
    expect(session.left, greaterThan(symbol.right));
    expect(favorite.left, greaterThan(session.right));
    expect(holding.left, greaterThan(favorite.right));
    expect(favorite.width, lessThan(80));
    expect(holding.width, lessThan(80));
  });

  test('未登录财报范围固定 ALL', () {
    expect(
      msxQuotaEarningsRequestScope(
        loggedIn: false,
        scope: MSXQuotaEarningsScope.favorite,
      ),
      MSXQuotaEarningsScope.all,
    );
    expect(
      msxQuotaEarningsRequestScope(
        loggedIn: false,
        scope: MSXQuotaEarningsScope.holding,
      ).requestValue,
      'ALL',
    );
    expect(
      msxQuotaEarningsRequestScope(
        loggedIn: true,
        scope: MSXQuotaEarningsScope.holding,
      ),
      MSXQuotaEarningsScope.holding,
    );
  });

  testWidgets('未登录不展示范围和发布时间，退出后两个请求参数都改回 ALL', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var loggedIn = false;
    final calls = <String>[];
    final source = _ScriptedEarningsSource((day, scope, release) {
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

    await tester.pumpWidget(_host(page()));
    await tester.pumpAndSettle();

    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
    expect(calls, ['ALL/ALL']);

    loggedIn = true;
    await tester.pumpWidget(_host(page()));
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
    await tester.pumpWidget(_host(page()));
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
    expect(winter.start.isAtSameMomentAs(DateTime.utc(2026, 11, 1, 21)), isTrue);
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
    expect(preMarket.start.isAtSameMomentAs(DateTime.utc(2026, 11, 2, 9)), isTrue);
    expect(preMarket.end.isAtSameMomentAs(DateTime.utc(2026, 11, 2, 10)), isTrue);

    final regular = msxQuotaEarningsCalendarDraft(
      l10n: zh,
      day: DateTime(2026, 11, 2),
      event: const MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.regular,
      ),
    );
    expect(regular.start.isAtSameMomentAs(DateTime.utc(2026, 11, 2, 15)), isTrue);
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
    final draft = _calendarDraft();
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
    final draft = _calendarDraft();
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
      _host(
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
      _host(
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

  testWidgets('按选中日期和筛选请求财报，空字段不展示', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <Map<String, String>>[];
    final first = Completer<List<MSXQuotaEarningsEvent>>();
    final later = Completer<List<MSXQuotaEarningsEvent>>();
    var count = 0;
    final source = _ScriptedEarningsSource((day, scope, release) {
      calls.add({
        'startTime': msxQuotaEarningsStartTime(day),
        'scope': scope.requestValue,
        'session': release.requestValue,
      });
      count += 1;
      return count == 1 ? first.future : later.future;
    });

    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 10, 19, 12),
          source: source,
          isLoggedIn: _loggedIn,
        ),
      ),
    );
    await tester.pump();

    expect(calls, [
      {'startTime': '2026-10-19', 'scope': 'ALL', 'session': 'ALL'},
    ]);

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 10, 20))));
    await tester.pump();
    expect(calls.last['startTime'], '2026-10-20');

    first.complete([
      const MSXQuotaEarningsEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    later.complete(const [
      MSXQuotaEarningsEvent(
        displayName: 'WAL',
        name: '西部联盟银行',
        predictedRevenue: '1亿',
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('OLD'), findsNothing);
    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('西部联盟银行'), findsOneWidget);
    expect(find.text('盘前'), findsNothing);
    expect(find.text('自选'), findsNothing);
    expect(find.text('持仓'), findsNothing);

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pump();

    expect(calls.last['scope'], 'WATCH');
    expect(calls.last['startTime'], '2026-10-20');

    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXQuotaEarningsClearButton.buttonKey));
    await tester.pump();

    expect(calls.last, {
      'startTime': '2026-10-20',
      'scope': 'ALL',
      'session': 'ALL',
    });
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsCalendarPage.scopeKey),
        matching: find.text('全部'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsCalendarPage.releaseKey),
        matching: find.text('全部'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
  });

  testWidgets('财报日历在周历下展示范围和发布时间', (tester) async {
    await tester.pumpWidget(
      _host(
        const MSXQuotaEarningsCalendarPage(
          events: [],
          isLoggedIn: _loggedIn,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MSXCalendar), findsOneWidget);
    expect(find.text('全部'), findsNWidgets(2));
    expect(
        tester
            .getSize(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey))
            .height,
        28);
    final scope =
        tester.getRect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    final release =
        tester.getRect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey));
    expect(scope.left, 16);
    expect(release.left, closeTo(scope.right + 8, 0.5));
    expect(_chipColor(tester, MSXQuotaEarningsCalendarPage.scopeKey),
        MSXColors.light().bgInput);
    expect(
      _caretAsset(tester, MSXQuotaEarningsCalendarPage.scopeKey),
      'assets/images/icon/dropdown_arrow_down.svg',
    );
  });

  testWidgets('范围和发布时间可以单选，关闭时不改选择', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        const MSXQuotaEarningsCalendarPage(
          events: [],
          isLoggedIn: _loggedIn,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();

    expect(find.text('范围'), findsOneWidget);
    final sheetTop = tester.getTopLeft(find.byType(MSXModal)).dy;
    final title = tester.getRect(_sheetTitle('范围'));
    final titleStyle = tester.widget<Text>(_sheetTitle('范围')).style!;
    final optionFinder = find.descendant(
      of: find.byKey(MSXPopupFilter.itemKey('all')),
      matching: find.text('全部'),
    );
    final option = tester.widget<Text>(optionFinder);
    final optionRect = tester.getRect(optionFinder);
    final row = tester.getRect(find.byKey(MSXPopupFilter.itemKey('all')));
    final nextRow =
        tester.getRect(find.byKey(MSXPopupFilter.itemKey('favorite')));
    final check = tester.getRect(find.byKey(MSXPopupFilter.checkKey('all')));
    final sheetRight = tester.getTopRight(find.byType(MSXModal)).dx;

    // 标题 18 Medium，选项 16 Regular，行高 56，标题和第一行之间留筛选面板的 8。
    expect(titleStyle.fontSize, 18);
    expect(titleStyle.fontWeight, FontWeight.w500);
    expect(titleStyle.height, 1.3);
    expect(title.top - sheetTop, closeTo(16, 1));
    expect(option.style?.fontSize, 16);
    expect(option.style?.fontWeight, FontWeight.w400);
    expect(option.style?.height, 1.3);
    expect(optionRect.left, 16);
    expect(row.height, 56);
    expect(row.top - title.bottom, closeTo(16.6, 1.5));
    expect(nextRow.top, closeTo(row.bottom, 0.5));
    expect(check.width, 20);
    expect(check.height, 20);
    expect(sheetRight - check.right, closeTo(18, 1));

    expect(find.byKey(MSXPopupFilter.checkKey('all')), findsOneWidget);
    expect(find.byKey(MSXPopupFilter.checkKey('favorite')), findsNothing);
    expect(
      _caretAsset(tester, MSXQuotaEarningsCalendarPage.scopeKey),
      'assets/images/icon/dropdown_arrow_down.svg',
    );
    expect(_caretTurns(tester, MSXQuotaEarningsCalendarPage.scopeKey), 2);
    expect(
      _caretAsset(tester, MSXQuotaEarningsCalendarPage.releaseKey),
      'assets/images/icon/dropdown_arrow_down.svg',
    );
    expect(_caretTurns(tester, MSXQuotaEarningsCalendarPage.releaseKey), 0);

    await tester.tap(find.byKey(MSXModal.closeButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXPopupFilter.checkKey('all')), findsOneWidget);

    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXPopupFilter.panelKey), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsCalendarPage.scopeKey),
        matching: find.text('自选'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);
    final clearText = tester.widget<Text>(find.descendant(
      of: find.byKey(MSXQuotaEarningsClearButton.buttonKey),
      matching: find.text('清除'),
    ));
    expect(clearText.style?.fontSize, 12);
    expect(clearText.style?.fontWeight, FontWeight.w400);
    expect(clearText.style?.height, 1.3);
    expect(clearText.style?.color, const Color(0xFF95CD21));
    expect(
      tester.getRect(find.byKey(MSXQuotaEarningsClearButton.buttonKey)).right,
      closeTo(390 - 16, 1),
    );
    expect(_caretTurns(tester, MSXQuotaEarningsCalendarPage.scopeKey), 0);
    expect(
      tester.getSize(find.descendant(
        of: find.byKey(MSXQuotaEarningsCalendarPage.scopeKey),
        matching: find.byType(SvgPicture),
      )),
      const Size(16, 16),
    );
    expect(
      _caretAsset(tester, MSXQuotaEarningsCalendarPage.scopeKey),
      'assets/images/icon/dropdown_arrow_down.svg',
    );

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXPopupFilter.checkKey('favorite')), findsOneWidget);
    expect(find.byKey(MSXPopupFilter.checkKey('all')), findsNothing);
    await tester.tap(find.byKey(MSXModal.closeButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey));
    await tester.pumpAndSettle();
    expect(find.text('发布时间'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('preMarket')),
        matching: find.text('盘前'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('regular')),
        matching: find.text('盘中'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('afterHours')),
        matching: find.text('盘后'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(MSXPopupFilter.checkKey('all')), findsOneWidget);

    await tester.tap(find.byKey(MSXPopupFilter.itemKey('preMarket')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXPopupFilter.checkKey('preMarket')), findsOneWidget);
    expect(find.byKey(MSXPopupFilter.checkKey('all')), findsNothing);
    await tester.tap(find.byKey(MSXModal.closeButtonKey));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsCalendarPage.releaseKey),
        matching: find.text('盘前'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('英文和暗色使用对应文案和输入底色', (tester) async {
    await tester.pumpWidget(
      _host(
        const MSXQuotaEarningsCalendarPage(
          events: [],
          isLoggedIn: _loggedIn,
        ),
        locale: const Locale('en'),
        dark: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All'), findsNWidgets(2));
    expect(find.text('No earnings on this day'), findsOneWidget);
    expect(find.text('Try another date'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
    expect(_chipColor(tester, MSXQuotaEarningsCalendarPage.releaseKey),
        MSXColors.dark().bgInput);

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('all')),
        matching: find.text('All'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('favorite')),
        matching: find.text('Favorites'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('holding')),
        matching: find.text('Positions'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(MSXModal.closeButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('preMarket')),
        matching: find.text('Pre-Market'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('regular')),
        matching: find.text('Regular Hours'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXPopupFilter.itemKey('afterHours')),
        matching: find.text('After-Hours'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('多于 5 条时查看更多进入日历详情并展示全部', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        const MSXQuotaEarningsCalendarPage(events: msxQuotaEarningsPreview),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('WTFC'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsDayList.eventKey('WAL')),
        matching: find.byWidgetPredicate((widget) {
          if (widget is! SvgPicture) {
            return false;
          }
          final loader = widget.bytesLoader;
          return loader is SvgAssetLoader &&
              loader.assetName == ImagesIconAsset.assetSvgLightMode;
        }),
      ),
      findsOneWidget,
    );
    expect(find.text('查看全部（8）'), findsOneWidget);

    await tester.ensureVisible(find.byKey(MSXQuotaEarningsDayList.viewMoreKey));
    await tester.tap(find.byKey(MSXQuotaEarningsDayList.viewMoreKey));
    await tester.pumpAndSettle();

    expect(find.text('日历详情'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MSXQuotaEarningsDetailPage),
        matching: find.text('WTFC'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(MSXQuotaEarningsDetailPage),
        matching: find.text('锡安银行'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(MSXQuotaEarningsDetailPage),
        matching: find.byKey(MSXQuotaEarningsDayList.viewMoreKey),
      ),
      findsNothing,
    );
    expect(
      tester
          .getRect(
            find.descendant(
              of: find.byType(MSXQuotaEarningsDetailPage),
              matching: find.byKey(MSXQuotaEarningsDayList.dayKey),
            ),
          )
          .left,
      16,
    );
  });

  testWidgets('不超过 5 条或没有数据时不显示查看更多', (tester) async {
    // 两次挂载会复用页面 State，首次就固定初始日期，避免依赖测试运行当天。
    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsCalendarPage(
          events: msxQuotaEarningsPreview.take(5).toList(),
          now: () => DateTime(2026, 11, 4, 12),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('伯克利保险'), findsOneWidget);
    expect(find.text('11/4 星期三'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsDayList.viewMoreKey), findsNothing);

    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsCalendarPage(
          events: const [],
          now: () => DateTime(2026, 11, 4, 12),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('11/4 星期三'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(MSXQuotaEarningsDayList.dayKey)).dy,
      lessThan(
        tester.getTopLeft(find.byKey(MSXQuotaEarningsListFeedback.emptyKey)).dy,
      ),
    );
    expect(find.byKey(MSXQuotaEarningsDayList.viewMoreKey), findsNothing);
    expect(find.text('当日暂无财报发布'), findsOneWidget);
    expect(find.text('可以切换日期继续查看'), findsOneWidget);
    expect(find.byKey(MSXEmpty.buttonKey), findsNothing);
    expect(_emptyIcon(tester), 'assets/images/empty/search.svg');
    expect(
      tester.getSize(find.byKey(MSXQuotaEarningsListFeedback.emptyKey)).height,
      240,
    );
  });

  testWidgets('加载中使用行情列表同款闪烁骨架', (tester) async {
    final pending = Completer<List<MSXQuotaEarningsEvent>>();
    final source = _ScriptedEarningsSource((day, scope, release) {
      return pending.future;
    });

    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 10, 19, 12),
          source: source,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(MSXQuotaEarningsSkeleton.skeletonKey), findsOneWidget);
    expect(find.text('10/19 星期一'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byWidgetPredicate((widget) => widget is Skeletonizer),
        matching: find.text('10/19 星期一'),
      ),
      findsNothing,
    );
    expect(find.text('当日暂无财报发布'), findsNothing);
    expect(find.text('数据加载失败'), findsNothing);
    final filterRow = tester.getRect(
      find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.height == 44,
      ),
    );
    expect(
      tester.getRect(find.text('10/19 星期一')).top - filterRow.bottom,
      16,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsSkeleton.skeletonKey),
        matching: find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.height == 94,
        ),
      ),
      findsNWidgets(3),
    );
    final barWidths = tester
        .renderObjectList<RenderBox>(
          find.descendant(
            of: find.byKey(MSXQuotaEarningsSkeleton.skeletonKey),
            matching: find.byWidgetPredicate((widget) {
              return widget is Container &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration! as BoxDecoration).shape !=
                      BoxShape.circle;
            }),
          ),
        )
        .map((box) => box.size)
        .toList();
    expect(barWidths, hasLength(9));
    expect(barWidths.map((size) => size.height).toSet(), {12});
    expect(
      barWidths.map((size) => size.width).toList(),
      [180, 220, 80, 180, 220, 80, 180, 220, 80],
    );
    final line = MSXColors.light().divideSecondLine;
    final effects = tester
        .widgetList<Skeletonizer>(
          find.descendant(
            of: find.byKey(MSXQuotaEarningsSkeleton.skeletonKey),
            matching: find.byWidgetPredicate((widget) => widget is Skeletonizer),
          ),
        )
        .map((skeleton) => skeleton.effect)
        .toList();
    expect(effects, hasLength(3));
    expect(
      effects,
      everyElement(
        ShimmerEffect(
          baseColor: line.withValues(alpha: 0.3),
          highlightColor: line.withValues(alpha: 0.1),
          duration: const Duration(milliseconds: 1200),
        ),
      ),
    );

    pending.complete(const [
      MSXQuotaEarningsEvent(displayName: 'WAL', name: '西部联盟银行'),
    ]);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('10/19 星期一'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsSkeleton.skeletonKey), findsNothing);
  });

  testWidgets('加载失败展示断网状态，重试后空结果改为无数据', (tester) async {
    var calls = 0;
    final source = _ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      if (calls == 1) {
        return Future<List<MSXQuotaEarningsEvent>>.error(StateError('offline'));
      }
      return Future.value(const []);
    });

    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 10, 19, 12),
          source: source,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('数据加载失败'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsDayList.dayKey), findsNothing);
    expect(find.text('请检查网络后重试'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(MSXQuotaEarningsListFeedback.failedKey)).height,
      260,
    );
    expect(_emptyIcon(tester), 'assets/images/empty/network.svg');
    expect(find.byKey(MSXQuotaEarningsSkeleton.skeletonKey), findsNothing);

    await tester.tap(find.byKey(MSXEmpty.buttonKey));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('10/19 星期一'), findsOneWidget);
    expect(find.text('当日暂无财报发布'), findsOneWidget);
    expect(find.text('可以切换日期继续查看'), findsOneWidget);
    expect(find.byKey(MSXEmpty.buttonKey), findsNothing);
    expect(_emptyIcon(tester), 'assets/images/empty/search.svg');
  });

  testWidgets('详情改筛选失败后可重试，空结果不保留旧列表', (tester) async {
    var calls = 0;
    final source = _ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      if (calls == 1) {
        return Future<List<MSXQuotaEarningsEvent>>.error(StateError('offline'));
      }
      return Future.value(const []);
    });

    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 10, 19),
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
    await tester.pumpAndSettle();

    expect(find.text('WAL'), findsOneWidget);
    expect(calls, 0);

    await tester.tap(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pump();
    await tester.pump();

    expect(calls, 1);
    expect(find.text('WAL'), findsNothing);
    expect(find.text('数据加载失败'), findsOneWidget);
    expect(_emptyIcon(tester), 'assets/images/empty/network.svg');

    await tester.tap(find.byKey(MSXEmpty.buttonKey));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('10/19 星期一'), findsOneWidget);
    expect(find.text('当日暂无财报发布'), findsOneWidget);
    expect(find.text('WAL'), findsNothing);
    expect(find.byKey(MSXEmpty.buttonKey), findsNothing);
  });
}

/// 不发请求。页面在断言后立刻拆掉，避免总览去打公开接口。
class _IdleMacroSource implements MSXQuotaMacroSource {
  const _IdleMacroSource();

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse(const {});
  }
}

class _IdleIndexSource implements MSXQuotaIndexSource {
  const _IdleIndexSource();

  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    return const MSXQuotaIndexOverview(range: '1d', quotes: []);
  }
}

class _IdleCelebritySource implements MSXQuotaCelebritySource {
  const _IdleCelebritySource();

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() => Future.value(const []);

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) {
    return Future.value(const MSXQuotaCelebrityChart(points: []));
  }
}

bool _loggedIn() => true;

MSXQuotaEarningsCalendarDraft _calendarDraft() {
  return MSXQuotaEarningsCalendarDraft(
    title: 'AAPL 财报',
    start: DateTime.utc(2026, 11, 2, 21),
    end: DateTime.utc(2026, 11, 3, 1),
    allDay: false,
  );
}

Widget _host(
  Widget child, {
  Locale locale = const Locale('zh', 'CN'),
  bool dark = false,
}) {
  return MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

Finder _sheetTitle(String label) {
  return find.byWidgetPredicate((widget) {
    return widget is Text &&
        widget.data == label &&
        widget.style?.fontSize == 18;
  });
}

Color _chipColor(WidgetTester tester, Key key) {
  final container = tester.widget<Container>(
    find.descendant(
      of: find.byKey(key),
      matching: find.byType(Container),
    ),
  );
  return (container.decoration! as BoxDecoration).color!;
}

class _ScriptedEarningsSource implements MSXQuotaEarningsSource {
  _ScriptedEarningsSource(this._onFetch);

  final Future<List<MSXQuotaEarningsEvent>> Function(
    DateTime day,
    MSXQuotaEarningsScope scope,
    MSXQuotaEarningsRelease release,
  ) _onFetch;

  @override
  Future<List<MSXQuotaEarningsEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
    required MSXQuotaEarningsRelease release,
  }) {
    return _onFetch(day, scope, release);
  }
}

String _emptyIcon(WidgetTester tester) {
  final svg = tester.widget<SvgPicture>(
    find.descendant(
      of: find.byKey(MSXEmpty.iconKey),
      matching: find.byType(SvgPicture),
    ),
  );
  final loader = svg.bytesLoader;
  expect(loader, isA<SvgAssetLoader>());
  return (loader as SvgAssetLoader).assetName;
}

int _caretTurns(WidgetTester tester, Key key) {
  return tester
      .widget<RotatedBox>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(RotatedBox),
        ),
      )
      .quarterTurns;
}

String _caretAsset(WidgetTester tester, Key key) {
  final svg = tester.widget<SvgPicture>(
    find.descendant(
      of: find.byKey(key),
      matching: find.byType(SvgPicture),
    ),
  );
  final loader = svg.bytesLoader;
  expect(loader, isA<SvgAssetLoader>());
  return (loader as SvgAssetLoader).assetName;
}
