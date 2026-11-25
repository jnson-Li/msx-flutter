import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_notifications/msx_notification_detail_page.dart';
import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:async';
import 'msx_unified_search.dart';
import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_appbar_widget.dart';
import 'msx_search_default_view.dart';
import 'msx_search_favorite_update.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'msx_search_result_widgets.dart';
import 'msx_search_empty_state.dart';
import 'msx_search_futures_tickers.dart';

import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_rwa_search_items.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

typedef MSXSearchItemCallBack = void Function(MSXSearchItemUiData duration);
typedef MSXSearchOnChainItemCallBack = void Function(MSXOnChainQuotaModel);
typedef MSXSearchStockItemCallBack = void Function(MSXStocksMarketModel);

/// 搜索币种列表
class MSXSearchPage extends StatefulWidget {
  const MSXSearchPage({
    super.key,
    this.fromPageName = '',
    this.controllerTag = 'normal'
  });

  final String fromPageName;
  final String controllerTag;

  @override
  State<MSXSearchPage> createState() => MSXSearchPageState();
}

class MSXSearchPageState extends State<MSXSearchPage>
    with
        TickerProviderStateMixin,
        LifecycleAware,
        LifecycleMixin,
        MSXTickersListener {
  final TextEditingController controller = TextEditingController();
  late TabController _tabControllerSearchResult;

  final spotRepository = MSXSpotRepository();
  final _spotApiRepository = MSXSpotApiRepository();
  final _futuresQuotaRepository = MSXFuturesQuotaRepo();
  final _futuresCoreRepository = MSXFuturesCoreRepository();
  final _searchRepository = MSXSearchRepository();
  late MSXTickersRepo _tickersSpotRepository;
  late MSXTickersRepo _tickersRwaRepository;
  late final MSXSearchFuturesTickers _futuresTickers;
  final _futuresQuotesRevision = ValueNotifier<int>(0);
  late final MSXSearchPageViewModal _searchViewModal =
      createSearchViewModal();

  // 合约的行情数据
  List<MSXFuturesTickerModel>? futuresUTickers;
  List<MSXFuturesTickerModel>? futuresBTickers;
  List<MSXFuturesSymbolModel>? futuresUMarketConfig;

  //搜索结果现货列表
  List<MSXSearchItemUiData> searchResultSpotList = [];
  List<MSXSearchItemUiData> searchResultRwaList = [];

  List<MSXSpotMarketConfig>? spotMarketConfig;
  List<MSXLeverMarketConfig>? marginMarketConfig;

  List<MSXSpotTicker24h>? spotTickers;
  List<MSXSearchItemUiData> topHotList = [];

  List<MSXSpotSymbolStar>? _spotFavoriteList;
  List<MSXSpotSymbolStar>? _futuresFavoriteList;

  List<MSXFuturesSymbolModel>? futuresBMarketConfig;

  // 股票相关
  List<MSXStocksMarketModel> searchResultStocksList = [];
  List<MSXSpotMarketConfig>? stockMarketConfig;

  // 搜索历史数据
  List<MSXHomeSearchHistoryItem> _historyData = [];

  late final _searchSession = MSXUnifiedSearchSession(
    createUnifiedSearchRepository().search,
  );
  Timer? _searchDebounce;
  bool _searchLoading = false;
  bool _searchFailed = false;
  int _searchRenderVersion = 0;
  int _lastSearchTab = 0;
  int _historyMutationVersion = 0;
  MSXUnifiedSearchResult? _renderedSearchResult;
  Set<String> _renderedSearchTabs = {};

  @protected
  MSXUnifiedSearchRepository createUnifiedSearchRepository() =>
      MSXUnifiedSearchRepository();

  @protected
  MSXSearchPageViewModal createSearchViewModal() =>
      MSXSearchPageViewModal(_searchRepository, _spotApiRepository);

  @protected
  MSXNotificationsRepository createAnnouncementDetailRepository() =>
      MSXNotificationsRepository();

  List<String> get _searchTabs => [
    'all', 'spot_rwa', 'spot',
    'future',
    'mpoint', 'notice',
  ];

  //搜索结果杠杆列表
  List<MSXSearchItemUiData> searchResultMarginList = [];

  //搜索结果合约列表
  List<MSXSearchItemUiData> searchResultFuturesList = [];

  List<String> tabTitles = [];

  /// 行情仓库统一从此处创建，布局测试可替换为离线仓库，避免触发真实 WS。
  @protected
  MSXTickersRepo createSpotTickersRepository({String? scope}) =>
      MSXSpotTickersRepos(delegate: this, scope: scope);

  void _startWsFollow() {
    _tickersSpotRepository.startTickerFollow();
    _tickersRwaRepository.startTickerFollow();
    _futuresTickers.start();
  }

  @protected
  void stopWsFollow() {
    _tickersSpotRepository.stopTickerFollow();
    _tickersRwaRepository.stopTickerFollow();
    _futuresTickers.stop();
  }

  @override
  void initState() {
    super.initState();
    _tickersSpotRepository = createSpotTickersRepository();
    _tickersRwaRepository = createSpotTickersRepository(
      scope: msxRwaSpotTickersScope,
    );
    _futuresTickers = MSXSearchFuturesTickers(onChanged: _refreshFuturesQuotes);
    _configTabController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchInitData();
    });
  }


  // Tab 标识与本地化标题分离，点击、滑动和查看更多走同一缓存读取链路。
  void _configTabBarTitle() {
    tabTitles = [context.l10n().all, context.l10n().search_tab_rwa,
      context.l10n().cryptos,
      context.l10n().flutter_futures,
      context.l10n().news_m_point_title, context.l10n().home_announcement];
  }

  void _configTabController() {
    _tabControllerSearchResult = TabController(length: _searchTabs.length, vsync: this);
    _tabControllerSearchResult.addListener(_onSearchTabChanged);
  }

  void _onSearchTabChanged() {
    final index = _tabControllerSearchResult.index;
    if (index == _lastSearchTab) return;
    _lastSearchTab = index;
    if (controller.text.trim().isEmpty) return;
    _searchDebounce?.cancel();
    _loadUnifiedSearch();
  }

  @override
  void dispose() {
    stopWsFollow();
    _futuresTickers.dispose();
    _futuresQuotesRevision.dispose();
    _tabControllerSearchResult.dispose();
    controller.dispose();
    _searchDebounce?.cancel();
    _rememberKeyword(_searchSession.keyword);
    _searchSession.dispose();
    _searchRenderVersion++;
    super.dispose();
  }

  void safeSetState(VoidCallback fn) {
    if (!mounted) {
      return;
    }
    setState(fn);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 44,
          titleSpacing: 16,
          automaticallyImplyLeading: false,
          leading: null,
          title: MSXSearchAppbar(
            height: 32,
            cancelColor: context.cvColors().textThird,
            needCancel: true,
            controller: controller,
            onCancelTap: () => context.popHybrid(),
            hintText: context.l10n().search_input_hint_new,
            onChanged: (text) => _searchTextChanged(text),
          ),
        ),
        // 热门列表与搜索结果共用左右安全边界，避免报价和收藏被侧边状态区遮挡；
        // 顶部由 AppBar 处理，底部及键盘行为沿用原布局。
        body: SafeArea(
          top: false,
          bottom: false,
          child: controller.text.trim().isEmpty ? _buildSearchTop() : _buildSearchResult(),
        ),
      ),
    );
  }

  // 公告使用真实接口标题；观点字段尚未定义，仅接收有标题的条目。
  List<MSXSearchArticleData> _insightResults = const [];
  List<MSXSearchArticleData> _announcementResults = const [];

  Widget _buildSearchResult() {
    _configTabBarTitle();
    return MSXSearchResultsLayout(controller: _tabControllerSearchResult,
      labels: tabTitles, pages: [
        ValueListenableBuilder<int>(valueListenable: _futuresQuotesRevision,
          builder: (_, revision, child) => _allSearchResult()),
        _rwaSearchResult(),
        _spotSearchResult(),
        ValueListenableBuilder<int>(valueListenable: _futuresQuotesRevision,
          builder: (_, revision, child) => _futureSearchResult()),
        MSXSearchArticleList(items: _insightResults, keyword: controller.text,
          onTap: _openInsight),
        MSXSearchArticleList(items: _announcementResults, keyword: controller.text,
          onTap: _openAnnouncement),
      ].asMap().entries.map((entry) =>
        _searchBody(entry.value, _searchTabs[entry.key])).toList());
  }

  // 请求期间保留 Tab，支持继续切换分类；错误态允许按当前分类重试。
  Widget _searchBody(Widget child, String tab) {
    // 请求新分类时保留其他已呈现分类，切回缓存不必等待请求或加载页退场。
    if (_renderedSearchTabs.contains(tab)) {
      return child;
    }
    if (_searchLoading) {
      return const Center(child: MSXLogoLoadingIndicator());
    }
    if (_searchFailed) {
      return Center(child: TextButton(onPressed: _loadUnifiedSearch,
        child: Text(context.l10n().connection_failed_try_again)));
    }
    return child;
  }

  Widget _allSearchResult() {
    if (searchResultSpotList.isEmpty && searchResultRwaList.isEmpty &&
        searchResultFuturesList.isEmpty && _insightResults.isEmpty &&
        _announcementResults.isEmpty) { return const MSXSearchEmptyState(); }
    // 各类型最多预览三条，更多结果通过稳定分类标识切换 Tab，避免按显示文案定位。
    return ListView(children: [
      for (final group in [
        MapEntry('spot_rwa', MapEntry(context.l10n().search_tab_rwa, searchResultRwaList)),
        MapEntry('spot', MapEntry(context.l10n().cryptos, searchResultSpotList)),
        MapEntry('future', MapEntry(context.l10n().flutter_futures, searchResultFuturesList)),
      ]) MSXSearchGroupPreview(
        title: group.value.key,
        items: [for (final item in group.value.value) _marketResultRow(item,
          item.marketType == MSXKlineMarketType.spot || item.marketType == MSXKlineMarketType.stock
            ? _spotOnTap : _futureOnTap)],
        onMore: () => _tabControllerSearchResult.animateTo(_searchTabs.indexOf(group.key)),
      ),
      MSXSearchArticlePreview(title: context.l10n().news_m_point_title,
        items: _insightResults, keyword: controller.text,
        onTap: _openInsight,
        onMore: () => _tabControllerSearchResult.animateTo(_searchTabs.indexOf('mpoint'))),
      MSXSearchArticlePreview(title: context.l10n().home_announcement,
        items: _announcementResults, keyword: controller.text,
        onTap: _openAnnouncement,
        onMore: () => _tabControllerSearchResult.animateTo(_searchTabs.indexOf('notice'))),
      const SizedBox(height: 24),
    ]);
  }

  // 全部预览和麦点分类共用个人中心麦点的文章详情路由。
  void _openInsight(MSXSearchArticleData item) {
    final rawId = item.metadata['id'] ?? item.metadata['article_id'];
    final id = MSXNewsPointRouters.parseDetailId({'id': rawId?.toString() ?? ''});
    if (id == null) {
      XCMToast.message(context.l10n().set_failed);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    MSXNewsPointRouters.openDetail(context, id);
  }

  // 全部预览与公告分类复用通知的站内详情；优先传公告 uniqueId，兼容 id。
  // 不再依赖帮助中心路径字段；标识无效时保留搜索结果并提示。
  void _openAnnouncement(MSXSearchArticleData item) {
    final rawId = item.metadata['uniqueId'] ?? item.metadata['id'];
    final id = rawId is String || rawId is int ? rawId.toString().trim() : '';
    if (id.isEmpty || RegExp(r'[\x00-\x1f\x7f]').hasMatch(id)) {
      XCMToast.message(context.l10n().set_failed);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(context, MSXPerformancePageRoute(
      builder: (_) => MSXNotificationDetailPage(
        letterId: id,
        pageTitle: context.l10n().notification_important_announcements,
        repository: createAnnouncementDetailRepository(),
      ),
    ));
  }

  Widget _marketResultRow(MSXSearchItemUiData item, MSXSearchItemCallBack onTap) {
    return MSXSearchMarketResultRow(item: item, keyword: controller.text,
      pending: _favoriteUpdate.pending.contains(item.symbol),
      onTap: () => onTap(item),
      onFavorite: (selected) => _favoriteChangedFunc(item, selected));
  }

  Widget _rwaSearchResult() {
    if (searchResultRwaList.isEmpty) {
      return const MSXSearchEmptyState();
    }
    return _buildListItem(searchResultRwaList, onTap: _spotOnTap);
  }

  Widget _spotSearchResult() {
    if (searchResultSpotList.isEmpty) {
      return const MSXSearchEmptyState();
    }
    return _buildListItem(searchResultSpotList, onTap: _spotOnTap);
  }

  void _spotOnTap(MSXSearchItemUiData item) {
    _searchRepository.traceClick(symbol: item.symbol).then((value) {});
    FocusScope.of(context).requestFocus(FocusNode());
    context.push(MSXRouterManifest.kLineMainPageV2(
      type: item.marketType,
      symbol: item.symbol,
    ));
    MSXEventsTrackUtil.track(
      MSXSearchEvent.transactionPairsClick.name,
      properties: {
        'page_name': widget.fromPageName,
        'is_self_choose': item.isFavorites,
        'tradepair_name': item.symbol,
        'is_search_click': true,
        'search_keyword': controller.text,
      },
    );
  }

  Widget _futureSearchResult() {
    if (searchResultFuturesList.isEmpty) {
      return const MSXSearchEmptyState();
    }
    return _buildListItem(searchResultFuturesList, onTap: _futureOnTap);
  }

  void _futureOnTap(MSXSearchItemUiData item) {
    FocusScope.of(context).requestFocus(FocusNode());
    context.push(MSXRouterManifest.kLineMainPageV2(
      type: item.marketType,
      symbol: item.symbol,
    ));
    MSXEventsTrackUtil.track(
      MSXSearchEvent.transactionPairsClick.name,
      properties: {
        'page_name': widget.fromPageName,
        'is_self_choose': item.isFavorites,
        'tradepair_name': item.symbol,
        'is_search_click': true,
        'search_keyword': controller.text,
      },
    );
  }

  int _hotRequestId = 0;
  bool _hotLoading = true;

  // 首次进入立即显示骨架；返回页面刷新时保留已有热门，只接收最新请求。
  void _fetchData() async {
    final requestId = ++_hotRequestId;
    if (!_hotLoading) {
      setState(() => _hotLoading = true);
    }
    try {
      final items = await loadHotSearchItems();
      if (!mounted || requestId != _hotRequestId) return;
      topHotList = items;
      _refreshList();
    } catch (error) {
      debugPrint('Home hot search failed: ${error.runtimeType}');
    } finally {
      if (mounted && requestId == _hotRequestId) {
        setState(() => _hotLoading = false);
      }
    }
  }

  @protected
  Future<List<MSXSearchItemUiData>> loadHotSearchItems() =>
      _searchViewModal.fetchUnifiedHotSearchCoins();

  final _favoriteUpdate = MSXSearchFavoriteUpdate();

  // 默认搜索共用历史与热门列表，收藏沿用公开本地收藏及登录后的服务端收藏。
  Widget _buildSearchTop() {
    return MSXSearchDefaultView(
      history: _historyData,
      items: topHotList,
      hotLoading: _hotLoading,
      pendingSymbols: _favoriteUpdate.pending,
      onKeywordTap: (keyword) {
        controller.text = keyword;
        controller.selection = TextSelection.collapsed(offset: keyword.length);
        _searchTextChanged(keyword);
      },
      onClear: () {
        _historyMutationVersion++;
        _searchRepository.clearSearchHistory();
        safeSetState(() => _historyData.clear());
      },
      onTap: (item) {
        FocusScope.of(context).unfocus();
        context.push(MSXRouterManifest.kLineMainPageV2(
          type: item.marketType, symbol: item.symbol));
      },
      onFavorite: _favoriteChangedFunc,
    );
  }

  Widget _buildListItem(List<MSXSearchItemUiData> data,
      {required MSXSearchItemCallBack onTap}) {
    return ListView.builder(
      itemCount: data.length,
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (BuildContext context, int index) {
        final itemData = data[index];
        return _marketResultRow(itemData, onTap);
      },
    );
  }

  // 同一币对请求在途时忽略重复点击，成功后刷新收藏；失败保留原状态。
  void _favoriteChangedFunc(MSXSearchItemUiData itemData, bool selected) {
    _favoriteUpdate.run(
      symbol: itemData.symbol,
      save: () async {
        await _searchViewModal.setFavorites(marketType: itemData.marketType,
            isFavorites: selected, symbol: itemData.symbol);
      },
      onSuccess: () {
        if (!mounted) return;
        if (itemData.marketType == MSXKlineMarketType.stock ||
            itemData.marketType == MSXKlineMarketType.rwaFutures) {
          itemData.isFavorites = selected;
          // 行情推送可能替换行对象，更新当前列表中同一 RWA 币对，不能只改点击时的旧对象。
          for (final row in [...topHotList, ...searchResultRwaList, ...searchResultFuturesList]) {
            if (row.marketType == itemData.marketType &&
                row.symbol == itemData.symbol) {
              row.isFavorites = selected;
            }
          }
          eventBus.fire(MSXCollectEvent(page: itemData.marketType == MSXKlineMarketType.stock
              ? MSXRwaSpotStarRepository.eventPage
              : MSXRwaFuturesStarRepository.eventPage));
          safeSetState(() {});
          return;
        }
        final isSpot = itemData.marketType == MSXKlineMarketType.spot ||
            itemData.marketType == MSXKlineMarketType.margin;
        final favorites = isSpot
            ? (_spotFavoriteList ??= []) : (_futuresFavoriteList ??= []);
        favorites.removeWhere((value) => value.symbol == itemData.symbol);
        if (selected) favorites.add(MSXSpotSymbolStar(symbol: itemData.symbol));
        eventBus.fire(MSXCollectEvent(page: isSpot ? 'spotList' : 'futureList'));
        _refreshList();
      },
      onError: (error) {
        // 不记录请求体或异常内容，避免登录凭证进入日志；统一请求层展示错误。
        debugPrint('Search favorite update failed: ${error.runtimeType}');
      },
      onChanged: () => safeSetState(() {}),
    );
  }

  // 首页只记录输入关键词，点击行情结果或热门交易对不写入搜索历史。
  void _rememberKeyword(String keyword) {
    if (keyword.trim().isEmpty) return;
    _historyMutationVersion++;
    _historyData = msxRememberSearchKeyword(_historyData, keyword);
    _searchRepository.saveSearchHistory(_historyData);
  }

  // 输入变化立即失效旧请求，停稳后只请求当前分类；空输入返回原热门与历史。
  void _searchTextChanged(String text) {
    _searchDebounce?.cancel();
    if (text.trim().isEmpty) _rememberKeyword(_searchSession.keyword);
    _searchSession.setKeyword(text);
    _renderedSearchResult = null;
    _renderedSearchTabs = {};
    _searchRenderVersion++;
    safeSetState(() {
      _searchLoading = text.trim().isNotEmpty;
      _searchFailed = false;
      searchResultSpotList = [];
      searchResultRwaList = [];
      searchResultFuturesList = [];
      _insightResults = [];
      _announcementResults = [];
    });
    if (text.trim().isNotEmpty) {
      _searchDebounce = Timer(const Duration(milliseconds: 300), _loadUnifiedSearch);
    }
  }

  Future<void> _loadUnifiedSearch() async {
    if (!mounted || _searchSession.keyword.isEmpty) { return; }
    _rememberKeyword(_searchSession.keyword);
    final version = ++_searchRenderVersion;
    final tab = _searchTabs[_tabControllerSearchResult.index];
    // 已呈现的缓存直接复用，避免切 Tab 时再次等待收藏等依赖并闪出 loading。
    // 版本仍先递增，防止此前分类的迟到结果覆盖当前页面；空分类同样可复用。
    final cached = _searchSession.isLoaded(tab);
    if (cached && identical(_renderedSearchResult, _searchSession.result)) {
      safeSetState(() { _searchLoading = false; _searchFailed = false; });
      return;
    }
    safeSetState(() { _searchLoading = !cached; _searchFailed = false; });
    try {
      await _searchSession.ensure(tab);
      if (!mounted || version != _searchRenderVersion) return;
      final result = _searchSession.result;
      final renderedTabs = _searchTabs.where(_searchSession.isLoaded).toSet();
      final groups = result.groups;
      final spot = await _searchViewModal.unifiedItems('spot', groups['spot'] ?? [],
        favorites: {for (final row in _spotFavoriteList ?? <MSXSpotSymbolStar>[]) row.symbol ?? ''});
      final rwa = await _searchViewModal.unifiedItems('spot_rwa', groups['spot_rwa'] ?? [], favorites: {});
      final future = await _searchViewModal.unifiedItems('future', groups['future'] ?? [],
        favorites: {for (final row in _futuresFavoriteList ?? <MSXSpotSymbolStar>[]) row.symbol ?? ''});
      if (!mounted || version != _searchRenderVersion) return;
      // 麦点与公告的全部预览、分类列表共用发布时间映射，null 时不展示时间。
      List<MSXSearchArticleData> articles(String category) => [
        for (final row in groups[category] ?? <Map<String, dynamic>>[])
          if ((row['title']?.toString() ?? '').isNotEmpty)
            MSXSearchArticleData(title: row['title'].toString(),
              date: msxSearchPublishTime(row['publishTime']),
              metadata: row),
      ];
      safeSetState(() {
        _renderedSearchResult = result;
        _renderedSearchTabs = renderedTabs;
        searchResultSpotList = msxApplySearchTickerPrices(spot,
          _searchViewModal.livePrices, _searchViewModal.liveChanges);
        searchResultRwaList = msxApplySearchTickerPrices(rwa,
          _searchViewModal.livePrices, _searchViewModal.liveChanges);
        searchResultFuturesList = _futuresTickers.apply(future);
        _insightResults = articles('mpoint');
        _announcementResults = articles('notice');
        _searchLoading = false;
      });
    } catch (error) {
      if (!mounted || version != _searchRenderVersion) return;
      debugPrint('Unified search failed: ${error.runtimeType}');
      safeSetState(() { _searchLoading = false; _searchFailed = true; });
    }
  }

  // 旧版本的交易对记录只在读取时过滤；关键词历史不依赖行情配置或登录状态。
  void _fetchHistoryData() async {
    final historyVersion = _historyMutationVersion;
    try {
      final history = await _searchRepository.getSearchHistory();
      if (!mounted || historyVersion != _historyMutationVersion) return;
      safeSetState(() {
        _historyData = msxSearchKeywordHistory(history ?? []);
      });
    } catch (error) {
      debugPrint('Search history load failed: ${error.runtimeType}');
      if (!mounted || historyVersion != _historyMutationVersion) return;
      safeSetState(() => _historyData = []);
    }
  }

  void _fetchFuturesData() async {
    futuresUMarketConfig =
        await _futuresCoreRepository.getFuturesUMarketConfigList();
    futuresUTickers =
        await _futuresQuotaRepository.obtainFuturesTickersFromCache(
            typeApi: MSXKlineMarketType.uType.futuresTypeApi());
  }

  void _fetchFavoriteData() async {
    try {
      _futuresFavoriteList = await MSXFuturesQuotaRepo().getOptionalList();
      _spotFavoriteList = await MSXQuotaRepo().obtainOptionalList();
      await _searchViewModal.refreshRwaFavorites([
        ...topHotList, ...searchResultRwaList, ...searchResultFuturesList,
      ], currentItems: () => mounted ? [
        ...topHotList, ...searchResultRwaList, ...searchResultFuturesList,
      ] : []);
      _refreshList();
    } catch (error) {
      debugPrint('Search favorite load failed: ${error.runtimeType}');
    }
  }

  void fetchInitData() {
    if (!mounted) {
      return;
    }
    _fetchData();
    loadOtherInitialData();
  }

  @protected
  void loadOtherInitialData() {
    _fetchFuturesData();
    _fetchHistoryData();
    _fetchFavoriteData();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.active:
        fetchInitData();
        break;
      case LifecycleEvent.visible:
        _startWsFollow();
        break;
      case LifecycleEvent.invisible:
        stopWsFollow();
        break;
      default:
    }
  }

  void _refreshList() async {
    final hotItems = topHotList;
    final topNew = await _searchViewModal.resolveSpotFavoriteData(
            hotItems, _spotFavoriteList) ??
        [];
    final newSpotSearch = await _searchViewModal.resolveSpotFavoriteData(
            searchResultSpotList, _spotFavoriteList) ??
        [];

    final newMarginSearch = await _searchViewModal.resolveSpotFavoriteData(
            searchResultMarginList, _futuresFavoriteList) ??
        [];

    final newFuturesSearch = await _searchViewModal.resolveSpotFavoriteData(
            searchResultFuturesList, _futuresFavoriteList) ??
        [];
    safeSetState(() {
      // 异步刷新收藏期间，保留随后到达的热门列表或行情更新。
      if (identical(topHotList, hotItems)) topHotList = topNew;
      searchResultSpotList = newSpotSearch;
      searchResultMarginList = newMarginSearch;
      searchResultFuturesList = _futuresTickers.apply(newFuturesSearch);
    });
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) async {
    _searchViewModal.rememberTickerPrices(data);
    spotTickers = await spotRepository.tickers24hFromCache();
    // 搜索结果只用推送更新行情，不因行情推送重新请求热门搜索。
    topHotList = msxApplySearchTickerPrices(topHotList,
        _searchViewModal.livePrices, _searchViewModal.liveChanges);

    if (searchResultSpotList.isNotEmpty) {
      searchResultSpotList.forEachIndexed((index, element) {
        final newBean =
            data.firstOrNullWhere((e) => e.symbol == element.symbol);
        if (newBean != null) {
          searchResultSpotList[index] = MSXSearchItemUiData(
              element.marketType,
              element.symbol,
              element.marketName,
              newBean.close ?? element.price,
              newBean.changeRate?.toDouble() ?? element.ticker,
              element.marginNum,
              element.isFavorites,
              element.showIndex,
              element.showHotIcon,
              element.index,
              element.desc,
              element.imgUrl,
              '',
              '',
              contractType: element.contractType);
        }
      });
    }
    if (searchResultRwaList.isNotEmpty) {
      searchResultRwaList = msxApplySearchTickerPrices(
        searchResultRwaList,
        _searchViewModal.livePrices,
        _searchViewModal.liveChanges,
      );
    }
    if (searchResultMarginList.isNotEmpty) {
      searchResultMarginList.forEachIndexed((index, element) {
        final newBean =
            data.firstOrNullWhere((e) => e.symbol == element.symbol);
        if (newBean != null) {
          searchResultMarginList[index] = MSXSearchItemUiData(
              element.marketType,
              element.symbol,
              element.marketName,
              newBean.close ?? element.price,
              newBean.changeRate?.toDouble() ?? element.ticker,
              element.marginNum,
              element.isFavorites,
              element.showIndex,
              element.showHotIcon,
              element.index,
              element.desc,
              element.imgUrl,
              '',
              '',
              contractType: element.contractType);
        }
      });
    }
    _refreshList();
  }

  // 合约行情只刷新两个展示合约结果的区域，不触发搜索请求或收藏查询。
  void _refreshFuturesQuotes() {
    if (!mounted || searchResultFuturesList.isEmpty) return;
    searchResultFuturesList = _futuresTickers.apply(searchResultFuturesList);
    _futuresQuotesRevision.value++;
  }

  @override
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    _futuresTickers.didReceiveFuturesTickersData(data, type);
  }
}
