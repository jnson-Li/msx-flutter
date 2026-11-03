import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    await initializeDateFormatting('zh_CN');
    await initializeDateFormatting('en');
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
    expect(find.byKey(const Key('msx_quota_earnings_release')), findsNothing);
    expect(find.text('发布时间'), findsNothing);
    expect(find.text('盘前'), findsNothing);
    expect(find.text('盘中'), findsNothing);
    expect(find.text('盘后'), findsNothing);
    expect(find.text('时间待定'), findsNothing);
    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('西部联盟银行'), findsOneWidget);
    expect(find.text('自选'), findsWidgets);
    expect(find.text('营收  预测 9.87亿   实际 --'), findsOneWidget);
    expect(find.text('WTFC'), findsNothing);
    expect(find.text('查看更多（8）'), findsOneWidget);

    await tester
        .ensureVisible(find.byKey(MSXQuotaDividendCalendarPage.scopeKey));
    await tester.tap(find.byKey(MSXQuotaDividendCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    expect(find.text('范围'), findsOneWidget);
    expect(find.byKey(MSXPopupFilter.itemKey('preMarket')), findsNothing);
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pumpAndSettle();

    expect(find.text('WAL'), findsOneWidget);
    expect(find.text('CLF'), findsNothing);
    expect(find.text('查看更多（8）'), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);

    await tester.tap(find.byKey(MSXQuotaEarningsClearButton.buttonKey));
    await tester.pumpAndSettle();
    expect(find.text('CLF'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
  });

  testWidgets('未登录不展示范围，空列表显示分红空态', (tester) async {
    await tester.pumpWidget(
      _host(
        const MSXQuotaDividendCalendarPage(isLoggedIn: _loggedOut),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);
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
    expect(drafts.single.title, 'AAPL 分红');
    expect(drafts.single.allDay, isTrue);
    expect(drafts.single.start, DateTime(2026, 11, 2));
    expect(find.text('AAPL'), findsOneWidget);
  });
}

const List<MSXQuotaDividendEvent> _sampleEvents = [
  MSXQuotaDividendEvent(
    displayName: 'WAL',
    name: '西部联盟银行',
    predictedRevenue: '9.87亿',
    watched: true,
  ),
  MSXQuotaDividendEvent(
    displayName: 'CLF',
    name: '克利夫兰克里夫斯',
    predictedRevenue: '48.20亿',
    holding: true,
  ),
  MSXQuotaDividendEvent(
    displayName: 'STLD',
    name: '钢铁动力',
    predictedRevenue: '42.36亿',
    watched: true,
    holding: true,
  ),
  MSXQuotaDividendEvent(
    displayName: 'FITB',
    name: '五三银行',
    predictedRevenue: '22.15亿',
    actualRevenue: '22.48亿',
  ),
  MSXQuotaDividendEvent(
    displayName: 'WRB',
    name: '伯克利保险',
    watched: true,
  ),
  MSXQuotaDividendEvent(
    displayName: 'CCK',
    name: '皇冠控股',
    predictedRevenue: '31.24亿',
    holding: true,
  ),
  MSXQuotaDividendEvent(
    displayName: 'ZION',
    name: '锡安银行',
    predictedRevenue: '8.12亿',
    watched: true,
    holding: true,
  ),
  MSXQuotaDividendEvent(
    displayName: 'WTFC',
    name: '赢信金融',
    predictedRevenue: '7.36亿',
  ),
];

bool _loggedOut() => false;

bool _loggedIn() => true;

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
