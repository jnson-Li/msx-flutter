
class MSXLaunchpadExceedModel {
  ///已经申购
  num? subscribed;
  ///总的已申购
  num? totalSubscribed;
  ///发行总量
  num? totalTokensIssued;
  ///发行价格
  num? price;
  ///当前代币分配系数
  num? partitionCoefficient;
  ///预计获得
  num? expectedReceive;
  ///预计返还
  num? expectedReturn;


  MSXLaunchpadExceedModel({this.subscribed, this.totalSubscribed, this.totalTokensIssued, this.price, this.partitionCoefficient, this.expectedReceive, this.expectedReturn});

  MSXLaunchpadExceedModel.fromJson(Map<String, dynamic> json) {
    subscribed = json['subscribed'];
    totalSubscribed = json['totalSubscribed'];
    totalTokensIssued = json['totalTokensIssued'];
    price = json['price'];
    partitionCoefficient = json['partitionCoefficient'];
    expectedReceive = json['expectedReceive'];
    expectedReturn = json['expectedReturn'];
  }
}
