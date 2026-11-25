import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_default_view.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_result_widgets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';

class _OfflineTickers implements MSXTickersRepo {
  int starts = 0;
  int stops = 0;

  @override
  void startTickerFollow() {
    starts++;
  }

  @override
  void stopTickerFollow() {
    stops++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 保留真实页面与列表构建，仅替换初始化数据和行情生命周期，隔离 HTTP/WS。
class _OfflineSearchPage extends MSXSearchPage {
  const _OfflineSearchPage({super.key});

  @override
  MSXSearchPageState createState() => _OfflineSearchState();
}

class _OfflineSearchState extends MSXSearchPageState {
  final repositories = <_OfflineTickers>[];

  @override
  MSXTickersRepo createSpotTickersRepository({String? scope}) {
    final repository = _OfflineTickers();
    repositories.add(repository);
    return repository;
  }

  void showResults(bool show) {
    setState(() {
      controller.text = show ? 'BTC' : '';
      searchResultSpotList = show ? List.of(topHotList) : [];
    });
  }

  @override
  void fetchInitData() {
    setState(() {
      topHotList = [
        MSXSearchItemUiData(
            MSXKlineMarketType.spot,
            'BTCUSDT',
            'BTC/USDT',
            '77032.01',
            null,
            '',
            false,
            true,
            false,
            0,
            'Bitcoin',
            null,
            null,
            null),
      ];
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    // 布局测试不启动行情订阅，数据由 fetchInitData 固定提供。
  }
}

void main() {
  setUpAll(() async => Lokalise.initMock());

  testWidgets('真实搜索页热门列表与结果页响应左右安全区，价格和收藏保持可见', (tester) async {
    await tester.binding.setSurfaceSize(const Size(466, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey<_OfflineSearchState>();

    for (final padding in const [
      EdgeInsets.only(right: 84),
      EdgeInsets.only(left: 64),
      EdgeInsets.only(left: 20, right: 64),
      EdgeInsets.zero,
    ]) {
      await tester.pumpWidget(MaterialApp(
        navigatorObservers: [LifecycleObserver()],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(size: const Size(466, 800), padding: padding),
          child: _OfflineSearchPage(key: key),
        ),
      ));
      await tester.pumpAndSettle();
      // 直接切换输入状态，避免触发真实搜索请求；仍使用页面本身的分支和结果组件。
      key.currentState!.showResults(false);
      await tester.pumpAndSettle();
      final list = tester.getRect(find.byType(MSXSearchDefaultView));
      expect(list.left, padding.left);
      expect(list.right, 466 - padding.right);
      final price = tester.getRect(find.text('77032.01'));
      final favorite =
          tester.getRect(find.byKey(const ValueKey('search-favorite-BTCUSDT')));
      expect(price.right, lessThanOrEqualTo(list.right));
      expect(favorite.right, list.right - 16);
      expect(favorite.left, greaterThanOrEqualTo(list.left));

      key.currentState!.showResults(true);
      await tester.pumpAndSettle();
      final results = tester.getRect(find.byType(MSXSearchResultsLayout));
      expect(results.left, padding.left);
      expect(results.right, 466 - padding.right);
      final resultPrice = tester.getRect(find.text('77032.01').first);
      final resultFavorite = tester.getRect(
          find.byKey(const ValueKey('search-result-favorite-BTCUSDT')).first);
      expect(resultPrice.right, lessThanOrEqualTo(results.right));
      expect(resultFavorite.right, results.right - 16);
      expect(tester.takeException(), isNull);
    }
    final repositories = key.currentState!.repositories;
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(repositories, hasLength(2));
    for (final repository in repositories) {
      expect(repository.starts, 0);
      expect(repository.stops, 1);
    }
    expect(tester.takeException(), isNull);
  });
}
