/// 刷新从第一页替换数据，继续加载才追加下一页。
List<T> mergeHistoryDealPage<T>(
  List<T> current,
  List<T>? page, {
  required bool isRefresh,
}) {
  if (isRefresh) return List<T>.of(page ?? const []);
  return [...current, ...?page];
}
