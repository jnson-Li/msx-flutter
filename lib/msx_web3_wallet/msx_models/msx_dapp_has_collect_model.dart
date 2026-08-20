import 'package:get/get_rx/src/rx_types/rx_types.dart';

///带收藏按钮的model
class MSXDappHasCollectModel {
  final int? id;
  final int? chainId;
  final String? name;
  final String? url;
  final String? logo;
  final String? intro;
  final RxBool hasCollect;

  MSXDappHasCollectModel({
    required this.id,
    required this.chainId,
    required this.name,
    required this.url,
    required this.logo,
    required this.intro,
    bool hasCollect = false,
  }) : hasCollect = RxBool(hasCollect);

  factory MSXDappHasCollectModel.fromJson(Map<String, dynamic> json) {
    return MSXDappHasCollectModel(
      id: (json['id'] as num?)?.toInt(),
      chainId: (json['chainId'] as num?)?.toInt(),
      name: json['name'] as String?,
      url: json['url'] as String?,
      logo: json['logo'] as String?,
      intro: json['intro'] as String?,
      hasCollect: json['hasCollect'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'chainId': chainId,
        'name': name,
        'url': url,
        'logo': logo,
        'intro': intro,
        'hasCollect': hasCollect.value, // 序列化时使用.value
      };
}
