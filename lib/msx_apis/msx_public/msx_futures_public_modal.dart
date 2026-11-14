class MSXContractAccountInfo {
  int? accountId;
  bool? allowOpenPosition;
  bool? allowTrade;
  bool? allowTransfer;
  String? openTime;
  int? state;
  int? userGroupId;
  int? userId;
  bool? open;

  MSXContractAccountInfo(
      {this.accountId,
      this.allowOpenPosition,
      this.allowTrade,
      this.allowTransfer,
      this.openTime,
      this.state,
      this.userGroupId,
      this.userId});

  MSXContractAccountInfo.fromJson(Map<String, dynamic> json) {
    accountId = json['accountId'];
    allowOpenPosition = json['allowOpenPosition'];
    allowTrade = json['allowTrade'];
    // 只接受 bool；缺失或类型不对保持 null，由 openStatus 当作未知。
    final openValue = json['open'];
    open = openValue is bool ? openValue : null;
    allowTransfer = json['allowTransfer'];
    openTime = json['openTime'];
    state = json['state'];
    userGroupId = json['userGroupId'];
    userId = json['userId'];
  }

  /// 币币合约是否开通，只认 `open` 这个 bool。
  ///
  /// 同一个响应里还有 `rwaOpen`、`rwaOpenState`，它们表示 RWA 合约，和币币合约无关，
  /// 例如 `open:false` 且 `rwaOpen:true` 表示币币合约未开通、RWA 合约已开通。
  /// `accountId` 等字段有值也不代表已开通。
  /// `open` 缺失或不是 bool 时返回 null（未知），调用方不能把未知当成已开通或未开通。
  bool? get openStatus => open;

  /// 解析接口 data 得到开通状态。data 为 null 按未开通；其他情况只读 `open`。
  static bool? openStatusOf(MSXContractAccountInfo? info) {
    if (info == null) {
      return false;
    }
    return info.openStatus;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['accountId'] = accountId;
    data['allowOpenPosition'] = allowOpenPosition;
    data['allowTrade'] = allowTrade;
    data['allowTransfer'] = allowTransfer;
    data['openTime'] = openTime;
    data['state'] = state;
    data['userGroupId'] = userGroupId;
    data['userId'] = userId;
    data['open'] = open;
    return data;
  }
}
