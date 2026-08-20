import 'package:dartx/dartx.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';

class MSXUserLetterGroupModel {
  String? name;
  MSXNotificationType? type;
  int? unreadNum;
  String? content;
  int? createTime;

  MSXUserLetterGroupModel({
    this.name,
    this.type,
    this.unreadNum,
    this.content,
    this.createTime,
  });

  MSXUserLetterGroupModel.fromMap(Map<String, dynamic> data) {
    name = data['name'];
    type = MSXNotificationType.fromInt(data['type']);
    unreadNum = data['unreadNum'];
    content = data['content'];
    createTime = data['createTime'];
  }
}

class MSXUserLetterListModel {
  int? unreadNum;
  List<MSXUserLetterModel>? list;

  MSXUserLetterListModel({
    this.unreadNum,
    this.list,
  });

  MSXUserLetterListModel.fromMap(Map<String, dynamic> data) {
    unreadNum = data['unreadNum'];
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

  MSXUserLetterModel({
    this.id,
    this.title,
    this.content,
    this.linkType,
    this.linkUrl,
    this.webClickUrl,
    this.appClickUrl,
    this.hotActivityImageUrl,
    this.createTime,
    this.isRead,
    this.type,
  });

  MSXUserLetterModel.fromMap(Map<String, dynamic> data) {
    id = data['id'];
    title = data['title'];
    content = data['content'];
    linkType = data['linkType'];
    linkUrl = data['linkUrl'];
    webClickUrl = data['webClickUrl'];
    appClickUrl = data['appClickUrl'];
    hotActivityImageUrl = data['hotActivityImageUrl'];
    createTime = data['createTime'];
    isRead = data['isRead'];
    type = MSXNotificationType.fromInt(data['type']);
  }
}
