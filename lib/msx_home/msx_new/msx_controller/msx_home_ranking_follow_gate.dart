/// 首页榜单行情订阅的代数。
///
/// 重装后首页卡片会先出现一次，配置回来后再重建。新榜单已经开始拉列表时，
/// 旧榜单销毁仍会再停止一次。停止只认最新一代，避免把这一次加载取消掉，
/// 界面就停在骨架，直到切走再回到首页才重新请求。
class MSXHomeRankingFollowGate {
  int _generation = 0;
  bool _running = false;

  int get generation => _generation;

  bool get isRunning => _running;

  /// 占住当前这一代。已经在拉数据时不再重开，避免把进行中的请求取消。
  MSXHomeRankingFollowTicket begin() {
    _generation++;
    final shouldStart = !_running;
    _running = true;
    return MSXHomeRankingFollowTicket(_generation, shouldStart);
  }

  /// 只有还持有最新一代时才真正停止。过期的销毁返回 false。
  bool end(int generation) {
    if (generation != _generation || !_running) {
      return false;
    }
    _running = false;
    return true;
  }
}

class MSXHomeRankingFollowTicket {
  const MSXHomeRankingFollowTicket(this.generation, this.shouldStart);

  final int generation;

  /// 为 true 时调用方才去打开行情订阅。重复 begin 只换代，不重新请求。
  final bool shouldStart;
}
