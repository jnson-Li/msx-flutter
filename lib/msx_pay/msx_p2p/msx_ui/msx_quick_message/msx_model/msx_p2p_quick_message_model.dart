class MSXP2pQuickMessageModel {
  int? id;
  String? content;
  int? tradeType;

  MSXP2pQuickMessageModel({
    this.id,
    this.content,
    this.tradeType,
  });

  factory MSXP2pQuickMessageModel.fromJson(Map<String, dynamic> json) {
    return MSXP2pQuickMessageModel(
      id: json['id'] as int?,
      content: json['content'] as String?,
      tradeType: json['tradeType'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'tradeType': tradeType,
    };
  }
}
