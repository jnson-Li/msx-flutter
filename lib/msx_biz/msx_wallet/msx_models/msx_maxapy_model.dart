


class MSXJCAppMaxApyModel {
  //
  int? productId;
  //
  String? maxApy;

  MSXJCAppMaxApyModel({this.productId, this.maxApy});

  MSXJCAppMaxApyModel.fromJson(Map<String, dynamic> json) {
    productId = json['productId'];
    maxApy = json['maxApy'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['productId'] = productId;
    data['maxApy'] = maxApy;
    return data;
  }
}

// {productId: 405, maxApy: 123.0}
