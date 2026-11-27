import 'dart:ffi' hide Size;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mmkv/mmkv.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/msx_supported_locales.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_common/msx_asset_cache.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_bar.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_controller.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_information_feed.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_announcement_repository.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_apis/msx_news_point/mock/msx_news_point_mock_data.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_prefrence.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_hero_carousel.dart';

class _FakePreferences extends Fake implements MSXMMKVPreferences {}

class _EmptyMmkv extends MMKVPluginPlatform {
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;
  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);
  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() => (_, __, length) {
            length.value = 0;
            return nullptr;
          };
  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeBoolFunc() =>
      (_, __, defaultValue) => defaultValue;
}

/// 保留正式导航、首页刷新容器和吸顶组件的创建、滚动、重建与释放时序。
class _HomeFixture extends StatefulWidget {
  const _HomeFixture({this.cardHeight = 500, this.shortScenario = false});
  final double cardHeight;
  final bool shortScenario;
  @override
  State<_HomeFixture> createState() => _HomeFixtureState();
}

class _HomeFixtureState extends State<_HomeFixture> {
  final cardsKey = GlobalKey();
  final scroll = ScrollController();
  final refresh = RefreshController();
  final pending = Completer<dynamic>();
  final newsRequests = <String>[];
  late final MSXHomeInformationController information;
  double? changedCardHeight;

  void changeCardHeight(double value) =>
      setState(() => changedCardHeight = value);

  @override
  void initState() {
    super.initState();
    information = MSXHomeInformationController(
      loadNews: () async => [],
      newsRepository: MSXNewsPointRepository(
          requestExecutor: ({required path, data, apiErrorHandler}) async {
        newsRequests.add(path);
        return MSXNewsPointMockData.respond(path, data is Map ? data : {},
            now: DateTime.now());
      }),
      announcements:
          MSXHomeAnnouncementRepository(post: (path, data) => pending.future),
    );
    if (widget.shortScenario) {
      information.categories = [
        const MSXHomeAnnouncementCategory(
            id: 6, name: '活动公告', slug: 'activity'),
        const MSXHomeAnnouncementCategory(id: 7, name: '上币公告', slug: 'listing'),
      ];
      information.category = information.categories.first;
      information.notices = List.generate(
          12,
          (index) => MSXHomeAnnouncement(
              id: '$index', title: '长公告 $index', slug: '$index'));
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    refresh.dispose();
    information.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const MSXHomeNavigationBar(
          currentModeType: MSXHomeModeSelectionType.exchange,
        ),
        bottomNavigationBar: const SizedBox(key: Key('bottom_bar'), height: 60),
        body: MSXHomeInformationDock(
          controller: information,
          scrollController: scroll,
          cardsKey: cardsKey,
          child: SmartRefresher(
            controller: refresh,
            scrollController: scroll,
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(
                  child: SizeChangedLayoutNotifier(
                child: SizedBox(
                    key: cardsKey,
                    height: changedCardHeight ?? widget.cardHeight),
              )),
              SliverPersistentHeader(
                  pinned: true,
                  delegate: MSXHomeInformationHeader(information)),
              if (widget.shortScenario)
                MSXHomeInformationContentSliver(controller: information)
              else
                SliverToBoxAdapter(
                    child: Column(children: [
                  MSXHomeInformationBody(controller: information),
                  const SizedBox(height: 1200),
                ])),
            ]),
          ),
        ),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final original = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = _EmptyMmkv();
    addTearDown(() => MMKVPluginPlatform.instance = original);
    await MMKV.initialize(rootDir: 'home-information-navigation-test');
  });
  setUp(() async {
    await Lokalise.initMock();
    await MSXAssetCache.init();
    Get.reset();
    Get.put(MSXHomeNavigationController());
  });
  tearDown(() {
    Get.reset();
    MSXAssetCache.reset();
  });

  testWidgets('首页资讯上滑吸顶时导航固定不动', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [mmkvPreferenceProvider.overrideWithValue(_FakePreferences())],
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return MSXInheritedAppThemeWidget(
          theme: MSXAppThemeData.light(),
          greenUpRedDown: true,
          changeTheme: (_) {},
          changeUpDownColors: (_) {},
          child: const MaterialApp(
            locale: Locale('zh', 'CN'),
            supportedLocales: MSXLocalizations.supported,
            localizationsDelegates: MSXLocalizations.localizationsDelegates,
            home: _HomeFixture(),
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final navState = tester.state(find.byType(MSXHomeNavigationBar));
    final fixture = tester.state<_HomeFixtureState>(find.byType(_HomeFixture));
    final avatarTop =
        tester.getTopLeft(find.byKey(const ValueKey('home-avatar'))).dy;
    fixture.scroll.jumpTo(560);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const ValueKey('home-avatar'))).dy,
        avatarTop);
    expect(
        tester.getTopLeft(find.byKey(const Key('home_information_header'))).dy,
        avatarTop + 44);
    expect(identical(navState, tester.state(find.byType(MSXHomeNavigationBar))),
        isTrue);
    fixture.scroll.jumpTo(300);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const ValueKey('home-avatar'))).dy,
        avatarTop);
    expect(tester.takeException(), isNull);
  });
  testWidgets('首屏底部展示资讯入口，滚动交接后吸顶并可从入口打开麦点', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [mmkvPreferenceProvider.overrideWithValue(_FakePreferences())],
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return MSXInheritedAppThemeWidget(
          theme: MSXAppThemeData.light(),
          greenUpRedDown: true,
          changeTheme: (_) {},
          changeUpDownColors: (_) {},
          child: const MaterialApp(
              locale: Locale('zh', 'CN'),
              supportedLocales: MSXLocalizations.supported,
              localizationsDelegates: MSXLocalizations.localizationsDelegates,
              home: _HomeFixture(cardHeight: 1100)),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final dock = find.byKey(const Key('home_information_dock'));
    expect(dock, findsOneWidget);
    expect(tester.getBottomLeft(dock).dy,
        tester.getTopLeft(find.byKey(const Key('bottom_bar'))).dy);
    final fixture = tester.state<_HomeFixtureState>(find.byType(_HomeFixture));
    fixture.scroll.jumpTo(650);
    await tester.pumpAndSettle();
    expect(dock, findsNothing);
    expect(find.byKey(const Key('home_information_header')), findsOneWidget);
    fixture.scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(dock, findsOneWidget);
    await tester.tap(find.descendant(of: dock, matching: find.text('麦点')));
    await tester.pumpAndSettle();
    expect(fixture.information.selected, 1);
    expect(dock, findsNothing);
    expect(fixture.scroll.offset, greaterThan(1000));
    expect(
        tester.getTopLeft(find.byKey(const Key('home_information_header'))).dy,
        103);
    expect(tester.takeException(), isNull);
  });

  testWidgets('首页卡片异步变高后首屏入口自动出现', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [mmkvPreferenceProvider.overrideWithValue(_FakePreferences())],
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return MSXInheritedAppThemeWidget(
          theme: MSXAppThemeData.light(),
          greenUpRedDown: true,
          changeTheme: (_) {},
          changeUpDownColors: (_) {},
          child: const MaterialApp(
              locale: Locale('zh', 'CN'),
              supportedLocales: MSXLocalizations.supported,
              localizationsDelegates: MSXLocalizations.localizationsDelegates,
              home: _HomeFixture()),
        );
      }),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_information_dock')), findsNothing);
    final fixture = tester.state<_HomeFixtureState>(find.byType(_HomeFixture));
    fixture.changeCardHeight(1100);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_information_dock')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('吸顶后切换短公告分类，在加载中和加载后保持吸顶', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [mmkvPreferenceProvider.overrideWithValue(_FakePreferences())],
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return MSXInheritedAppThemeWidget(
          theme: MSXAppThemeData.light(),
          greenUpRedDown: true,
          changeTheme: (_) {},
          changeUpDownColors: (_) {},
          child: const MaterialApp(
              locale: Locale('zh', 'CN'),
              supportedLocales: MSXLocalizations.supported,
              localizationsDelegates: MSXLocalizations.localizationsDelegates,
              home: _HomeFixture(shortScenario: true)),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final fixture = tester.state<_HomeFixtureState>(find.byType(_HomeFixture));
    fixture.scroll.jumpTo(510);
    await tester.pumpAndSettle();
    final header = find.byKey(const Key('home_information_header'));
    final before = tester.getTopLeft(header).dy;
    expect(find.text('上币公告').hitTestable(), findsOneWidget);
    await tester.tap(find.text('上币公告'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.getTopLeft(header).dy, before);
    fixture.pending.complete({
      'list': [
        {'uniqueId': '1', 'title': '短公告', 'urlSlug': 'short'}
      ]
    });
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dy, before);
    expect(find.text('短公告'), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    await tester.tap(find.text('麦点'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dy, before);
    expect(fixture.information.selected, 1);
    expect(find.byKey(const ValueKey('home-avatar')).hitTestable(),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('吸顶后左右滑动切换资讯，横向轮播不触发切换', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [mmkvPreferenceProvider.overrideWithValue(_FakePreferences())],
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return MSXInheritedAppThemeWidget(
          theme: MSXAppThemeData.light(),
          greenUpRedDown: true,
          changeTheme: (_) {},
          changeUpDownColors: (_) {},
          child: const MaterialApp(
            locale: Locale('zh', 'CN'),
            supportedLocales: MSXLocalizations.supported,
            localizationsDelegates: MSXLocalizations.localizationsDelegates,
            home: _HomeFixture(shortScenario: true),
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final fixture = tester.state<_HomeFixtureState>(find.byType(_HomeFixture));
    fixture.scroll.jumpTo(510);
    await tester.pumpAndSettle();
    final header = find.byKey(const Key('home_information_header'));
    final top = tester.getTopLeft(header).dy;
    await tester.timedDrag(
        header, const Offset(-20, 0), const Duration(seconds: 1));
    await tester.pump();
    expect(fixture.information.selected, 0);
    final oldLeft = tester.getTopLeft(find.text('长公告 0')).dx;
    final categoryLeft = tester.getTopLeft(find.text('活动公告')).dx;
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('长公告 0')));
    await gesture.moveBy(const Offset(-25, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(tester.getTopLeft(find.text('长公告 0')).dx, lessThan(oldLeft - 30));
    expect(find.text('活动公告'), findsOneWidget);
    expect(tester.getTopLeft(find.text('活动公告')).dx, closeTo(categoryLeft, 0.1));
    expect(find.byType(MSXNewsPointHeroCarousel), findsNothing);
    expect(fixture.information.selected, 0);
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(fixture.information.selected, 0);
    expect(tester.getTopLeft(find.text('长公告 0')).dx, closeTo(oldLeft, 1));
    await tester.fling(find.text('长公告 0'), const Offset(-250, 0), 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(fixture.information.selected, 0);
    expect(fixture.information.category?.id, 7);
    expect(find.text('活动公告'), findsOneWidget);
    expect(tester.getTopLeft(find.text('活动公告')).dx, closeTo(categoryLeft, 0.1));
    fixture.pending.complete({
      'list': [
        {'uniqueId': '2', 'title': '第二分类公告'}
      ]
    });
    await tester.pumpAndSettle();
    expect(find.text('第二分类公告'), findsOneWidget);
    final lastTabLeft = tester.getTopLeft(find.text('上币公告')).dx;
    final shortSwipe =
        await tester.startGesture(tester.getCenter(find.text('第二分类公告')));
    await shortSwipe.moveBy(const Offset(-25, 0));
    await tester.pump();
    await shortSwipe.moveBy(const Offset(-70, 0));
    await tester.pump();
    expect(tester.getTopLeft(find.text('上币公告')).dx, closeTo(lastTabLeft, 0.1));
    final draggedLeft = tester.getTopLeft(find.text('第二分类公告')).dx;
    fixture.information.reloadNewsView();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(
        tester.getTopLeft(find.text('第二分类公告')).dx, closeTo(draggedLeft, 0.1));
    await tester.pump(const Duration(seconds: 1));
    await shortSwipe.up();
    await tester.pumpAndSettle();
    expect(fixture.information.selected, 0);
    expect(tester.getTopLeft(find.text('上币公告')).dx, closeTo(lastTabLeft, 0.1));
    await tester.fling(find.text('第二分类公告'), const Offset(-250, 0), 800);
    await tester.pumpAndSettle();
    expect(fixture.information.selected, 1);
    expect(tester.getTopLeft(header).dy, top);
    expect(find.byType(MSXNewsPointHeroCarousel), findsOneWidget);
    await tester.drag(
        find.byType(MSXNewsPointHeroCarousel), const Offset(170, 0));
    await tester.pumpAndSettle();
    expect(fixture.information.selected, 1);
    await tester.drag(header, const Offset(170, 0));
    await tester.pumpAndSettle();
    expect(fixture.information.selected, 0);
    expect(tester.getTopLeft(header).dy, top);
    expect(find.text('第二分类公告'), findsOneWidget);
    await tester.fling(find.text('第二分类公告'), const Offset(250, 0), 800);
    await tester.pumpAndSettle();
    expect(fixture.information.category?.id, 6);
    expect(fixture.information.selected, 0);
    expect(tester.getTopLeft(header).dy, top);
    fixture.information.categories = List.generate(
        8,
        (index) => MSXHomeAnnouncementCategory(
            id: index + 20, name: '公告分类名称 $index', slug: '$index'));
    await fixture.information
        .loadAnnouncements(target: fixture.information.categories.last);
    await tester.pumpAndSettle();
    final lastCategory = find.text('公告分类名称 7');
    final edgeLeft = tester.getTopLeft(lastCategory).dx;
    final tabGesture =
        await tester.startGesture(tester.getCenter(lastCategory));
    await tabGesture.moveBy(const Offset(-25, 0));
    await tester.pump();
    await tabGesture.moveBy(const Offset(-70, 0));
    await tester.pump();
    expect(tester.getTopLeft(lastCategory).dx, closeTo(edgeLeft, 0.1));
    await tabGesture.up();
    await tester.pumpAndSettle();
    expect(fixture.information.selected, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('左滑切换超长分类名时分类条位置在拖动帧保持稳定', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [mmkvPreferenceProvider.overrideWithValue(_FakePreferences())],
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return MSXInheritedAppThemeWidget(
          theme: MSXAppThemeData.light(),
          greenUpRedDown: true,
          changeTheme: (_) {},
          changeUpDownColors: (_) {},
          child: const MaterialApp(
            locale: Locale('zh', 'CN'),
            supportedLocales: MSXLocalizations.supported,
            localizationsDelegates: MSXLocalizations.localizationsDelegates,
            home: _HomeFixture(shortScenario: true),
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final fixture = tester.state<_HomeFixtureState>(find.byType(_HomeFixture));
    // 模拟线上超长分类名：左滑切分类时不应带动上方胶囊条抖动。
    fixture.information.categories = const [
      MSXHomeAnnouncementCategory(id: 6, name: '连通研究院', slug: 'a'),
      MSXHomeAnnouncementCategory(id: 7, name: '产品功能', slug: 'b'),
      MSXHomeAnnouncementCategory(
        id: 8,
        name: 'MSX移动端应用性能提升与电池优化技巧',
        slug: 'c',
      ),
    ];
    final load = fixture.information.loadAnnouncements(
      target: fixture.information.categories.first,
    );
    fixture.pending.complete({
      'list': [
        {'uniqueId': '1', 'title': '当前分类公告', 'urlSlug': '1'},
      ],
    });
    await load;
    await tester.pumpAndSettle();
    fixture.scroll.jumpTo(510);
    await tester.pumpAndSettle();

    final selectedTab = find.text('连通研究院');
    final nextTab = find.text('产品功能');
    final selectedLeft = tester.getTopLeft(selectedTab).dx;
    final nextLeft = tester.getTopLeft(nextTab).dx;
    final content = find.text('当前分类公告');
    final gesture = await tester.startGesture(tester.getCenter(content));
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    expect(tester.getTopLeft(selectedTab).dx, closeTo(selectedLeft, 0.1));
    expect(tester.getTopLeft(nextTab).dx, closeTo(nextLeft, 0.1));
    await gesture.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(tester.getTopLeft(selectedTab).dx, closeTo(selectedLeft, 0.1));
    expect(tester.getTopLeft(nextTab).dx, closeTo(nextLeft, 0.1));
    await gesture.moveBy(const Offset(-80, 0));
    await tester.pump();
    expect(tester.getTopLeft(selectedTab).dx, closeTo(selectedLeft, 0.1));
    expect(tester.getTopLeft(nextTab).dx, closeTo(nextLeft, 0.1));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(fixture.information.category?.id, 7);
    expect(tester.getTopLeft(find.text('产品功能')).dx, closeTo(nextLeft, 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('未吸顶的空公告分类拖动时数据通知不会拉回页面', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [mmkvPreferenceProvider.overrideWithValue(_FakePreferences())],
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return MSXInheritedAppThemeWidget(
          theme: MSXAppThemeData.light(),
          greenUpRedDown: true,
          changeTheme: (_) {},
          changeUpDownColors: (_) {},
          child: const MaterialApp(
            locale: Locale('zh', 'CN'),
            supportedLocales: MSXLocalizations.supported,
            localizationsDelegates: MSXLocalizations.localizationsDelegates,
            home: _HomeFixture(shortScenario: true),
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final fixture = tester.state<_HomeFixtureState>(find.byType(_HomeFixture));
    final load = fixture.information
        .loadAnnouncements(target: fixture.information.categories.last);
    fixture.pending.complete({'list': []});
    await load;
    await tester.pumpAndSettle();
    fixture.scroll.jumpTo(250);
    await tester.pumpAndSettle();
    final empty = find.text('暂无内容');
    expect(empty, findsOneWidget);
    final gesture = await tester.startGesture(tester.getCenter(empty));
    await gesture.moveBy(const Offset(-25, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-70, 0));
    await tester.pump();
    final position = tester.getTopLeft(empty).dx;
    fixture.information.reloadNewsView();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getTopLeft(empty).dx, closeTo(position, 0.1));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(fixture.information.selected, 0);
    final firstCount = fixture.newsRequests.length;
    expect(firstCount, greaterThan(0));
    final secondGesture = await tester.startGesture(tester.getCenter(empty));
    await secondGesture.moveBy(const Offset(-25, 0));
    await tester.pump();
    await secondGesture.moveBy(const Offset(-70, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await secondGesture.up();
    await tester.pumpAndSettle();
    expect(fixture.newsRequests.length, firstCount);
    expect(tester.takeException(), isNull);
  });
}
