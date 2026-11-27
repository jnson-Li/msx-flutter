import 'package:dartx/dartx.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';

class MSXUserLetterGroupModel {
  String? name;
  String? iconDay;
  String? iconNight;
  String? typeCode;
  MSXNotificationType? type;
  int? unreadNum;
  String? content;
  int? createTime;

  MSXUserLetterGroupModel({
    this.name,
    this.iconDay,
    this.iconNight,
    this.typeCode,
    this.type,
    this.unreadNum,
    this.content,
    this.createTime,
  });

  /// 优先使用服务端下发的 typeCode，兼容旧版整数 type 枚举。
  String? get effectiveTypeCode {
    if (typeCode != null && typeCode!.isNotEmpty) return typeCode;
    return type?.value.toString();
  }

  MSXUserLetterGroupModel.fromMap(Map<String, dynamic> data) {
    name = data['name']?.toString();
    iconDay = data['iconDay']?.toString();
    iconNight = data['iconNight']?.toString();
    typeCode = data['typeCode']?.toString();
    type = MSXNotificationType.fromInt(data['type']);
    unreadNum = data['unreadNum'];
    content = data['content']?.toString();
    createTime = data['createTime'];
  }
}

class MSXUserLetterListModel {
  int? unreadNum;
  int? total;
  List<MSXUserLetterModel>? list;

  MSXUserLetterListModel({
    this.unreadNum,
    this.total,
    this.list,
  });

  MSXUserLetterListModel.fromMap(Map<String, dynamic> data) {
    unreadNum = data['unreadNum'];
    total = data['total'];
    final datas = data['list'];
    if (datas is List) {
      list = datas
          .mapNotNull((element) => MSXUserLetterModel.fromMap(element))
          .toList();
    }
  }
}

class MSXUserLetterModel {
  /// 编号
  String? id;

  /// 标题
  String? title;

  /// 副标题
  String? subtitle;

  /// 内容
  String? content;

  // 跳转类型 [1:web链接 2:app内部]
  int? linkType;
  // 跳转链接
  String? linkUrl;

  /// web链接
  String? webClickUrl;

  /// app内部路由
  String? appClickUrl;
  String? hotActivityImageUrl;

  /// 创建时间
  int? createTime;

  /// 是否已读 [1:是 0:否]
  int? isRead;
  MSXNotificationType? type;
  String? typeCode;
  String? groupCode;

  MSXUserLetterModel({
    this.id,
    this.title,
    this.subtitle,
    this.content,
    this.linkType,
    this.linkUrl,
    this.webClickUrl,
    this.appClickUrl,
    this.hotActivityImageUrl,
    this.createTime,
    this.isRead,
    this.type,
    this.typeCode,
    this.groupCode,
  });

  MSXUserLetterModel.fromMap(Map<String, dynamic> data) {
    id = data['id']?.toString();
    title = data['title'];
    subtitle = data['subtitle']?.toString();
    content = data['content'];
    linkType = data['linkType'];
    linkUrl = data['linkUrl'];
    webClickUrl = data['webClickUrl'];
    appClickUrl = data['appClickUrl'];
    hotActivityImageUrl = data['hotActivityImageUrl'];
    createTime = data['createTime'];
    isRead = data['isRead'];
    type = MSXNotificationType.fromInt(data['type']);
    typeCode = data['typeCode']?.toString();
    groupCode = data['groupCode']?.toString();
  }
}

/// 站内信活动报名响应结果。
class MSXActivitySignupResult {
  const MSXActivitySignupResult({
    required this.success,
    this.message,
  });

  final bool success;
  final String? message;
}
