import 'package:flutter/material.dart';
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
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty.dart';

// 财报测试共享宿主、模拟数据源和元素查找工具，不访问真实网络。

/// 不发请求。页面在断言后立刻拆掉，避免总览去打公开接口。
class IdleEarningsMacroSource implements MSXQuotaMacroSource {
  const IdleEarningsMacroSource();

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse(const {});
  }
}

class IdleEarningsIndexSource implements MSXQuotaIndexSource {
  const IdleEarningsIndexSource();

  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    return const MSXQuotaIndexOverview(range: '1d', quotes: []);
  }
}

class IdleEarningsCelebritySource implements MSXQuotaCelebritySource {
  const IdleEarningsCelebritySource();

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() => Future.value(const []);

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) {
    return Future.value(const MSXQuotaCelebrityChart(points: []));
  }
}

bool earningsLoggedIn() => true;

MSXQuotaEarningsCalendarDraft earningsCalendarDraft() {
  return MSXQuotaEarningsCalendarDraft(
    title: 'AAPL 财报',
    start: DateTime.utc(2026, 11, 2, 21),
    end: DateTime.utc(2026, 11, 3, 1),
    allDay: false,
  );
}

Widget earningsTestHost(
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

Finder earningsSheetTitle(String label) {
  return find.byWidgetPredicate((widget) {
    return widget is Text &&
        widget.data == label &&
        widget.style?.fontSize == 18;
  });
}

Color earningsChipColor(WidgetTester tester, Key key) {
  final container = tester.widget<Container>(
    find.descendant(
      of: find.byKey(key),
      matching: find.byType(Container),
    ),
  );
  return (container.decoration! as BoxDecoration).color!;
}

class ScriptedEarningsSource implements MSXQuotaEarningsSource {
  ScriptedEarningsSource(this._onFetch);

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

String earningsEmptyIcon(WidgetTester tester) {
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

int earningsCaretTurns(WidgetTester tester, Key key) {
  return tester
      .widget<RotatedBox>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(RotatedBox),
        ),
      )
      .quarterTurns;
}

String earningsCaretAsset(WidgetTester tester, Key key) {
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

// 每个财报测试入口独立准备本地化与币种表 mock，隔离真实网络依赖。
void setUpEarningsTests() {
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
}
