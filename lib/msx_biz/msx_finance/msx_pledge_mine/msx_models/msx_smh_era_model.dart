
class MSXJCSMHEraModel {

  // 纪元
  int index;
  // 纪元N开始
  int startTime;
  // 纪元N结束
  int endTime;
  // 纪元N申购开始
  int? buyStartTime;
  // 纪元N申购结束
  int? buyEndTime;
  // 纪元N申购结束
  int? nextBuyEndTime;

  MSXJCSMHEraModel({
    required this.index,
    required this.startTime,
    required this.endTime,
    this.buyStartTime,
    this.buyEndTime,
    this.nextBuyEndTime,
  });

}