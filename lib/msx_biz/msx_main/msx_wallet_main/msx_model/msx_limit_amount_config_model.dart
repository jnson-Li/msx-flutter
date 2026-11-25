class MSXLimitAmountConfigModel {
  String? limitAmount;

  MSXLimitAmountConfigModel({this.limitAmount});

  MSXLimitAmountConfigModel.fromJson(Map<String, dynamic> json) {
    limitAmount = json['limitAmount'];
  }

  Map<String, dynamic> toJson() => {
        'limitAmount': limitAmount,
      };
}
