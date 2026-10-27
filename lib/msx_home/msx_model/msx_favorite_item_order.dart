/// 按 [matches] 把命中项移到列表首位，供自选置顶先更新界面。
/// 已在首位或未找到时返回 false，列表保持不变。
bool moveFavoriteItemToTop<T>(List<T> list, bool Function(T item) matches) {
  final index = list.indexWhere(matches);
  if (index <= 0) {
    return false;
  }
  final item = list.removeAt(index);
  list.insert(0, item);
  return true;
}
