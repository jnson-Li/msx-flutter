class MSXPayCardModel {
  final int? id; // 非必须
  final String? cardNum; // 卡号
  final int? cardStatus; // 0无效 1正常 2待审核 3受限制 4待认证
  final String? currency; // 币种
  final int? currentUse; // 是否当前引用
  final String? cardFunding;
  final String? cardBrand;

  MSXPayCardModel(
      {this.id,
      this.cardNum,
      this.cardStatus,
      this.currency,
      this.currentUse,
      this.cardFunding,
      this.cardBrand});

  /// JSON -> Model
  factory MSXPayCardModel.fromJson(Map<String, dynamic> json) {
    return MSXPayCardModel(
      id: json['id'] as int?,
      cardNum: json['cardNum'] as String?,
      cardStatus: json['cardStatus'] as int?,
      currency: json['currency'] as String?,
      currentUse: json['currentUse'] as int?,
      cardFunding: json['cardFunding'] as String?,
      cardBrand: json['cardBrand'] as String?,
    );
  }

  /// Model -> JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cardNum': cardNum,
      'cardStatus': cardStatus,
      'currency': currency,
      'currentUse': currentUse,
      'cardFunding': cardFunding,
      'cardBrand': cardBrand,
    };
  }
}
