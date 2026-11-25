class MSXCopyTradeSysAvatarTagsConfig {
  /// 最大跟单本金
  String? followCapitalMax;

  /// 最小跟单本金
  String? followCapitalMin;

  /// 标签
  List<MSXCopyTradeLabelModel>? tags;

  /// 默认头像列表
  List<String?>? avatarList;

  MSXCopyTradeSysAvatarTagsConfig(
      {this.followCapitalMax, this.followCapitalMin, this.tags, this.avatarList});

  MSXCopyTradeSysAvatarTagsConfig.fromMap(Map<String, dynamic> data) {
    followCapitalMax = data['followCapitalMax'];
    followCapitalMin = data['followCapitalMin'];
    final values = data['tags'];
    if (values is List) {
      tags = values.map(
        (e) => MSXCopyTradeLabelModel.fromMap(e),
      ).toList();
    }

    final avatars = data['avatar'];
    if (avatars is List) {
      avatarList = avatars.map(((e) => e.toString())).toList();
    }
  }
}

class MSXCopyTradeLabelModel {
  /// 标签ID
  int? id;

  /// 标签
  String? label;

  MSXCopyTradeLabelModel({this.id, this.label});

  MSXCopyTradeLabelModel.fromMap(Map<String, dynamic> data) {
    id = data['id'];
    label = data['label'];
  }
}