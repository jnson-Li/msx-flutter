class MSXLimitTimeDepositEvent {
  ///是否是限时任务
  final bool isLimitTime;
  ///结束时间
  final int endTime;

  MSXLimitTimeDepositEvent(this.isLimitTime, this.endTime);
}
