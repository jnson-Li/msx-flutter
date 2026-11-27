import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';

void main() {
  test('通知列表保留未读状态、分页总数、分组编码及跳转字段', () {
    final result = MSXUserLetterListModel.fromMap({
      'unreadNum': 1,
      'total': 42,
      'list': [
        {
          'id': 'web-letter',
          'type': 4,
          'typeCode': '4',
          'groupCode': 'GRP-WEB',
          'subtitle': 'sub',
          'isRead': 1,
          'linkType': 1,
          'webClickUrl': 'https://example.com/help',
        },
        {
          'id': 'app-letter',
          'type': 1,
          'typeCode': '1',
          'groupCode': 'GRP-APP',
          'isRead': 0,
          'linkType': 2,
          'appClickUrl': 'msxpro://app.com/notifications',
        },
      ],
    });

    expect(result.unreadNum, 1);
    expect(result.total, 42);
    expect(
        result.list!.map((letter) => letter.id), ['web-letter', 'app-letter']);
    final web = result.list!.first;
    expect(web.type, MSXNotificationType.important);
    expect(web.typeCode, '4');
    expect(web.groupCode, 'GRP-WEB');
    expect(web.subtitle, 'sub');
    expect(web.isRead, 1);
    expect(web.linkType, 1);
    expect(web.webClickUrl, 'https://example.com/help');
    expect(web.appClickUrl, isNull);

    final app = result.list!.last;
    expect(app.type, MSXNotificationType.system);
    expect(app.typeCode, '1');
    expect(app.groupCode, 'GRP-APP');
    expect(app.isRead, 0);
    expect(app.linkType, 2);
    expect(app.appClickUrl, 'msxpro://app.com/notifications');
    expect(app.webClickUrl, isNull);
  });

  test('未知通知分类保留动态 typeCode、图标与未读数', () {
    final group = MSXUserLetterGroupModel.fromMap({
      'name': 'Xcard',
      'type': 99,
      'typeCode': 'XCARD',
      'iconDay': 'https://cdn.example.com/xcard-day.svg',
      'iconNight': 'https://cdn.example.com/xcard-night.svg',
      'unreadNum': 3,
    });

    expect(group.type, isNull);
    expect(group.typeCode, 'XCARD');
    expect(group.effectiveTypeCode, 'XCARD');
    expect(group.iconDay, 'https://cdn.example.com/xcard-day.svg');
    expect(group.iconNight, 'https://cdn.example.com/xcard-night.svg');
    expect(group.name, 'Xcard');
    expect(group.unreadNum, 3);
  });

  test('站内信详情模型保留 64 位字符串 id 并将整型 id 安全转字符串而不被 uniqueId 覆盖', () {
    final fromString = MSXUserLetterModel.fromMap({
      'id': '7523709018646505472',
      'uniqueId': 'route-unique-001',
    });
    expect(fromString.id, '7523709018646505472');

    final fromInt = MSXUserLetterModel.fromMap({
      'id': 9007199254740993,
      'uniqueId': 'route-unique-002',
    });
    expect(fromInt.id, '9007199254740993');
  });
}
