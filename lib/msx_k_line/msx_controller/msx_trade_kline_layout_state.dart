import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

/// 页面统一控制迷你 K 线开合，位置仅决定图表渲染在下单面板上方或下方。
class MSXTradeKlineLayoutState {
  MSXJCMiniKlinePosition _position = MSXJCMiniKlinePosition.top;
  bool _expanded = false;

  MSXJCMiniKlinePosition get position => _position;
  bool get expanded => _expanded;

  void applySavedPosition(int? value) {
    final next =
        MSXJCMiniKlinePosition.fromInt(value) ?? MSXJCMiniKlinePosition.top;
    // 配置未变时保留用户刚刚展开的图表；位置变化时清理旧状态，
    // 防止 top → bottom/none → top 后恢复过期的展开状态。
    if (next == _position) return;
    _position = next;
    _expanded = false;
  }

  void setExpanded(bool value) {
    _expanded = _position != MSXJCMiniKlinePosition.none && value;
  }
}
