class MSXSharkApyRange {
  ///鲨鱼鳍年化最大值
  double? maxApy;

  ///鲨鱼鳍年化最小值
  double? minApy;

  MSXSharkApyRange({
    this.maxApy,
    this.minApy,
  });

  Map<String, dynamic> toMap() {
    return {
      'maxApy': maxApy,
      'minApy': minApy,
    };
  }

  factory MSXSharkApyRange.fromMap(Map<String, dynamic> map) {
    return MSXSharkApyRange(
      maxApy: double.tryParse('${map['maxApy']}'),
      minApy: double.tryParse('${map['minApy']}'),
    );
  }
}

class MSXSharkDetail {
  ///清算价格
  double? clearingPrice;

  ///超额收益
  List<MSXSharkDetailApy>? externalApy;

  ///标的名称
  int? productId;

  MSXSharkDetail({
    this.clearingPrice,
    this.externalApy,
    this.productId,
  });

  Map<String, dynamic> toMap() {
    return {
      'clearingPrice': clearingPrice,
      'externalApy': externalApy?.map((x) => x.toMap()).toList(),
      'productId': productId,
    };
  }

  factory MSXSharkDetail.fromMap(Map<String, dynamic> map) {
    return MSXSharkDetail(
      clearingPrice: double.tryParse('${map['clearingPrice']}'),
      externalApy: map['externalApy'] != null ? List<MSXSharkDetailApy>.from(map['externalApy']?.map((x) => MSXSharkDetailApy.fromMap(x))) : null,
      productId: int.tryParse('${map['productId']}'),
    );
  }
}

///MSXTripleEx，拓展字段
class MSXSharkDetailApy {
  String? key;
  String? name;
  String? value;

  MSXSharkDetailApy({
    this.key,
    this.name,
    this.value,
  });

  Map<String, dynamic> toMap() {
    return {
      'key': key,
      'name': name,
      'value': value,
    };
  }

  factory MSXSharkDetailApy.fromMap(Map<String, dynamic> map) {
    return MSXSharkDetailApy(
      key: map['key'],
      name: map['name'],
      value: map['value'],
    );
  }
}
