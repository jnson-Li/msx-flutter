import 'dart:async';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_pair.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_controller/msx_rwa_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_drawer_search_widget.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_popup_item.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 按交易对、展示名、基础币、计价币和公司名过滤，空关键字返回全部有效交易对。
/// 公司名覆盖 `lang_company_name`、`company_name`、`company_name_zh`、`company_name_en`。
List<MSXSpotMarketConfig> msxFilterRwaDrawerSymbols(
  List<MSXSpotMarketConfig> symbols,
  String keyword,
) {
  final query = keyword.trim().toLowerCase();
  return symbols.where((item) {
    if (item.symbol == null) {
      return false;
    }
    if (query.isEmpty) {
      return true;
    }
    return [
      item.symbol,
      item.displayName,
      item.baseCurrency,
      item.quoteCurrency,
      item.langCompanyName,
      item.companyName,
      item.companyNameZh,
      item.companyNameEn,
    ].any((value) => value?.toLowerCase().contains(query) == true);
  }).toList();
}

/// RWA 抽屉搜索历史和现货历史分开存，避免点过的美股出现在币币弹窗里。
const String msxRwaDrawerSearchHistoryKey = 'rwaSpotDrawerSearchHistory';

const int msxRwaDrawerSearchHistoryLimit = 8;

/// 新搜索插到最前，重复项只保留一份，最多 8 条，和现货抽屉一致。
List<String> msxRememberRwaDrawerSearch(List<String> history, String symbol) {
  final key = msxRwaSpotSymbolKey(symbol).trim();
  if (key.isEmpty) {
    return List<String>.from(history);
  }
  final next = <String>[
    key,
    for (final item in history)
      if (msxRwaSpotSymbolKey(item) != key) item,
  ];
  if (next.length <= msxRwaDrawerSearchHistoryLimit) {
    return next;
  }
  return next.sublist(0, msxRwaDrawerSearchHistoryLimit);
}

/// 热门按接口顺序取当前 RWA 交易对。
/// 接口里没有、或标的和报价不完整的币对不展示，避免名称变成单独的 `/`。
List<MSXSpotMarketConfig> msxRwaDrawerHotConfigs(
  List<MSXSpotMarketConfig> symbols,
  List<String> hotSymbols,
) {
  final byKey = <String, MSXSpotMarketConfig>{
    for (final item in symbols)
      if (msxRwaSpotSymbolKey(item.symbol).isNotEmpty)
        msxRwaSpotSymbolKey(item.symbol): item,
  };
  final configs = <MSXSpotMarketConfig>[];
  for (final symbol in hotSymbols) {
    final config = byKey[msxRwaSpotSymbolKey(symbol)];
    if (config == null ||
        !msxSearchPairIsDisplayable(
          base: config.baseCurrency,
          quote: config.quoteCurrency,
        )) {
      continue;
    }
    configs.add(config);
  }
  return configs;
}

List<String> msxReadRwaDrawerSearchHistory() {
  return List<String>.from(
    MSXMMKVUtil.getStringList(msxRwaDrawerSearchHistoryKey) ?? const [],
  );
}

void msxWriteRwaDrawerSearchHistory(List<String> history) {
  MSXMMKVUtil.setStringList(msxRwaDrawerSearchHistoryKey, history);
}

void msxClearRwaDrawerSearchHistory() {
  MSXMMKVUtil.remove(msxRwaDrawerSearchHistoryKey);
}

/// 与现货抽屉搜索的等待时间相同，输入停稳后再刷新结果。
const Duration msxRwaDrawerSearchDebounce = Duration(milliseconds: 250);

/// 切换一条搜索结果的收藏标记。空交易对保持原集合。
Set<String> msxNextRwaSpotSearchFavorites(Set<String> current, String symbol) {
  final key = msxRwaSpotSymbolKey(symbol);
  if (key.isEmpty) {
    return Set<String>.from(current);
  }
  if (current.contains(key)) {
    return {
      for (final item in current)
        if (item != key) item,
    };
  }
  return {...current, key};
}

/// 空关键字立即回到热门；非空关键字先挂起，防抖结束再交给结果列表。
class MSXRwaDrawerSearchDebounce {
  String appliedKeyword = '';
  String _pending = '';

  /// 已有输入但结果关键字还没跟上，结果列表应继续显示上一次提交的内容。
  bool get isPending =>
      _pending.trim().isNotEmpty && appliedKeyword != _pending;

  void setKeyword(String keyword) {
    if (keyword.trim().isEmpty) {
      _pending = '';
      appliedKeyword = '';
      return;
    }
    _pending = keyword;
  }

  void commit() {
    appliedKeyword = _pending;
  }
}

/// RWA 弹窗搜索层。空关键字展示最近查看和热门，有关键字时只展示过滤结果。
class MSXRwaSpotDrawerSearch extends StatefulWidget {
  const MSXRwaSpotDrawerSearch({
    super.key,
    required this.keyword,
    required this.symbols,
    required this.tickerTag,
    this.onSelected,
    this.stars,
  });

  final String keyword;
  final List<MSXSpotMarketConfig> symbols;
  final String tickerTag;
  final ValueChanged<String>? onSelected;
  final MSXRwaSpotStarRepository? stars;

  @override
  State<MSXRwaSpotDrawerSearch> createState() => _MSXRwaSpotDrawerSearchState();
}

class _MSXRwaSpotDrawerSearchState extends State<MSXRwaSpotDrawerSearch> {
  List<String> _history = const [];
  List<String> _hotSymbols = const [];
  bool _hotLoading = true;
  Set<String> _favorites = {};
  int _favoriteLoad = 0;
  late final MSXRwaSpotStarRepository _stars;
  StreamSubscription<MSXCollectEvent>? _favoriteSubscription;
  final MSXRwaDrawerSearchDebounce _searchQuery = MSXRwaDrawerSearchDebounce();
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _stars = widget.stars ?? MSXRwaSpotStarRepository();
    _history = msxReadRwaDrawerSearchHistory();
    _favoriteSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == MSXRwaSpotStarRepository.eventPage) {
        _loadFavorites();
      }
    });
    _loadFavorites();
    _loadHot();
    _onKeywordChanged(widget.keyword);
  }

  @override
  void didUpdateWidget(covariant MSXRwaSpotDrawerSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.keyword != widget.keyword) {
      _onKeywordChanged(widget.keyword);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _favoriteSubscription?.cancel();
    super.dispose();
  }

  /// 读当前 RWA 现货自选，搜索行星标和板块列表使用同一份收藏。
  Future<void> _loadFavorites() async {
    final generation = ++_favoriteLoad;
    try {
      final favorites = await _stars.symbols();
      if (!mounted || generation != _favoriteLoad) {
        return;
      }
      setState(() {
        _favorites = favorites.toSet();
      });
    } catch (error, stackTrace) {
      logger.e('RWA现货弹层搜索收藏加载失败', error: error, stackTrace: stackTrace);
    }
  }

  /// 搜索行收藏。成功后刷新本层星标，并通知板块列表同步。
  Future<void> _toggleFavorite(String symbol) async {
    final key = msxRwaSpotSymbolKey(symbol);
    if (key.isEmpty) {
      return;
    }
    final removing = _favorites.contains(key);
    try {
      if (removing) {
        await _stars.remove(key);
      } else {
        await _stars.add(key);
      }
    } catch (error, stackTrace) {
      logger.e('RWA现货弹层搜索收藏失败 symbol=$key',
          error: error, stackTrace: stackTrace);
      return;
    }
    // 丢掉切换前已发出的加载，避免旧自选列表把刚点亮的星标盖掉。
    _favoriteLoad++;
    eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
    if (!mounted) {
      return;
    }
    setState(() {
      _favorites = msxNextRwaSpotSearchFavorites(_favorites, symbol);
    });
  }

  /// 输入层立刻切换热门或结果区；结果内容等 250ms，和现货搜索同一节奏。
  void _onKeywordChanged(String keyword) {
    _debounceTimer?.cancel();
    _searchQuery.setKeyword(keyword);
    if (!_searchQuery.isPending) {
      return;
    }
    _debounceTimer = Timer(msxRwaDrawerSearchDebounce, () {
      if (!mounted) {
        return;
      }
      setState(_searchQuery.commit);
    });
  }

  /// 热门走和现货抽屉同一个接口，用 assetType 只取 RWA。
  Future<void> _loadHot() async {
    try {
      final hots = await MSXSearchRepository().getHotCoinItems(
        assetType: msxRwaSpotAssetType,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _hotSymbols = [
          for (final item in hots ?? const <MSXHotCoinItem>[])
            if ((item.marketName ?? '').trim().isNotEmpty) item.marketName!,
        ];
        _hotLoading = false;
      });
    } catch (error, stackTrace) {
      logger.e('RWA现货抽屉热门搜索失败', error: error, stackTrace: stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _hotLoading = false;
      });
    }
  }

  void _select(String symbol) {
    final next = msxRememberRwaDrawerSearch(_history, symbol);
    msxWriteRwaDrawerSearchHistory(next);
    widget.onSelected?.call(symbol);
  }

  void _clearHistory() {
    msxClearRwaDrawerSearchHistory();
    setState(() {
      _history = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<MSXRwaSpotQuotaPageController>(
        tag: widget.tickerTag)) {
      return _content(context, const {});
    }
    final page = Get.find<MSXRwaSpotQuotaPageController>(tag: widget.tickerTag);
    // 必须在 Obx 里读取 RxMap 的内容。只把 map 对象传进去，GetX 认为没有观察任何变量。
    return Obx(() {
      final quotes = Map<String, MSXTickerModel>.from(page.tickers);
      return _content(context, quotes);
    });
  }

  Widget _content(BuildContext context, Map<String, MSXTickerModel> tickers) {
    if (widget.keyword.trim().isEmpty) {
      return _buildTop(context, tickers);
    }
    // 第一次输入还没有可展示的结果时用骨架，避免把等待中的搜索显示成无数据。
    if (_searchQuery.appliedKeyword.trim().isEmpty) {
      return const MSXSpotListSkeleton(showTabHeader: false, isPopup: true);
    }
    return _buildResults(context, tickers);
  }

  /// 空搜索：最近查看 chips，下面是热门标题和带序号的行情行。布局对齐现货搜索层。
  Widget _buildTop(BuildContext context, Map<String, MSXTickerModel> tickers) {
    if (_hotLoading) {
      return const MSXSpotListSkeleton(showTabHeader: false, isPopup: true);
    }
    final hot = msxRwaDrawerHotConfigs(widget.symbols, _hotSymbols);
    // 没有历史也没有热门时，用和现货、合约列表一样的空态，避免只剩「热门搜索」标题。
    if (_history.isEmpty && hot.isEmpty) {
      return const MSXEmptyDataWidget(top: 90, isCenter: false);
    }
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
      child: CustomScrollView(
        shrinkWrap: true,
        primary: false,
        slivers: [
          if (_history.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(child: _historySection(context)),
            ),
          if (hot.isNotEmpty)
            SliverPersistentHeader(
              pinned: true,
              delegate: MSX_PinnedHeaderDelegate(
                height: 48,
                child: Container(
                  padding: const EdgeInsets.only(
                      left: 16, right: 16, top: 16, bottom: 8),
                  alignment: Alignment.centerLeft,
                  color: context.cvColors().layerModel,
                  child: Text(
                    context.l10n().search_tob_tab,
                    style: context
                        .cvColors()
                        .textFirst
                        .s16W500
                        .copyWith(height: 1.5),
                  ),
                ),
              ),
            ),
          if (hot.isNotEmpty)
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _row(
                  context,
                  hot[index],
                  index,
                  tickers,
                  showRank: true,
                ),
                childCount: hot.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ),
        ],
      ),
    );
  }

  Widget _historySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n().lasted_look,
                style: context.cvColors().textFirst.s16W500,
              ),
            ),
            InkWell(
              onTap: _clearHistory,
              child: SvgPicture.asset(
                width: 20,
                height: 20,
                context.assetNoDark(
                    MsximageAsset.assetSvgMsxQuotaSearchHistoryDelete),
                colorFilter: ColorFilter.mode(
                  context.cvColors().textThird,
                  BlendMode.srcATop,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 8,
          children: [
            for (final symbol in _history) _historyChip(context, symbol),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// 标签按文字收缩。Container 设 alignment 会在 Wrap 里被拉满一行，和现货历史标签不一致。
  Widget _historyChip(BuildContext context, String symbol) {
    return InkWell(
      onTap: () => _select(symbol),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border.all(color: context.cvColors().borderSubtle, width: 1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _historyTitle(symbol),
              style: context.cvColors().textFirst.s12W500,
            ),
          ],
        ),
      ),
    );
  }

  String _historyTitle(String symbol) {
    for (final config in widget.symbols) {
      if (msxRwaSpotSymbolKey(config.symbol) != msxRwaSpotSymbolKey(symbol)) {
        continue;
      }
      final name = config.displayName?.trim();
      if (name != null && name.isNotEmpty) {
        return name;
      }
      break;
    }
    final base = symbol.split('_').first.trim();
    return base.isEmpty ? symbol : base.toUpperCase();
  }

  /// 有关键字时不再展示热门。列表边距、滚动和空态与现货搜索结果一致。
  Widget _buildResults(
      BuildContext context, Map<String, MSXTickerModel> tickers) {
    final symbols =
        msxFilterRwaDrawerSymbols(widget.symbols, _searchQuery.appliedKeyword);
    if (symbols.isEmpty) {
      return const MSXEmptyDataWidget(top: 90, isCenter: false);
    }
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        child: ListView.builder(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: symbols.length,
          shrinkWrap: true,
          physics: const AlwaysScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            return _row(context, symbols[index], index, tickers,
                showRank: false);
          },
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    MSXSpotMarketConfig config,
    int index,
    Map<String, MSXTickerModel> tickers, {
    required bool showRank,
  }) {
    final symbol = config.symbol;
    if (symbol == null || symbol.isEmpty) {
      return const SizedBox.shrink();
    }
    final bean = MSXSpotQuotaListModel(
      symbol: symbol,
      baseCurrency: config.baseCurrency,
      quoteCurrency: config.quoteCurrency,
      pricePrecision: config.pricePrecision,
      baseCurrencyDisplayName: config.displayName?.split('/').first ??
          config.baseCurrency?.toUpperCase(),
      quoteCurrencyDisplayName: config.quoteCurrency?.toUpperCase(),
      companyNameZh: config.companyNameZh,
      companyNameEn: config.companyNameEn,
    );
    final key = msxRwaSpotSymbolKey(symbol);
    final ticker = tickers[key];
    if (ticker != null) {
      msxRwaSpotWriteQuote(
        bean,
        close: ticker.close,
        changeRate: ticker.changeRate,
        volume: ticker.volume,
        openPrice: null,
      );
    }
    bean.isOptional = _favorites.contains(key);
    // 关键字结果对齐合约搜索行，展示收藏星；热门区继续展示排名。
    return MSXSpotQuotaPopupItem(
      bean: bean,
      index: index,
      isShowRank: showRank,
      showFavorite: !showRank,
      controller: null,
      convertCoinUnit: null,
      onTap: () => _select(symbol),
      onSelectOptional: () => _toggleFavorite(symbol),
    );
  }
}
