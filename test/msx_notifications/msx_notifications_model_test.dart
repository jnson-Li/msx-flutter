import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';

void main() {
  test('通知列表保留未读状态以及网页和原生跳转字段', () {
    final result = MSXUserLetterListModel.fromMap({
      'unreadNum': 1,
      'list': [
        {
          'id': 'web-letter',
          'type': 4,
          'isRead': 1,
          'linkType': 1,
          'webClickUrl': 'https://example.com/help',
        },
        {
          'id': 'app-letter',
          'type': 1,
          'isRead': 0,
          'linkType': 2,
          'appClickUrl': 'msxpro://app.com/notifications',
        },
      ],
    });

    expect(result.unreadNum, 1);
    expect(
        result.list!.map((letter) => letter.id), ['web-letter', 'app-letter']);
    final web = result.list!.first;
    expect(web.type, MSXNotificationType.important);
    expect(web.isRead, 1);
    expect(web.linkType, 1);
    expect(web.webClickUrl, 'https://example.com/help');
    expect(web.appClickUrl, isNull);

    final app = result.list!.last;
    expect(app.type, MSXNotificationType.system);
    expect(app.isRead, 0);
    expect(app.linkType, 2);
    expect(app.appClickUrl, 'msxpro://app.com/notifications');
    expect(app.webClickUrl, isNull);
  });

  test('未知通知分类仍保留服务端分组和未读数', () {
    final group = MSXUserLetterGroupModel.fromMap({
      'name': 'new category',
      'type': 99,
      'unreadNum': 3,
    });

    expect(group.type, isNull);
    expect(group.name, 'new category');
    expect(group.unreadNum, 3);
  });
}
