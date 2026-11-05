import 'dart:async';

import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_dividend_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();
  testWidgets('美股行情挂上财报日历和分红日历', (tester) async {
    await tester.pumpWidget(
      earningsTestHost(
        const MSXUsStockQuotaPage(
          celebritySource: IdleEarningsCelebritySource(),
          indexSource: IdleEarningsIndexSource(),
          macroSource: IdleEarningsMacroSource(),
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

  testWidgets('自选和持仓标签与代码、时段同一行', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      earningsTestHost(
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

    final logo = tester.getRect(find.byType(MSXQuotaCoinIcon));
    final row =
        tester.getRect(find.byKey(MSXQuotaEarningsDayList.eventKey('AAPL')));
    final calendar = tester
        .getRect(find.byKey(MSXQuotaEarningsDayList.calendarAddKey('AAPL')));
    expect(logo.top, closeTo(symbol.top, 1));
    expect(symbol.left - logo.right, closeTo(10, 0.5));
    expect(logo.size, const Size(32, 32));
    expect(calendar.center.dy, closeTo(row.center.dy, 1));

    final colors = MSXColors.light();
    _expectCalendarTag(
      tester,
      '盘后',
      background: colors.bgGray,
      foreground: colors.textFirst,
      radius: 4,
    );
    _expectCalendarTag(
      tester,
      '自选',
      background: colors.bgGray,
      foreground: colors.textFirst,
      radius: 2,
    );
    _expectCalendarTag(
      tester,
      '持仓',
      background: colors.bgBrand,
      foreground: colors.textBrand,
      radius: 2,
    );
    expect(
      tester.getSize(find.descendant(
        of: _tagBox('盘后'),
        matching: find.byType(SvgPicture),
      )),
      const Size(12, 12),
    );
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

  testWidgets('按选中日期和筛选请求财报，空字段不展示', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <Map<String, String>>[];
    final first = Completer<List<MSXQuotaEarningsEvent>>();
    final later = Completer<List<MSXQuotaEarningsEvent>>();
    var count = 0;
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add({
        'startTime': msxQuotaEarningsStartTime(day),
        'scope': scope.requestValue,
        'session': release.requestValue,
      });
      count += 1;
      return count == 1 ? first.future : later.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 10, 19, 12),
          source: source,
          isLoggedIn: earningsLoggedIn,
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
        matching: find.text('范围'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsCalendarPage.releaseKey),
        matching: find.text('发布时间'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
  });

  testWidgets('财报日历在周历下展示范围和发布时间', (tester) async {
    await tester.pumpWidget(
      earningsTestHost(
        const MSXQuotaEarningsCalendarPage(
          events: [],
          isLoggedIn: earningsLoggedIn,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MSXCalendar), findsOneWidget);
    expect(find.text('范围'), findsOneWidget);
    expect(find.text('发布时间'), findsOneWidget);
    expect(find.text('全部'), findsNothing);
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
    expect(earningsChipColor(tester, MSXQuotaEarningsCalendarPage.scopeKey),
        MSXColors.light().bgInput);
    expect(
      earningsCaretAsset(tester, MSXQuotaEarningsCalendarPage.scopeKey),
      'assets/images/icon/dropdown_arrow_down.svg',
    );
  });

  testWidgets('范围和发布时间可以单选，关闭时不改选择', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      earningsTestHost(
        const MSXQuotaEarningsCalendarPage(
          events: [],
          isLoggedIn: earningsLoggedIn,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();

    expect(find.text('范围'), findsNWidgets(2));
    final sheetTop = tester.getTopLeft(find.byType(MSXModal)).dy;
    final title = tester.getRect(earningsSheetTitle('范围'));
    final titleStyle = tester.widget<Text>(earningsSheetTitle('范围')).style!;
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
      earningsCaretAsset(tester, MSXQuotaEarningsCalendarPage.scopeKey),
      'assets/images/icon/dropdown_arrow_down.svg',
    );
    expect(earningsCaretTurns(tester, MSXQuotaEarningsCalendarPage.scopeKey), 2);
    expect(
      earningsCaretAsset(tester, MSXQuotaEarningsCalendarPage.releaseKey),
      'assets/images/icon/dropdown_arrow_down.svg',
    );
    expect(earningsCaretTurns(tester, MSXQuotaEarningsCalendarPage.releaseKey), 0);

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
    expect(earningsCaretTurns(tester, MSXQuotaEarningsCalendarPage.scopeKey), 0);
    expect(
      tester.getSize(find.descendant(
        of: find.byKey(MSXQuotaEarningsCalendarPage.scopeKey),
        matching: find.byType(SvgPicture),
      )),
      const Size(16, 16),
    );
    expect(
      earningsCaretAsset(tester, MSXQuotaEarningsCalendarPage.scopeKey),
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
    expect(find.text('发布时间'), findsNWidgets(2));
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
      earningsTestHost(
        const MSXQuotaEarningsCalendarPage(
          events: [],
          isLoggedIn: earningsLoggedIn,
        ),
        locale: const Locale('en'),
        dark: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scope'), findsOneWidget);
    expect(find.text('Release Time'), findsOneWidget);
    expect(find.text('All'), findsNothing);
    expect(find.text('No earnings on this day'), findsOneWidget);
    expect(find.text('Try another date'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
    expect(earningsChipColor(tester, MSXQuotaEarningsCalendarPage.releaseKey),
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
      earningsTestHost(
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
      earningsTestHost(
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
      earningsTestHost(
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
    expect(earningsEmptyIcon(tester), 'assets/images/empty/search.svg');
    expect(
      tester.getSize(find.byKey(MSXQuotaEarningsListFeedback.emptyKey)).height,
      240,
    );
  });

  testWidgets('加载中使用行情列表同款闪烁骨架', (tester) async {
    final pending = Completer<List<MSXQuotaEarningsEvent>>();
    final source = ScriptedEarningsSource((day, scope, release) {
      return pending.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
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
    final source = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      if (calls == 1) {
        return Future<List<MSXQuotaEarningsEvent>>.error(StateError('offline'));
      }
      return Future.value(const []);
    });

    await tester.pumpWidget(
      earningsTestHost(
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
    expect(earningsEmptyIcon(tester), 'assets/images/empty/network.svg');
    expect(find.byKey(MSXQuotaEarningsSkeleton.skeletonKey), findsNothing);

    await tester.tap(find.byKey(MSXEmpty.buttonKey));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('10/19 星期一'), findsOneWidget);
    expect(find.text('当日暂无财报发布'), findsOneWidget);
    expect(find.text('可以切换日期继续查看'), findsOneWidget);
    expect(find.byKey(MSXEmpty.buttonKey), findsNothing);
    expect(earningsEmptyIcon(tester), 'assets/images/empty/search.svg');
  });

  testWidgets('详情改筛选失败后可重试，空结果不保留旧列表', (tester) async {
    var calls = 0;
    final source = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      if (calls == 1) {
        return Future<List<MSXQuotaEarningsEvent>>.error(StateError('offline'));
      }
      return Future.value(const []);
    });

    await tester.pumpWidget(
      earningsTestHost(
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
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey),
        matching: find.text('范围'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
        matching: find.text('发布时间'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pump();
    await tester.pump();

    expect(calls, 1);
    expect(find.text('WAL'), findsNothing);
    expect(find.text('数据加载失败'), findsOneWidget);
    expect(earningsEmptyIcon(tester), 'assets/images/empty/network.svg');

    await tester.tap(find.byKey(MSXEmpty.buttonKey));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('10/19 星期一'), findsOneWidget);
    expect(find.text('当日暂无财报发布'), findsOneWidget);
    expect(find.text('WAL'), findsNothing);
    expect(find.byKey(MSXEmpty.buttonKey), findsNothing);
  });

  testWidgets('切换语言后财报日历和详情都换成新语言的公司名', (tester) async {
    var calls = 0;
    final source = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      return Future.value([
        MSXQuotaEarningsEvent(
          displayName: 'WAL',
          name: calls == 1 ? '西部联盟银行' : 'Western Alliance',
        ),
      ]);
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
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 10, 19),
          events: const [
            MSXQuotaEarningsEvent(displayName: 'WAL', name: '西部联盟银行'),
          ],
          scope: MSXQuotaEarningsScope.all,
          release: MSXQuotaEarningsRelease.all,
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

/// 标签盒：文案外最近的带底色容器。用来核对自选、持仓和时段的底色与圆角。
Finder _tagBox(String label) {
  return find
      .ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((widget) {
          final decoration = widget is Container ? widget.decoration : null;
          return decoration is BoxDecoration && decoration.color != null;
        }),
      )
      .first;
}

void _expectCalendarTag(
  WidgetTester tester,
  String label, {
  required Color background,
  required Color foreground,
  required double radius,
}) {
  final box = _tagBox(label);
  final container = tester.widget<Container>(box);
  final decoration = container.decoration! as BoxDecoration;
  final text = tester.widget<Text>(find.text(label));
  expect(tester.getSize(box).height, 16);
  expect(decoration.color, background);
  expect(decoration.borderRadius, BorderRadius.circular(radius));
  expect(text.style?.color, foreground);
  expect(text.style?.fontSize, 10);
  expect(text.style?.fontWeight, FontWeight.w400);
  expect(text.style?.height, 1.3);
}

bool _loggedIn() => true;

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
