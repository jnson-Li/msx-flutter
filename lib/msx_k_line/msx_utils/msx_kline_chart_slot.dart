/// 周期栏高度，和图表组件顶部时间栏一致。
const double msxKlineIntervalBarHeight = 32;

/// 主图下方的指标切换条高度。
const double msxKlineIndicatorBarHeight = 32;

/// 单个副图高度，和图表组件的 `singleSecondaryChartHeight` 一致。
const double msxKlineSecondaryPaneHeight = 64;

/// 深度图本体高度。上面还有一道周期栏，所以深度槽是 332。
const double msxKlineDepthChartHeight = 300;

/// 未开盘倒计时、K 线加载失败时的固定占位。
const double msxKlineClosedChartSlotHeight = 400;

/// 竖屏图表区域高度，含周期栏；K 线时再含副图和指标栏。
double msxKlineChartBlockHeight({
  required bool showKChart,
  required double chartHeight,
  required int secondaryCount,
}) {
  if (!showKChart) {
    return msxKlineDepthChartHeight + msxKlineIntervalBarHeight;
  }
  return chartHeight +
      secondaryCount * msxKlineSecondaryPaneHeight +
      msxKlineIntervalBarHeight +
      msxKlineIndicatorBarHeight;
}

/// 币币合约详情头部里，图表槽的高度。
///
/// 未开盘和加载失败用固定占位。正在展示 K 线或深度图时，必须和图表组件同高。
/// 进入详情、切换最新价/标记价都会先把 K 线数据清掉；这时如果仍按 400 占位，
/// 图表更高，调试模式会在底部画出溢出斜纹。
double msxKlineHeaderChartSlotHeight({
  required bool isOpen,
  required bool loadFailed,
  required bool showKChart,
  required double chartHeight,
  required int secondaryCount,
}) {
  if (!isOpen || loadFailed) {
    return msxKlineClosedChartSlotHeight;
  }
  return msxKlineChartBlockHeight(
    showKChart: showKChart,
    chartHeight: chartHeight,
    secondaryCount: secondaryCount,
  );
}
