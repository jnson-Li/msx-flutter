class MSXPayAccountFreezeModel {
  final bool? isFrozen;
  final MSXPayFrozenDetails? frozenDetails;

  MSXPayAccountFreezeModel({
    this.isFrozen,
    this.frozenDetails,
  });

  factory MSXPayAccountFreezeModel.fromJson(Map<String, dynamic> json) {
    return MSXPayAccountFreezeModel(
      isFrozen: json['isFrozen'],
      frozenDetails: json['frozen_details'] != null
          ? MSXPayFrozenDetails.fromJson(json['frozen_details'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isFrozen': isFrozen,
      'frozen_details': frozenDetails?.toJson(),
    };
  }
}

class MSXPayFrozenDetails {
  final String? reason;
  final String? endTime;

  MSXPayFrozenDetails({
    this.reason,
    this.endTime,
  });

  factory MSXPayFrozenDetails.fromJson(Map<String, dynamic> json) {
    return MSXPayFrozenDetails(
      reason: json['reason'],
      endTime: json['end_time'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reason': reason,
      'end_time': endTime,
    };
  }
}
