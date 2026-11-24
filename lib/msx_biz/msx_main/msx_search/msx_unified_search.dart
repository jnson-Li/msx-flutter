import 'package:msx/msx_common/msx_request/msx_http_request.dart';

const msxSearchTabs = ['all', 'spot_rwa', 'spot', 'future', 'mpoint', 'notice'];
typedef MSXSearchLoader = Future<MSXUnifiedSearchResult> Function(
    String keyword, String tab);

/// 保留服务端原始业务字段；缺失分类视为空，错误的响应结构交给错误态处理。
class MSXUnifiedSearchResult {
  MSXUnifiedSearchResult(this.groups);
  final Map<String, List<Map<String, dynamic>>> groups;
  factory MSXUnifiedSearchResult.fromJson(Map<String, dynamic> json) {
    return MSXUnifiedSearchResult({
      for (final tab in msxSearchTabs.skip(1))
        tab: [
          for (final row in (json[tab] as List? ?? const []))
            Map<String, dynamic>.from(row as Map)
        ],
    });
  }
}

typedef MSXSearchGet = Future<dynamic> Function(
    {required String path, required Map<String, dynamic> queryParameters});

class MSXUnifiedSearchRepository {
  MSXUnifiedSearchRepository({MSXSearchGet? get})
      : _get = get ??
            (({required path, required queryParameters}) =>
                MSXRequest().get(path: path, queryParameters: queryParameters));
  final MSXSearchGet _get;

  /// 首页热门接口返回 RWA 现货列表。
  Future<List<Map<String, dynamic>>> hot() async {
    final result = await _get(
      path: '/ex/search/public/search/hot',
      queryParameters: const {},
    );
    return [
      for (final row in result as List) Map<String, dynamic>.from(row as Map)
    ];
  }

  Future<MSXUnifiedSearchResult> search(String keyword,
      [String tab = 'all']) async {
    if (!msxSearchTabs.contains(tab)) throw ArgumentError.value(tab, 'tab');
    final result = await _get(
      path: '/ex/search/public/search',
      queryParameters: {'keyword': keyword, 'tab': tab},
    );
    return MSXUnifiedSearchResult.fromJson(
        Map<String, dynamic>.from(result as Map));
  }
}

/// 页面内缓存：空数组也算已加载；分类请求只写自己的数组，全部请求才覆盖全部分类。
/// 每次输入变化立即使旧请求失效；切 Tab 等待当前请求，避免重复发起或旧响应覆盖。
class MSXUnifiedSearchSession {
  MSXUnifiedSearchSession(this.load);
  final MSXSearchLoader load;
  String keyword = '';
  int _version = 0;
  final Map<String, MSXUnifiedSearchResult> _cache = {};
  final Map<String, Set<String>> _loaded = {};
  final Map<String, Future<void>> _pending = {};
  MSXUnifiedSearchResult get result =>
      _cache[keyword] ?? MSXUnifiedSearchResult({});

  /// 空结果也算已加载；只查询当前关键词，供页面区分缓存切换与网络加载。
  bool isLoaded(String tab) => _loaded[keyword]?.contains(tab) == true;

  void setKeyword(String value) {
    keyword = value.trim();
    _version++;
  }

  Future<void> ensure(String tab) async {
    final query = keyword;
    if (query.isEmpty || isLoaded(tab)) return;
    final version = _version;
    final key = '$version:$tab';
    final all = _pending['$version:all'];
    if (all != null) {
      await all;
      return;
    }
    final pending = _pending[key];
    if (pending != null) return pending;
    final request = _fetch(query, tab, version);
    _pending[key] = request;
    try {
      await request;
    } finally {
      _pending.remove(key);
    }
  }

  Future<void> _fetch(String query, String tab, int version) async {
    final response = await load(query, tab);
    if (version != _version) return;
    final groups = {...?_cache[query]?.groups};
    final loaded = _loaded.putIfAbsent(query, () => {});
    for (final category in tab == 'all' ? msxSearchTabs.skip(1) : [tab]) {
      groups[category] = response.groups[category] ?? [];
      loaded.add(category);
    }
    if (tab == 'all') loaded.add('all');
    // 有限保留最近关键词，避免长时间输入造成页面内存持续增长。
    if (!_cache.containsKey(query) && _cache.length >= 10) {
      final oldest = _cache.keys.first;
      _cache.remove(oldest);
      _loaded.remove(oldest);
    }
    _cache[query] = MSXUnifiedSearchResult(groups);
  }

  void dispose() {
    _version++;
    _cache.clear();
    _loaded.clear();
  }
}
