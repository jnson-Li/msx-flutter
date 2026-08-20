
/// 事件检查状态模型
class MSXEventCheckStatusModel {
  /// 是否开启
  bool opened;
  /// 模块是否可见
  bool visible;
  /// 是否可交易
  bool tradable;
  /// 冷静期是否生效
  bool cooldownActive;
  /// 冷静期过期时间
  int cooldownExpireTime;

  /// 错误码
  String? reasonCode;
  /// 错误提示
  String? tip;

  MSXEventCheckStatusModel({
    required this.opened,
    required this.visible,
    required this.tradable,
    required this.cooldownActive,
    required this.cooldownExpireTime,
    this.reasonCode,
    this.tip,
  });

  factory MSXEventCheckStatusModel.fromJson(Map<String, dynamic> json) => MSXEventCheckStatusModel(
    opened: json["opened"] ?? false,
    visible: json["visible"] ?? false,
    tradable: json["tradable"] ?? false,
    cooldownActive: json["cooldownActive"] ?? false,
    cooldownExpireTime: json["cooldownExpireTime"] ?? 0,
    reasonCode: json["reasonCode"],
    tip: json["tip"],
  );

  toJson() => {
    "opened": opened,
    "visible": visible,
    "tradable": tradable,
    "cooldownActive": cooldownActive,
    "cooldownExpireTime": cooldownExpireTime,
    "reasonCode": reasonCode,
    "tip": tip,
  };

}
