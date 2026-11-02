import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    await initializeDateFormatting('zh_CN');
    await initializeDateFormatting('en');
  });

  testWidgets('美股财报日历 Tab 挂上设备时区日历，分红日历仍为空', (tester) async {
    await tester.pumpWidget(
      _host(
        const MSXUsStockQuotaPage(celebritySource: _IdleCelebritySource()),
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
    expect(section.children[2], isA<SizedBox>());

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

  testWidgets('财报日历在周历下展示范围和发布时间', (tester) async {
    await tester.pumpWidget(_host(const MSXQuotaEarningsCalendarPage()));
    await tester.pumpAndSettle();

    expect(find.byType(MSXCalendar), findsOneWidget);
    expect(find.text('范围'), findsOneWidget);
    expect(find.text('发布时间'), findsOneWidget);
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
      'assets/images/icon/arrow_down_s_line.svg',
    );
  });

  testWidgets('范围和发布时间可以单选，关闭时不改选择', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(const MSXQuotaEarningsCalendarPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();

    expect(find.text('范围'), findsNWidgets(2));
    final sheetTop = tester.getTopLeft(find.byType(MSXModal)).dy;
    final title = tester.getRect(_sheetTitle('范围'));
    final titleStyle = tester.widget<Text>(_sheetTitle('范围')).style!;
    final option = tester.widget<Text>(find.text('全部'));
    final optionRect = tester.getRect(find.text('全部'));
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
      'assets/images/icon/arrow_up_s_line.svg',
    );
    expect(
      _caretAsset(tester, MSXQuotaEarningsCalendarPage.releaseKey),
      'assets/images/icon/arrow_down_s_line.svg',
    );

    await tester.tap(find.byKey(MSXModal.closeButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXPopupFilter.checkKey('all')), findsOneWidget);

    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXPopupFilter.panelKey), findsNothing);
    expect(
      _caretAsset(tester, MSXQuotaEarningsCalendarPage.scopeKey),
      'assets/images/icon/arrow_down_s_line.svg',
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
  });

  testWidgets('英文和暗色使用对应文案和输入底色', (tester) async {
    await tester.pumpWidget(
      _host(
        const MSXQuotaEarningsCalendarPage(),
        locale: const Locale('en'),
        dark: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scope'), findsOneWidget);
    expect(find.text('Release Time'), findsOneWidget);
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

    await tester.pumpWidget(_host(const MSXQuotaEarningsCalendarPage()));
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
    expect(find.text('查看更多（8）'), findsOneWidget);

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
  });

  testWidgets('不超过 5 条或没有数据时不显示查看更多', (tester) async {
    await tester.pumpWidget(
      _host(
        MSXQuotaEarningsCalendarPage(
          events: msxQuotaEarningsPreview.take(5).toList(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('伯克利保险'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsDayList.viewMoreKey), findsNothing);

    await tester.pumpWidget(
      _host(const MSXQuotaEarningsCalendarPage(events: [])),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(MSXQuotaEarningsDayList.dayKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsDayList.viewMoreKey), findsNothing);
  });
}

/// 不发请求。页面在断言后立刻拆掉，避免总览去打公开接口。
class _IdleCelebritySource implements MSXQuotaCelebritySource {
  const _IdleCelebritySource();

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() => Future.value(const []);

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) {
    return Future.value(const MSXQuotaCelebrityChart(points: []));
  }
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
