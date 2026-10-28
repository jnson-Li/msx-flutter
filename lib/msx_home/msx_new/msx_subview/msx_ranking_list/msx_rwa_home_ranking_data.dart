import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 合约新币时间窗，和行情页最新上线一致：30 天。
const int msxHomeNewestWindowMs = 30 * 24 * 60 * 60 * 1000;

/// 榜单输入还没到时，空结果只是还在加载，继续用上一份（首次通常是 null，界面保持骨架屏）。
/// 这次已经算出条目，或对应行情已经就绪，才把结果交给界面。就绪后的空列表才是暂无数据。
List<MSXHomeListWidgetModel>? msxHomeRankingSnapshot({
  required List<MSXHomeListWidgetModel>? current,
  required List<MSXHomeListWidgetModel>? next,
  required bool sourceReady,
}) {
  if (next == null) {
    return current;
  }
  if (next.isNotEmpty || sourceReady) {
    return next;
  }
  return current;
}

/// 上线时间落在最近 30 天且不晚于当前时间。没有上线时间时保留，和合约最新板块一致。
bool msxHomeFuturesOnboardInNewestWindow({
  required int? onboardDate,
  required int now,
}) {
  if (onboardDate == null) {
    return true;
  }
  if (onboardDate < now - msxHomeNewestWindowMs) {
    return false;
  }
  if (onboardDate > now) {
    return false;
  }
  return true;
}

/// 首页自选有收藏时最多展示的条数，和币币自选一致。
const int msxHomeFavoriteFilledLimit = 8;

/// 首页自选空态推荐条数，和币币自选一致。
const int msxHomeFavoriteEmptyLimit = 6;

/// RWA 现货首页榜单。排序规则与币币现货榜单相同，数据来自 RWA 行情。
class MSXRwaHomeSpotRanks {
  const MSXRwaHomeSpotRanks({
    required this.hot,
    required this.up,
    required this.down,
    required this.newest,
  });

  final List<MSXHomeListWidgetModel> hot;
  final List<MSXHomeListWidgetModel> up;
  final List<MSXHomeListWidgetModel> down;
  final List<MSXHomeListWidgetModel> newest;
}

/// RWA 合约首页榜单。热门、涨幅、跌幅与币币合约相同；合约没有新币榜。
class MSXRwaHomeFuturesRanks {
  const MSXRwaHomeFuturesRanks({
    required this.hot,
    required this.up,
    required this.down,
    required this.newest,
  });

  final List<MSXHomeListWidgetModel> hot;
  final List<MSXHomeListWidgetModel> up;
  final List<MSXHomeListWidgetModel> down;
  final List<MSXHomeListWidgetModel> newest;
}

/// 自选展示切片。没有收藏时 [isOptionalEmpty] 为 true，列表是推荐。
class MSXRwaHomeFavoriteSlice<T> {
  const MSXRwaHomeFavoriteSlice({
    required this.isOptionalEmpty,
    required this.items,
  });

  final bool isOptionalEmpty;
  final List<T> items;
}

/// 用 RWA 现货行情排首页榜。只收完全展示的交易对，在线榜按成交额或涨跌幅截断。
MSXRwaHomeSpotRanks msxRwaHomeRankSpotMarkets({
  required List<MSXSpotQuotaListModel> rows,
  required int maxLength,
  required int newestMaxLength,
  required int now,
}) {
  final visible = rows.where(_isFullDisplaySpot).toList();
  final online = visible.where(_isOnlineSpot).toList();
  return MSXRwaHomeSpotRanks(
    hot: _mapSpot(
      _sortByNumber(online, (item) => item.vol, descending: true),
      maxLength,
      now,
    ),
    up: _mapSpot(
      _sortByNumber(online, (item) => item.realCr, descending: true),
      maxLength,
      now,
    ),
    down: _mapSpot(
      _sortByNumber(online, (item) => item.realCr, descending: false),
      maxLength,
      now,
    ),
    newest: _mapSpot(_newestSpot(visible, now), newestMaxLength, now),
  );
}

/// 用 RWA 合约行情排首页榜。币币首页只留永续；RWA 类型不是交割，和行情列表一样展示。热门优先带 HOT 标签。
MSXRwaHomeFuturesRanks msxRwaHomeRankFuturesMarkets({
  required List<MSXFuturesQuotaListBean> rows,
  required int maxLength,
  required int newestMaxLength,
  required int now,
}) {
  final available = rows.where(_isHomeFutures).toList();
  final hotLabeled = <MSXFuturesQuotaListBean>[];
  final others = <MSXFuturesQuotaListBean>[];
  for (final item in available) {
    if (item.labels.contains('HOT')) {
      hotLabeled.add(item);
    } else {
      others.add(item);
    }
  }
  return MSXRwaHomeFuturesRanks(
    hot: _mapFutures([...hotLabeled, ...others], maxLength),
    up: _mapFutures(
      _sortFutures(available, descending: true),
      maxLength,
    ),
    down: _mapFutures(
      _sortFutures(available, descending: false),
      maxLength,
    ),
    newest: _mapFutures(_newestFutures(available, now), newestMaxLength),
  );
}

/// 合约新币按上线时间从新到旧，只留 30 天内已经上线的。
List<MSXFuturesQuotaListBean> _newestFutures(
  List<MSXFuturesQuotaListBean> rows,
  int now,
) {
  final list = rows
      .where(
        (item) => msxHomeFuturesOnboardInNewestWindow(
          onboardDate: item.onboardDate,
          now: now,
        ),
      )
      .toList()
    ..sort((a, b) => (b.onboardDate ?? 0).compareTo(a.onboardDate ?? 0));
  return list;
}

/// 首页自选窗口。有收藏按收藏顺序截断。
/// 没有收藏时按默认美股名单推荐，并去掉未上线、未完全展示或交割的交易对。
MSXRwaHomeFavoriteSlice<T> msxRwaHomeFavoriteSlice<T>({
  required List<String> favoriteSymbols,
  required List<T> catalog,
  required String Function(T item) symbolOf,
  required bool Function(T item) recommendable,
  int filledLimit = msxHomeFavoriteFilledLimit,
  int emptyLimit = msxHomeFavoriteEmptyLimit,
}) {
  final view = resolveRwaFavoriteView<T>(
    favoriteSymbols: favoriteSymbols,
    catalog: catalog,
    symbolOf: symbolOf,
    sortType: MSXQuotaSortTypeEnum.none,
    sort: (items, _) => items,
    recommendSymbols: MSXConstants.defaultRwaCoinList,
  );
  // 默认名单里未上线或交割的交易对不进首页空态，避免推荐无法添加的行情。
  final source = view.isOptionalEmpty
      ? view.items.where(recommendable).toList()
      : view.items;
  final limit = view.isOptionalEmpty ? emptyLimit : filledLimit;
  return MSXRwaHomeFavoriteSlice(
    isOptionalEmpty: view.isOptionalEmpty,
    items: source.take(limit).toList(),
  );
}

/// 空态推荐只放已上线且完全展示的现货，避免把集合竞价当成可添加行情。
bool msxRwaHomeSpotRecommendable(MSXSpotQuotaListModel item) {
  return _isFullDisplaySpot(item) && _isOnlineSpot(item);
}

/// 空态推荐排除交割合约，和上面的榜单范围一致。
bool msxRwaHomeFuturesRecommendable(MSXFuturesQuotaListBean item) {
  return _isHomeFutures(item);
}

bool _isFullDisplaySpot(MSXSpotQuotaListModel item) {
  return item.displayLevel == MSXSpotMarketDisplayLevel.full.value;
}

bool _isOnlineSpot(MSXSpotQuotaListModel item) {
  return item.isOnLine == true || item.state == MSXSpotMarketState.online.value;
}

bool _isHomeFutures(MSXFuturesQuotaListBean item) {
  return item.isDisplay != false && !item.isDelivery;
}

/// 新币顺序与币币现货一致：集合竞价、即将上线、刚转在线、已上线。同一币只保留先出现的那条。
List<MSXSpotQuotaListModel> _newestSpot(
  List<MSXSpotQuotaListModel> rows,
  int now,
) {
  final listing = rows.where((item) {
    return !_isOnlineSpot(item) && item.isListing == true;
  }).toList()
    ..sort((a, b) => (b.listingEndTime ?? 0).compareTo(a.listingEndTime ?? 0));

  final upcoming = rows.where((item) {
    final nextTime = item.nextStateTime;
    return !_isOnlineSpot(item) &&
        item.nextState == MSXSpotMarketState.online.value &&
        nextTime != null &&
        nextTime > now;
  }).toList()
    ..sort((a, b) => (a.nextStateTime ?? 0).compareTo(b.nextStateTime ?? 0));

  final justOnline = rows.where((item) {
    final nextTime = item.nextStateTime;
    return !_isOnlineSpot(item) &&
        item.nextState == MSXSpotMarketState.online.value &&
        nextTime != null &&
        nextTime <= now;
  }).toList()
    ..sort((a, b) => (a.nextStateTime ?? 0).compareTo(b.nextStateTime ?? 0));

  final listed = rows.where(_isOnlineSpot).toList()
    ..sort((a, b) => (b.stateTime ?? 0).compareTo(a.stateTime ?? 0));

  final merged = <MSXSpotQuotaListModel>[];
  final seen = <String>{};
  for (final item in [...listing, ...upcoming, ...justOnline, ...listed]) {
    final symbol = item.symbol ?? '';
    if (symbol.isEmpty || !seen.add(symbol)) {
      continue;
    }
    merged.add(item);
  }
  return merged;
}

List<MSXSpotQuotaListModel> _sortByNumber(
  List<MSXSpotQuotaListModel> rows,
  String? Function(MSXSpotQuotaListModel item) read, {
  required bool descending,
}) {
  final list = List<MSXSpotQuotaListModel>.from(rows);
  list.sort((a, b) {
    final left = double.tryParse(read(a) ?? '') ?? 0;
    final right = double.tryParse(read(b) ?? '') ?? 0;
    return descending ? right.compareTo(left) : left.compareTo(right);
  });
  return list;
}

List<MSXFuturesQuotaListBean> _sortFutures(
  List<MSXFuturesQuotaListBean> rows, {
  required bool descending,
}) {
  final list = List<MSXFuturesQuotaListBean>.from(rows);
  list.sort((a, b) {
    final left = double.tryParse(a.realCr ?? '') ?? 0;
    final right = double.tryParse(b.realCr ?? '') ?? 0;
    return descending ? right.compareTo(left) : left.compareTo(right);
  });
  return list;
}

List<MSXHomeListWidgetModel> _mapSpot(
  List<MSXSpotQuotaListModel> rows,
  int maxLength,
  int now,
) {
  return [
    for (final item in rows.take(maxLength)) _spotModel(item, now),
  ];
}

List<MSXHomeListWidgetModel> _mapFutures(
  List<MSXFuturesQuotaListBean> rows,
  int maxLength,
) {
  return [
    for (final item in rows.take(maxLength)) _futuresModel(item),
  ];
}

MSXHomeListWidgetModel _spotModel(MSXSpotQuotaListModel item, int now) {
  final online = _isOnlineSpot(item);
  final nextTime = item.nextStateTime;
  final nextOnline = item.nextState == MSXSpotMarketState.online.value;
  final listing = !online && item.isListing == true;
  // 即将上线要晚于当前时间。已经到点但状态还没切在线的，按普通新币行展示。
  final upcoming =
      !online && !listing && nextOnline && nextTime != null && nextTime > now;
  return MSXHomeListWidgetModel(
    symbol: item.symbol,
    logo: item.logo,
    baseCurrency: item.baseCurrency,
    quoteCurrency: item.quoteCurrency,
    baseDisplayName: item.baseCurrencyDisplayName,
    quoteDisplayName: item.quoteCurrencyDisplayName,
    price: item.realClose ?? item.close,
    rate: item.realCr,
    volume: item.vol,
    openDate: item.stateTime,
    isUpcoming: upcoming,
    upcomingDate: item.nextStateTime,
    isListing: listing,
    listingStartTime: item.listingStartTime,
    listingEndTime: item.listingEndTime,
    pricePrecision: item.pricePrecision,
  );
}

MSXHomeListWidgetModel _futuresModel(MSXFuturesQuotaListBean item) {
  return MSXHomeListWidgetModel(
    symbol: item.symbol,
    logo: item.logo,
    baseCurrency: item.baseCurrency,
    quoteCurrency: item.quoteCurrency,
    price: item.realClose ?? item.close,
    rate: item.realCr,
    volume: item.vol,
    openDate: item.onboardDate,
    pricePrecision: item.pricePrecision,
  );
}
