import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_vajra_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_ad_banner_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_un_login_top_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_favorites.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_fav_spot_empty_item.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_body_layout.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

// 仅提供真实推荐视图所需的数据，隔离控制器基类的旧股票订阅与缓存初始化。
class _OfflineRanking extends GetxController
    implements MSXMarketRankingListController {
  @override
  int subTabIndex = 0;
  @override
  int subTabIndexFor(int mainIndex) => subTabIndex;
  @override
  Future<void> saveSubTabIndex(int mainIndex, int subIndex) async {
    subTabIndex = subIndex;
  }

  @override
  void retryHomeMarket() {}
  @override
  bool spotFavoriteSettled = true;
  @override
  bool spotFavoriteFailed = false;
  @override
  bool isSpotOptionalEmpty = true;
  @override
  List<MSXSpotQuotaListModel> spotOptionListData = [];
  @override
  List<String> addToOptionalSymbolList = [];
  @override
  bool get rwaSpotFavoriteReady => true;
  @override
  bool get rwaSpotFavoriteFailed => false;
  @override
  bool get isRwaSpotOptionalEmpty => true;
  @override
  List<MSXSpotQuotaListModel> get rwaSpotOptionListData => spotOptionListData;
  @override
  List<String> get addRwaSpotToOptionalSymbolList => addToOptionalSymbolList;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OfflineVajra extends MSXVajraCardController {
  @override
  Future<void> loadCustomVajra(BuildContext context) async {
    customVajras.assignAll(List.generate(
        5,
        (i) => MSXHomeVajraViewItem(
              id: i,
              name: '快捷入口名称$i',
              link: 'test/$i',
            )));
    isLoaded.value = true;
  }
}

void main() {
  setUpAll(() async => Lokalise.initMock());
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
  });
  tearDown(Get.reset);

  testWidgets('首页正文随侧边安全区收窄，滚动与下拉刷新后边界不变且 TabBar 全宽', (tester) async {
    await tester.binding.setSurfaceSize(const Size(466, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final scroll = ScrollController();
    final refresh = RefreshController();
    addTearDown(scroll.dispose);
    addTearDown(refresh.dispose);
    final logic = Get.put<MSXMarketRankingListController>(_OfflineRanking()
      ..subTabIndex = 0
      ..spotFavoriteSettled = true
      ..isSpotOptionalEmpty = true
      ..spotOptionListData = [
        for (final name in ['AAPL', 'GOOGL'])
          MSXSpotQuotaListModel(
            symbol: '${name}_USDT',
            baseCurrency: name,
            baseCurrencyDisplayName: '$name.M',
            quoteCurrency: 'USDT',
            close: '325.78',
            cr: '-5.24%',
          ),
      ]);
    var refreshes = 0;

    for (final padding in const [
      EdgeInsets.only(right: 84, bottom: 34),
      EdgeInsets.only(left: 64, bottom: 34),
      EdgeInsets.only(left: 20, right: 64, bottom: 34),
      EdgeInsets.only(right: 146, bottom: 34),
      EdgeInsets.only(bottom: 34),
    ]) {
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(
                size: const Size(466, 900),
                padding: padding,
                viewPadding: padding),
            child: Scaffold(
              body: ColoredBox(
                key: const ValueKey('full-background'),
                color: Colors.white,
                child: MSXHomeBodyLayout(
                  child: SmartRefresher(
                    controller: refresh,
                    scrollController: scroll,
                    onRefresh: () {
                      refreshes++;
                      refresh.refreshCompleted();
                    },
                    child: SingleChildScrollView(
                      child: Column(key: const ValueKey('content'), children: [
                        const MSXHomeUnLoginTopView(),
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: MSXRankingListFavorites()),
                        const SizedBox(height: 400),
                      ]),
                    ),
                  ),
                ),
              ),
              bottomNavigationBar: MSXHomeNavBarWidget(
                tabs: List.generate(
                    5,
                    (i) => MSXNavItemData(
                          path:
                              MsximageAsset.assetSvgMsxIconsNavTabHomeInactive,
                          activePath:
                              MsximageAsset.assetSvgMsxIconsNavTabHomeActive,
                          label: 'Tab $i',
                        )),
                currentIndex: 0,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      scroll.jumpTo(0);
      await tester.pump();
      final content = tester.getRect(find.byKey(const ValueKey('content')));
      expect(content.left, padding.left);
      expect(content.right, 466 - padding.right);
      expect(
          tester.getSize(find.byKey(const ValueKey('full-background'))).width,
          466);
      final gift = tester.getRect(find.byType(MSXHomeUnLoginTopView));
      expect(gift.width, content.width);
      final artwork = find.byKey(const ValueKey('home_promo_artwork_viewport'));
      final artworkRect = tester.getRect(artwork);
      expect(artworkRect.width, gift.width);
      expect(
        artworkRect.height,
        closeTo(
          (artworkRect.width - 48) / MSXHomeUnLoginTopView.promoImageAspectRatio + 8,
          1.0,
        ),
      );
      expect(artworkRect.center.dx, closeTo(gift.center.dx, 0.001));
      final l10n = Lt.of(tester.element(find.byType(MSXHomeUnLoginTopView)));
      final loginLabel = find.text(l10n.home_login_regiser);
      expect(loginLabel, findsOneWidget);
      final rect = tester.getRect(loginLabel);
      expect(rect.left, greaterThanOrEqualTo(content.left));
      expect(rect.right, lessThanOrEqualTo(content.right));
      // 网格在父级收窄后仍保持完整高度，字号和报价不会被裁切。
      final cards = find.byType(MSXHomeFavSpotEmptyItem);
      expect(cards, findsNWidgets(2));
      for (final element in cards.evaluate()) {
        expect(tester.getSize(find.byWidget(element.widget)).height, 86);
      }
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pump();
      final afterScroll = tester.getRect(find.byKey(const ValueKey('content')));
      expect(afterScroll.left, content.left);
      expect(afterScroll.width, content.width);
      scroll.jumpTo(0);
      refresh.requestRefresh();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getRect(find.byKey(const ValueKey('content'))).right,
          content.right);
      expect(tester.getSize(find.byType(MSXHomeNavBarWidget)),
          const Size(466, 86));
      expect(tester.getRect(find.byType(MSXHomeTabWidget).last).right, 466);
      expect(tester.takeException(), isNull);
    }
    expect(refreshes, greaterThan(0));
    expect(logic.spotOptionListData, hasLength(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('快捷入口和 Banner 加载态按正文宽度收缩', (tester) async {
    await tester.binding.setSurfaceSize(const Size(466, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Get.put<MSXVajraCardController>(_OfflineVajra());
    for (final right in [0.0, 84.0, 146.0]) {
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
              size: const Size(466, 900),
              padding: EdgeInsets.only(right: right)),
          child: const Scaffold(
              body: MSXHomeBodyLayout(
            child: Column(children: [
              MSXHomeVajraView(),
              MSXHomeAdBannerViewLoadingView()
            ]),
          )),
        ),
      ));
      await tester.pump();
      final list = find.descendant(
          of: find.byType(MSXHomeVajraView), matching: find.byType(ListView));
      expect(tester.getSize(list).width, 466 - right - 24);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
