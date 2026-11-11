/// 后台页面数据的展示状态。
enum MSXConsoleLoadStatus {
  /// 首次加载或更换查询条件后等待结果
  loading,

  /// 有数据
  content,

  /// 请求成功但没有数据
  empty,

  /// 请求失败且没有可展示的数据
  error;

  /// 根据请求成功后的数据条数得出展示状态。
  static MSXConsoleLoadStatus fromCount(int count) =>
      count > 0 ? MSXConsoleLoadStatus.content : MSXConsoleLoadStatus.empty;
}

/// 分页接口的一页结果。
class MSXConsolePage<T> {
  const MSXConsolePage({
    required this.items,
    required this.hasMore,
    this.nextCursor,
  });

  const MSXConsolePage.empty()
      : items = const [],
        hasMore = false,
        nextCursor = null;

  final List<T> items;

  /// 是否还有下一页
  final bool hasMore;

  /// 游标分页接口请求下一页时传的 fromId（本页最后一条的 id）；页码分页为空
  final String? nextCursor;
}

/// 请求某一页的参数。
///
/// 后台接口大多是游标分页（fromId + direction=NEXT + limit），少数按页码分页，
/// 两种参数一并提供，由数据源按接口选择使用。
class MSXConsolePageRequest {
  const MSXConsolePageRequest({
    required this.page,
    required this.pageSize,
    this.cursor,
  });

  /// 第一页：没有游标
  const MSXConsolePageRequest.first(this.pageSize)
      : page = 1,
        cursor = null;

  /// 页码，从 1 开始
  final int page;
  final int pageSize;

  /// 上一页返回的 [MSXConsolePage.nextCursor]；第一页为空
  final String? cursor;

  bool get isFirst => page == 1;
}

/// 请求序号守卫：同一份数据可能被连续请求时，只接受最后一次请求的结果。
///
/// 发起请求前调用 [next] 取得序号，结果返回后用 [isLatest] 判断是否已被更新的请求取代，
/// 防止慢的旧请求覆盖新的查询结果。
class MSXConsoleRequestGuard {
  int _latest = 0;

  int get current => _latest;

  int next() => ++_latest;

  bool isLatest(int id) => id == _latest;

  /// 让当前进行中的请求全部作废，例如页面销毁或查询条件被清空。
  void invalidate() => _latest++;
}
