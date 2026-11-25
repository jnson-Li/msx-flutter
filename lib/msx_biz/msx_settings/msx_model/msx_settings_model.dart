class MSXUserNoticeConfig {
  String? channel;
  String? type;
  bool? enabled;

  MSXUserNoticeConfig(
      {this.channel,
        this.type,
        this.enabled});

  MSXUserNoticeConfig.fromJson(Map<String, dynamic> json) {
    channel = json['channel'];
    type = json['type'];
    enabled = json['enabled'];
  }

  Map<String, dynamic> toJson() => {
        'channel': channel,
        'type': type,
        'enabled': enabled,
      };
}