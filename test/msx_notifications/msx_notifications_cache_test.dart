import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notifications_cache.dart';
import 'package:msx/msx_notifications/msx_notifications_page.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _BatchReadRepository extends MSXNotificationsRepository {
  final List<List<String>> batchReadCalls = [];

  @override
  Future<MSXUserLetterListModel?> getUserLetterList({
    String? tag,
    int? type,
    String? typeCode,
    String? since,
    int? pageIndex,
    int pageSize = 10,
    int? transactionType,
  }) async {
    return MSXUserLetterListModel(
      list: [
        MSXUserLetterModel(
            id: '101', title: 'A', content: '<p>One</p>', isRead: 0),
        MSXUserLetterModel(
            id: '102', title: 'B', content: '<p>Two</p>', isRead: 0),
        MSXUserLetterModel(
          id: '103',
          title: 'C',
          content: '<p>Three</p>',
          appClickUrl: 'msxpro://app.com/help',
          isRead: 0,
        ),
      ],
    );
  }

  @override
  Future<bool?> userLetterReadBatch(List<String> userLetterIds) async {
    batchReadCalls.add(List<String>.of(userLetterIds));
    return true;
  }
}

void main() {
  setUp(() async {
    MSXNotificationsCache.clear();
    await Lokalise.initMock();
  });

  test('MSXNotificationsCache 按用户隔离并在切换用户时自动清空', () {
    final groupA = [MSXUserLetterGroupModel(name: '系统', typeCode: '1')];
    final pageA = [MSXNotificationWidgetModel(title: 'msgA')];

    MSXNotificationsCache.saveGroups('user-1', groupA);
    MSXNotificationsCache.saveFirstPage('user-1', ':1', pageA);

    expect(MSXNotificationsCache.getGroups('user-1')?.single.name, '系统');
    expect(MSXNotificationsCache.getFirstPage('user-1', ':1')?.single.title,
        'msgA');

    // 切换用户后返回 null，避免串号
    expect(MSXNotificationsCache.getGroups('user-2'), isNull);
    expect(MSXNotificationsCache.getFirstPage('user-2', ':1'), isNull);
  });

  test('MSXNotificationWidgetModel 预计算纯文本摘要', () {
    final model = MSXNotificationWidgetModel.fromLetter(
      MSXUserLetterModel(
        id: '1',
        title: 'Title',
        content: '<p>Hello&nbsp;<b>MSX</b></p>',
        createTime: 1700000000000,
      ),
    );

    expect(model.previewContent, 'Hello MSX');
    expect(model.formattedTime, isNotEmpty);
  });

  testWidgets('二级列表将多条未读站内信合并为一次批量已读请求', (tester) async {
    final repository = _BatchReadRepository();

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationsPage(
            type: MSXNotificationType.system,
            typeCode: '1',
            hasTitle: false,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.batchReadCalls, [
      ['101', '102'],
    ]);
  });
}
