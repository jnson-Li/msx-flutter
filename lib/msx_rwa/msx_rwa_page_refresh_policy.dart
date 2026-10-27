/// 缓存页面首次显示由初始化加载；切走后再显示才刷新，与上次加载是否成功无关。
class MSXRwaPageRefreshPolicy {
  bool _hasBeenVisible = false;
  bool _isVisible = false;

  bool onVisible() {
    final shouldRefresh = _hasBeenVisible && !_isVisible;
    _hasBeenVisible = true;
    _isVisible = true;
    return shouldRefresh;
  }

  void onInvisible() => _isVisible = false;
}
