class MSXKlineParams {
  MSXKlineParams(
      {this.lastPriceDisplay,
      this.countdownDisplay,
      this.depthPriceDisplay,
      this.currentEntrustDisplay,
      this.historyEntrustDisplay,
      this.holdPosDisplay,
      this.chartHeight,
      this.klineLand,
      this.crossFloatingLayer,
      this.scaleStyle});

  ///图表相关展示
  bool? lastPriceDisplay; //最新价是否展示

  bool? countdownDisplay; //倒计时是否展示

  bool? depthPriceDisplay; //盘口价格是否展示

  ///订单相关展示
  bool? currentEntrustDisplay; //当前委托是否展示

  bool? historyEntrustDisplay; //历史委托是否展示

  bool? holdPosDisplay; //持有仓位是否展示

  double? chartHeight; //图表高度

  ///k线阳线样式
  ///0.实心，1:涨空心，2:跌空心
  int? klineLand; 

  ///k线十字摘要
  ///0.顶部浮层，1:悬浮窗口
  int? crossFloatingLayer;

  ///k线缩放样式
  ///0:柱状图，1:折线图
  int? scaleStyle; 

  Object encode() {
    return <Object?>[
      lastPriceDisplay,
      countdownDisplay,
      depthPriceDisplay,
      currentEntrustDisplay,
      historyEntrustDisplay,
      holdPosDisplay,
      chartHeight,
      klineLand,
      crossFloatingLayer,
      scaleStyle
    ];
  }

  static MSXKlineParams decode(Object result) {
    result as List<Object?>;
    return MSXKlineParams(
      lastPriceDisplay: result[0] as bool?,
      countdownDisplay: result[1] as bool?,
      depthPriceDisplay: result[2] as bool?,
      currentEntrustDisplay: result[3] as bool?,
      historyEntrustDisplay: result[4] as bool?,
      holdPosDisplay: result[5] as bool?,
      chartHeight: result[6] as double?,
      klineLand: result[7] as int,
      crossFloatingLayer: result[8] as int,
      scaleStyle: result[9] as int,
    );
  }
}
