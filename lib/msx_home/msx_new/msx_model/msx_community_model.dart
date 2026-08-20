import 'package:flutter/foundation.dart';

/// 社区文章/动态模型
class MSXCommunityModel {
  final int? id; // 文章ID
  final int? userId; // 用户ID
  final String? userNickname; // 用户昵称
  final String? userAvatar; // 用户头像
  final String? title; // 文章标题
  final String? content; // 文章内容（富文本/纯文本）
  final String? videoCover; // 文章视频封面
  final String? video; // 文章视频地址
  final List<String>? images; // 文章图片
  final int? createdTime; // 创建时间（时间戳）
  final int? updatedTime; // 更新时间（时间戳）

  const MSXCommunityModel({
    this.id,
    this.userId,
    this.userNickname,
    this.userAvatar,
    this.title,
    this.content,
    this.videoCover,
    this.video,
    this.images,
    this.createdTime,
    this.updatedTime,
  });

  MSXCommunityModel copyWith({
    int? id,
    int? userId,
    String? userNickname,
    String? userAvatar,
    String? title,
    String? content,
    String? videoCover,
    String? video,
    List<String>? images,
    int? createdTime,
    int? updatedTime,
  }) {
    return MSXCommunityModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userNickname: userNickname ?? this.userNickname,
      userAvatar: userAvatar ?? this.userAvatar,
      title: title ?? this.title,
      content: content ?? this.content,
      videoCover: videoCover ?? this.videoCover,
      video: video ?? this.video,
      images: images ?? this.images,
      createdTime: createdTime ?? this.createdTime,
      updatedTime: updatedTime ?? this.updatedTime,
    );
  }

  factory MSXCommunityModel.fromJson(Map<String, dynamic> json) {
    return MSXCommunityModel(
      id: _asInt(json['id']),
      userId: _asInt(json['userId']),
      userNickname: json['userNickname']?.toString(),
      userAvatar: json['userAvatar']?.toString(),
      title: json['title']?.toString(),
      content: json['content']?.toString(),
      videoCover: json['videoCover']?.toString(),
      video: json['video']?.toString(),
      images: _asStringList(json['images']),
      createdTime: _asInt(json['createdTime']),
      updatedTime: _asInt(json['updatedTime']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'userNickname': userNickname,
        'userAvatar': userAvatar,
        'title': title,
        'content': content,
        'videoCover': videoCover,
        'video': video,
        'images': images,
        'createdTime': createdTime,
        'updatedTime': updatedTime,
      };

  // 便捷属性
  bool get hasImages => (images?.isNotEmpty ?? false);
  bool get hasVideo => (video != null && video!.isNotEmpty);

  DateTime? get createdAt => _timestampToDateTime(createdTime);
  DateTime? get updatedAt => _timestampToDateTime(updatedTime);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXCommunityModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'MSXCommunityModel(id: $id, title: $title)';
}

// Helpers
int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is String) return int.tryParse(v);
  return null;
}

List<String>? _asStringList(dynamic v) {
  if (v == null) return null;
  if (v is List) {
    return v.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList();
  }
  return null;
}

DateTime? _timestampToDateTime(int? ts) {
  if (ts == null) return null;
  // 10位秒级或13位毫秒级时间戳兼容
  if (ts > 1000000000000) {
    return DateTime.fromMillisecondsSinceEpoch(ts);
  } else {
    return DateTime.fromMillisecondsSinceEpoch(ts * 1000);
  }
}
