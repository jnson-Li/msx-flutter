
class MSXJCKasStatisticModel {
  String? date;
  num? price;
  num? dailyReward;
  num? hashRate;

  MSXJCKasStatisticModel({
    this.date,
    this.price,
    this.dailyReward,
    this.hashRate,
  });

  MSXJCKasStatisticModel.fromJson(Map<String, dynamic> json) {
    date = json['date'];
    price = json['price'];
    dailyReward = json['dailyReward'];
    hashRate = json['hashRate'];
  }
}

class MSXJCKasMonthGroupModel {
  String? date;
  String? yyMM;
  List<MSXJCKasStatisticModel>? models;

  MSXJCKasMonthGroupModel({
    this.date,
    this.yyMM,
    this.models,
  });
}

// {
// "date": "2024-01-09",
// "price": 0.11397083736809,
// "dailyReward": 88.3917277575696000000000000,
// "hashRate": 135.4684
// }