class MSXSettingPassword {
  MSXSettingPassword({
    this.hasPaymentPin,});

  MSXSettingPassword.fromJson(dynamic json) {
    hasPaymentPin = json['hasPaymentPin'];
  }
  String? hasPaymentPin;
  MSXSettingPassword copyWith({  String? hasPaymentPin,
  }) => MSXSettingPassword(  hasPaymentPin: hasPaymentPin ?? this.hasPaymentPin,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['hasPaymentPin'] = hasPaymentPin;
    return map;
  }

}