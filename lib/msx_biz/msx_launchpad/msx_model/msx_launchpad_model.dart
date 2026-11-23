/// IEO 统计指标
class MSXIeoStaticVo {
  /// 历史涨幅
  String? historyIncrease;

  /// 空投总数
  int? totalAirdropNum;

  /// 发行项目数
  int? totalIssueItemNum;

  /// 参与人数
  int? totalParticipantNum;

  MSXIeoStaticVo({
    this.historyIncrease,
    this.totalAirdropNum,
    this.totalIssueItemNum,
    this.totalParticipantNum,
  });

  MSXIeoStaticVo.fromJson(Map<String, dynamic> json) {
    historyIncrease = json['historyIncrease'];
    totalAirdropNum = json['totalAirdropNum'];
    totalIssueItemNum = json['totalIssueItemNum'];
    totalParticipantNum = json['totalParticipantNum'];
  }
}

/// 资产限制
class MSXAssetLimit {
  MSXAssetLimit({
    this.and,
    this.currencyAmounts,
    this.isSatisfy,
    this.subscribeQuantity,
  });

  /// 条件连接是否为and
  final bool? and;

  /// 条件
  final List<MSXTripleEx>? currencyAmounts;

  /// 是否满足
  final bool? isSatisfy;

  /// 可申购数量
  final num? subscribeQuantity;

  factory MSXAssetLimit.fromJson(Map<String, dynamic> json) {
    return MSXAssetLimit(
      and: json['and'],
      currencyAmounts: json['currencyAmounts'] == null
          ? []
          : List<MSXTripleEx>.from(
              json['currencyAmounts']!.map((x) => MSXTripleEx.fromJson(x))),
      isSatisfy: json['isSatisfy'],
      subscribeQuantity: json['subscribeQuantity'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'and': and,
      'currencyAmounts': currencyAmounts?.map((e) => e.toJson()).toList(),
      'isSatisfy': isSatisfy,
      'subscribeQuantity': subscribeQuantity,
    };
  }
}

/// 拓展字段
class MSXTripleEx {
  MSXTripleEx({
    this.key,
    this.name,
    this.value,
  });

  final String? key;
  final String? name;
  final String? value;

  factory MSXTripleEx.fromJson(Map<String, dynamic> json) {
    return MSXTripleEx(
      key: json['key'].toString(),
      name: json['name'],
      value: json['value'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'name': name,
      'value': value,
    };
  }
}
