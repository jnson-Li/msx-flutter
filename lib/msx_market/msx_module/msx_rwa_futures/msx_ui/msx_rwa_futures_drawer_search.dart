import 'dart:async';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_popup_item.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_ui/msx_rwa_spot_drawer_search.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

/// RWA 合约弹层搜索历史，和现货、普通合约历史分开保存。
const String msxRwaFuturesDrawerSearchHistoryKey =
    'rwaFuturesDrawerSearchHistory';

/// 按交易对、标的、计价币、中英文名称和公司名过滤。空关键字返回全部。
/// 公司名覆盖 `company_name`、`company_name_zh`、`company_name_en`。
List<MSXFuturesQuotaListBean> msxFilterRwaFuturesDrawerSymbols(
  List<MSXFuturesQuotaListBean> symbols,
  String keyword,
) {
  final query = keyword.trim().toLowerCase().replaceAll('_', '');
  if (query.isEmpty) {
    return List<MSXFuturesQuotaListBean>.from(symbols);
  }
  return symbols.where((item) {
    return [
      item.symbol?.replaceAll('_', ''),
      item.baseCurrency,
      item.quoteCurrency,
      item.cnName,
      item.enName,
      item.companyName,
      item.companyNameZh,
      item.companyNameEn,
    ].any((value) => value?.toLowerCase().contains(query) == true);
  }).toList();
}

List<String> msxReadRwaFuturesDrawerSearchHistory() {
  return List<String>.from(
    MSXMMKVUtil.getStringList(msxRwaFuturesDrawerSearchHistoryKey) ?? const [],
  );
}

void msxWriteRwaFuturesDrawerSearchHistory(List<String> history) {
  MSXMMKVUtil.setStringList(msxRwaFuturesDrawerSearchHistoryKey, history);
}

void msxClearRwaFuturesDrawerSearchHistory() {
  MSXMMKVUtil.remove(msxRwaFuturesDrawerSearchHistoryKey);
}

/// RWA 合约详情弹层的搜索结果。空关键字展示最近查看，有关键字时过滤当前合约。
class MSXRwaFuturesDrawerSearch extends StatefulWidget {
  const MSXRwaFuturesDrawerSearch({
    super.key,
    required this.keyword,
    required this.tickerTag,
    this.onSelected,
    MSXRwaFuturesQuotaRepository? repository,
    MSXRwaFuturesStarRepository? stars,
  })  : _repository = repository,
        _stars = stars;

  final String keyword;
  final String tickerTag;
  final ValueChanged<String>? onSelected;
  final MSXRwaFuturesQuotaRepository? _repository;
  final MSXRwaFuturesStarRepository? _stars;

  @override
  State<MSXRwaFuturesDrawerSearch> createState() =>
      _MSXRwaFuturesDrawerSearchState();
}

class _MSXRwaFuturesDrawerSearchState extends State<MSXRwaFuturesDrawerSearch> {
  late final MSXRwaFuturesQuotaRepository _repository =
      widget._repository ?? MSXRwaFuturesQuotaRepository();
  late final MSXRwaFuturesStarRepository _stars =
      widget._stars ?? MSXRwaFuturesStarRepository();
  final MSXRwaDrawerSearchDebounce _searchQuery = MSXRwaDrawerSearchDebounce();
  Timer? _debounceTimer;
  List<MSXFuturesQuotaListBean> _catalog = const [];
  List<String> _history = const [];
  Set<String> _favorites = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _history = msxReadRwaFuturesDrawerSearchHistory();
    _loadCatalog();
    _onKeywordChanged(widget.keyword);
  }

  @override
  void didUpdateWidget(covariant MSXRwaFuturesDrawerSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.keyword != widget.keyword) {
      _onKeywordChanged(widget.keyword);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// 输入层立刻切到结果区；过滤内容等 250ms，和现货、合约搜索同一节奏。
  void _onKeywordChanged(String keyword) {
    _debounceTimer?.cancel();
    _searchQuery.setKeyword(keyword);
    if (!_searchQuery.isPending) {
      setState(() {});
      return;
    }
    _debounceTimer = Timer(msxRwaDrawerSearchDebounce, () {
      if (!mounted) {
        return;
      }
      setState(_searchQuery.commit);
    });
  }

  // 搜索先展示公共目录，再补收藏标记；关闭后不允许晚到请求写回页面。
  Future<void> _loadCatalog() async {
    try {
      final symbols = _repository.peekSymbols(plateId: msxRwaFuturesAllPlateId) ??
          await _repository.getSymbols(plateId: msxRwaFuturesAllPlateId);
      if (!mounted) return;
      // 搜索目录先展示，收藏状态随后补齐，不让私有请求阻塞公共币对选择。
      setState(() {
        _catalog = symbols;
        _loading = false;
      });
      final favorites = await _stars.symbols();
      if (!mounted) {
        return;
      }
      setState(() {
        _catalog = symbols;
        _favorites = favorites.toSet();
        _loading = false;
      });
    } catch (error, stackTrace) {
      logger.e('RWA合约弹层搜索加载失败', error: error, stackTrace: stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
      });
    }
  }

  void _select(String symbol) {
    final next = msxRememberRwaDrawerSearch(_history, symbol);
    msxWriteRwaFuturesDrawerSearchHistory(next);
    widget.onSelected?.call(symbol);
  }

  void _clearHistory() {
    msxClearRwaFuturesDrawerSearchHistory();
    setState(() {
      _history = const [];
    });
  }

  Future<void> _toggleFavorite(MSXFuturesQuotaListBean bean) async {
    final symbol = bean.symbol ?? '';
    if (symbol.isEmpty) {
      return;
    }
    final key = msxRwaFuturesSymbolKey(symbol);
    try {
      if (_favorites.contains(key)) {
        await _stars.remove(key);
      } else {
        await _stars.add(key);
      }
      eventBus
          .fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
      if (!mounted) {
        return;
      }
      setState(() {
        _favorites = {
          ..._favorites.where((item) => item != key),
          if (!_favorites.contains(key)) key,
        };
      });
    } catch (error, stackTrace) {
      logger.e('RWA合约弹层搜索收藏失败 symbol=$key',
          error: error, stackTrace: stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<MSXRwaFuturesQuotaPageController>(
      tag: widget.tickerTag,
    )) {
      return _content(context, const {});
    }
    final page =
        Get.find<MSXRwaFuturesQuotaPageController>(tag: widget.tickerTag);
    return Obx(() {
      final quotes = Map<String, MSXTickerModel>.from(page.tickers);
      return _content(context, quotes);
    });
  }

  Widget _content(BuildContext context, Map<String, MSXTickerModel> tickers) {
    if (_loading) {
      return const MSXSpotListSkeleton(showTabHeader: false, isPopup: true);
    }
    if (widget.keyword.trim().isEmpty) {
      return _buildHistory(context);
    }
    if (_searchQuery.appliedKeyword.trim().isEmpty) {
      return const MSXSpotListSkeleton(showTabHeader: false, isPopup: true);
    }
    return _buildResults(context, tickers);
  }

  /// 空关键字只保留最近查看。合约没有热门搜索接口，不展示热门区。
  Widget _buildHistory(BuildContext context) {
    if (_history.isEmpty) {
      return const MSXEmptyDataWidget(top: 90, isCenter: false);
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                    MsximageAsset.assetSvgMsxQuotaSearchHistoryDelete,
                  ),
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
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final symbol in _history) _historyChip(context, symbol),
            ],
          ),
        ],
      ),
    );
  }

  Widget _historyChip(BuildContext context, String symbol) {
    final title = symbol.replaceAll('_', '').toUpperCase();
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
        child: MSXPerpetualTagWidget(
          leftTitle: title,
          leftTextStyle: context.cvColors().textFirst.s12W500,
          rightTitle: context.l10n().market_future_swap_short,
        ),
      ),
    );
  }

  /// 有关键字时按名称过滤，行样式和弹层列表一致。
  Widget _buildResults(
    BuildContext context,
    Map<String, MSXTickerModel> tickers,
  ) {
    final symbols = msxFilterRwaFuturesDrawerSymbols(
      _catalog,
      _searchQuery.appliedKeyword,
    );
    if (symbols.isEmpty) {
      return const MSXEmptyDataWidget(top: 90, isCenter: false);
    }
    return ListView.builder(
      padding: EdgeInsets.only(
        top: 16,
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: symbols.length,
      itemBuilder: (context, index) {
        final bean = symbols[index];
        final key = msxRwaFuturesSymbolKey(bean.symbol);
        bean.isOptional = _favorites.contains(key);
        final ticker = tickers[key];
        if (ticker != null) {
          msxRwaFuturesWriteQuote(
            bean,
            close: ticker.close,
            changeRate: ticker.changeRate,
            volume: ticker.volume,
          );
        }
        return MSXRwaFuturesQuotaPopupItem(
          bean: bean,
          onTap: () => _select(bean.symbol ?? ''),
          onToggleFavorite: () => _toggleFavorite(bean),
        );
      },
    );
  }
}
