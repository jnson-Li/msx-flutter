import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_controller/msx_rwa_spot_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_ui/msx_rwa_spot_quota_list.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 只保留板块数据，跳过列表初始化里的网络、缓存和全局订阅。
class _FuturesListController extends MSXRwaFuturesQuotaListController {
  _FuturesListController(MSXQuotaItemModel tab) : super(tabBean: tab, index: 0);

  @override
  // 测试替身刻意隔离基类 onInit 的网络、MMKV 和全局订阅。
  // ignore: must_call_super
  void onInit() {
    subplates
      ..clear()
      ..addAll(tabBean.subplates ?? const <MSXQuotaItemModel>[]);
    currentSubplate = subplates.isEmpty ? null : subplates.first;
    isLoading = false;
  }
}

class _SpotListController extends MSXRwaSpotQuotaListController {
  _SpotListController(MSXQuotaItemModel tab) : super(tabBean: tab, index: 0);

  @override
  // 现货列表没有注入口，测试先按页面标签注册替身，避免真实 onInit 发请求。
  // ignore: must_call_super
  void onInit() {
    subplates = List<MSXQuotaItemModel>.from(
      tabBean.subplates ?? const <MSXQuotaItemModel>[],
    );
    plateId =
        subplates.isEmpty ? (tabBean.id ?? '') : (subplates.first.id ?? '');
    isLoading = false;
  }
}

void main() {
  setUp(() async {
    Get.testMode = true;
    await Lokalise.initMock();
  });

  tearDown(() => Get.reset());

  testWidgets('交易页和 K 线弹层的合约二级 Tab 不铺页面底，胶囊与现货一致', (tester) async {
    for (final theme in [MSXAppThemeData.light(), MSXAppThemeData.dark()]) {
      final futures = await _readSubplateStyle(
        tester,
        theme: theme,
        child: _futuresList(isPopup: true),
      );
      final spot = await _readSubplateStyle(
        tester,
        theme: theme,
        child: _spotList(isPopup: true, inputKey: 'popup_style'),
      );

      // 浮层底色不是页面底。铺 bgFirst 会在二级 Tab 上压出一条色带。
      expect(futures.row.color, isNull);
      expect(spot.row.color, isNull);
      _expectSameCapsule(futures, spot, theme);
    }
  });

  testWidgets('行情页合约二级 Tab 仍铺页面底色，并与现货行情页胶囊一致', (tester) async {
    for (final theme in [MSXAppThemeData.light(), MSXAppThemeData.dark()]) {
      final futures = await _readSubplateStyle(
        tester,
        theme: theme,
        child: _futuresList(isPopup: false),
      );
      final spot = await _readSubplateStyle(
        tester,
        theme: theme,
        child: _spotList(isPopup: false, inputKey: 'market_style'),
      );

      expect(futures.row.color, theme.colors.bgFirst);
      expect(spot.row.color, theme.colors.bgFirst);
      _expectSameCapsule(futures, spot, theme);
    }
  });
}

MSXQuotaItemModel _plate() {
  return MSXQuotaItemModel(
    name: 'RWA',
    id: 'rwa',
    subplates: [
      MSXQuotaItemModel(name: '航空', id: '7'),
      MSXQuotaItemModel(name: '科技', id: '8'),
    ],
  );
}

Widget _futuresList({required bool isPopup}) {
  final tab = _plate();
  return MSXRwaFuturesQuotaList(
    index: 0,
    tabBean: tab,
    isPopup: isPopup,
    inputKey: isPopup ? 'trade_rwa_drawer' : 'rwa_futures_main',
    controllerFactory: () => _FuturesListController(tab),
  );
}

/// 标签算法与 [MSXRwaSpotQuotaList] 一致，页面才会用到预先注册的替身。
Widget _spotList({required bool isPopup, required String inputKey}) {
  final tab = _plate();
  final tag = 'rwa_spot_quota_${inputKey}_0_${tab.id}';
  // 必须注册成列表查找的父类型。只注册子类时，页面会再创建真实 Controller。
  if (!Get.isRegistered<MSXRwaSpotQuotaListController>(tag: tag)) {
    Get.put<MSXRwaSpotQuotaListController>(_SpotListController(tab), tag: tag);
  }
  return MSXRwaSpotQuotaList(
    index: 0,
    tabBean: tab,
    isPopup: isPopup,
    inputKey: inputKey,
  );
}

class _SubplateStyle {
  const _SubplateStyle(this.row, this.bar, this.tabs);

  final Container row;
  final TabBar bar;
  final List<Tab> tabs;
}

Future<_SubplateStyle> _readSubplateStyle(
  WidgetTester tester, {
  required MSXAppThemeData theme,
  required Widget child,
}) async {
  tester.view.physicalSize = const Size(1000, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MSXAppTheme(
    theme: theme,
    child: MaterialApp(
      theme: MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    ),
  ));
  await tester.pump();
  expect(tester.takeException(), isNull);
  expect(find.text('航空'), findsOneWidget);
  expect(find.text('科技'), findsOneWidget);

  final row = tester.widget<Container>(find.ancestor(
    of: find.byType(TabBar),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.padding == const EdgeInsets.fromLTRB(16, 8, 16, 0),
    ),
  ));
  return _SubplateStyle(
    row,
    tester.widget<TabBar>(find.byType(TabBar)),
    tester.widgetList<Tab>(find.byType(Tab)).toList(),
  );
}

/// 合约二级胶囊的高度、间距、字重和选中底，要与现货同一套。
void _expectSameCapsule(
  _SubplateStyle futures,
  _SubplateStyle spot,
  MSXAppThemeData theme,
) {
  expect(futures.row.padding, spot.row.padding);
  expect(futures.row.constraints?.maxHeight, 36);
  expect(spot.row.constraints?.maxHeight, 36);
  expect(futures.tabs.map((tab) => tab.height), [28, 28]);
  expect(spot.tabs.map((tab) => tab.height), [28, 28]);

  expect(futures.bar.labelPadding, const EdgeInsets.only(right: 8));
  expect(futures.bar.labelPadding, spot.bar.labelPadding);
  expect(futures.bar.labelStyle?.fontSize, 12);
  expect(futures.bar.labelStyle?.fontWeight, FontWeight.w500);
  expect(futures.bar.unselectedLabelStyle?.fontSize, 12);
  expect(futures.bar.unselectedLabelStyle?.fontWeight, FontWeight.w500);
  expect(futures.bar.labelStyle?.fontSize, spot.bar.labelStyle?.fontSize);
  expect(futures.bar.labelStyle?.fontWeight, spot.bar.labelStyle?.fontWeight);
  expect(
    futures.bar.unselectedLabelStyle?.fontWeight,
    spot.bar.unselectedLabelStyle?.fontWeight,
  );
  expect(futures.bar.indicatorSize, TabBarIndicatorSize.label);
  expect(futures.bar.indicatorSize, spot.bar.indicatorSize);

  final futuresIndicator = futures.bar.indicator! as BoxDecoration;
  final spotIndicator = spot.bar.indicator! as BoxDecoration;
  expect(futuresIndicator.color, theme.colors.container);
  expect(futuresIndicator.color, spotIndicator.color);
  expect(
    futuresIndicator.borderRadius,
    const BorderRadius.all(Radius.circular(999)),
  );
  expect(futuresIndicator.borderRadius, spotIndicator.borderRadius);
}
