class MSXCurrencyConfigVersion {
  /// 现货市场配置
  List<MSXCurrencyConfig>? currencies;

  /// 版本
  String? version;

  MSXCurrencyConfigVersion({this.currencies, this.version});

  MSXCurrencyConfigVersion.fromJson(Map<String, dynamic> json) {
    final cs = json['currencies'];
    if (cs is List) {
      currencies = cs.map((e) => MSXCurrencyConfig.fromJson(e)).toList();
    }
    version = json['version'];
  }
}

class MSXCurrencyConfig {
  int? id;

  /// cmc链接
  String? cmcLink;

  /// 币种名称
  String? currency;

  /// 币种全称
  String? fullName;

  /// 币种logo
  String? logo;

  /// 权重
  int? weight;

  /// 精度
  int? maxPrecision;

  /// 充值状态(0关闭 1开放)
  int? depositStatus;

  /// 提现状态(0关闭 1开放)
  int? withdrawStatus;

  /// 小额资产兑换开关
  int? convertEnabled;

  /// 划转开关
  int? transferEnabled;

  int? isChainExist;

  /// nft
  String? type;

  /// 面值
  String? nominalValue;

  /// 展示名称
  String? displayName;
  String? get displayNameFirst {
    return displayName?.split('/').first;
  }

  /// 股票专用
  String? market;//US/HK
//  是否下架
  int? isListing;

  /// 提现关闭
  String? withdrawCloseReason;

  /// 是否展示（接口字段 is_display）：1 展示，0 隐藏；缺失按展示处理，兼容旧缓存
  int? isDisplay;

  bool get isDisplayed => isDisplay != 0;

  MSXCurrencyConfig({
    this.id,
    this.cmcLink,
    this.currency,
    this.fullName,
    this.logo,
    this.weight,
    this.maxPrecision,
    this.depositStatus,
    this.withdrawStatus,
    this.convertEnabled,
    this.transferEnabled,
    this.isChainExist,
    this.type,
    this.nominalValue,
    this.displayName,
    this.isListing,
    this.market,
    this.withdrawCloseReason,
    this.isDisplay,
  });

  MSXCurrencyConfig.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    cmcLink = json['cmcLink'];
    currency = json['currency'];
    fullName = json['fullName'];
    logo = json['logo'];
    weight = json['weight'];
    maxPrecision = json['maxPrecision'];
    depositStatus = json['depositStatus'];
    withdrawStatus = json['withdrawStatus'];
    convertEnabled = json['convertEnabled'];
    transferEnabled = json['transferEnabled'];
    isChainExist = json['isChainExist'];
    type = json['type'];
    nominalValue = json['nominalValue'];
    displayName = json['displayName'];
    market = json['market'];
    isListing = json['isListing'];
    isListing ??= 1;
    withdrawCloseReason = json['withdrawCloseReason'];
    isDisplay = _parseDisplayFlag(json['is_display']);
  }

  /// 兼容 int、bool 和数字字符串；无法识别时返回 null，按展示处理
  static int? _parseDisplayFlag(dynamic value) {
    if (value is int) return value;
    if (value is bool) return value ? 1 : 0;
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

}
