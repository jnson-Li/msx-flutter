/// 行情列表在加载、断网和空数据之间怎么切换。
/// 已有条目时保留列表；请求失败且没有条目时才是断网空态；加载结束的空列表才是暂无数据。
enum MSXQuoteListBody {
  loading,
  network,
  empty,
  content,
}

MSXQuoteListBody msxQuoteListBody({
  required bool loading,
  required bool failed,
  required bool hasItems,
}) {
  if (hasItems) {
    return MSXQuoteListBody.content;
  }
  if (failed) {
    return MSXQuoteListBody.network;
  }
  if (loading) {
    return MSXQuoteListBody.loading;
  }
  return MSXQuoteListBody.empty;
}
