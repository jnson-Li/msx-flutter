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
    open = json['open'];
    allowTransfer = json['allowTransfer'];
    openTime = json['openTime'];
    state = json['state'];
    userGroupId = json['userGroupId'];
    userId = json['userId'];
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
