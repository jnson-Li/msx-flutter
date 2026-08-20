class MSXPayReceiveQrCodeModel {
  final String? qrcodeId;

  MSXPayReceiveQrCodeModel({required this.qrcodeId});

  factory MSXPayReceiveQrCodeModel.fromJson(Map<String, dynamic> json) {
    return MSXPayReceiveQrCodeModel(
      qrcodeId: json['qrcodeId'] as String?,
    );
  }
}
