import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notifications_cache.dart';
import 'package:msx/msx_notifications/msx_notifications_main_page.dart';
import 'package:msx/msx_notifications/msx_notifications_page.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_intercom_service.dart';
import 'package:msx/msx_untils/msx_push_device_service.dart';

class _NoopIntercomGateway implements MSXIntercomGateway {
  @override
  Future<void> displayMessages() async {}
  @override
  Stream<dynamic> getUnreadStream() => const Stream<dynamic>.empty();
  @override
  Future<void> initialize() async {}
  @override
  Future<void> loginIdentifiedUser(String userId) async {}
  @override
  Future<void> loginUnidentifiedUser() async {}
  @override
  Future<void> logout() async {}
  @override
  Future<void> setUserHash(String hash) async {}
  @override
  Future<void> setUserJwt(String jwt) async {}
  @override
  Future<int> unreadConversationCount() async => 0;
  @override
  Future<void> updateLanguage(String language) async {}
  @override
  Future<void> updateProfile(MSXIntercomProfile profile) async {}
}

class _CacheTestUserManager extends MSXUserInfoManager {
  _CacheTestUserManager()
      : super(
          intercom: MSXIntercomService(gateway: _NoopIntercomGateway()),
          pushDeviceService: MSXPushDeviceService(
            fetchRegistrationId: () async => '',
            retryInterval: Duration.zero,
            maxRetries: 1,
          ),
        );

  @override
  Future<void> clearWebViewSession() async {}
  @override
  void clearCachedUserInfoStorage() {}
  @override
  void refreshCityCodeAfterClear() {}
  @override
  void clearCrashlyticsUserIdentifier() {}
}

class _SwrRepository extends MSXNotificationsRepository {
  final groupCompleter = Completer<List<MSXUserLetterGroupModel>?>();
  final listCompleter = Completer<MSXUserLetterListModel?>();

  @override
  Future<List<MSXUserLetterGroupModel>?> getUserLetterGroup({String? tag}) =>
      groupCompleter.future;

  @override
  Future<MSXUserLetterListModel?> getUserLetterList({
    String? tag,
    int? type,
    String? typeCode,
    String? since,
    int? pageIndex,
    int pageSize = 10,
    int? transactionType,
  }) =>
      listCompleter.future;
}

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

  test('空 userId 禁止写入或读取站内信缓存并清理已有用户缓存', () {
    MSXNotificationsCache.saveGroups(
      'user-1',
      [MSXUserLetterGroupModel(name: '系统', typeCode: '1')],
    );
    MSXNotificationsCache.saveFirstPage(
      'user-1',
      ':1',
      [MSXNotificationWidgetModel(title: 'msgA')],
    );

    expect(MSXNotificationsCache.getGroups(''), isNull);
    expect(MSXNotificationsCache.getFirstPage('', ':1'), isNull);

    MSXNotificationsCache.saveGroups(
      '',
      [MSXUserLetterGroupModel(name: '未登录', typeCode: '1')],
    );
    MSXNotificationsCache.saveFirstPage(
      '',
      ':1',
      [MSXNotificationWidgetModel(title: 'anon')],
    );
    expect(MSXNotificationsCache.getGroups(''), isNull);
    expect(MSXNotificationsCache.getFirstPage('', ':1'), isNull);
    expect(MSXNotificationsCache.getGroups('user-1'), isNull);
  });

  test('clearUserInfo 同步清空 MSXNotificationsCache', () async {
    final session = MSXUserInfoCase();
    final previous = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previous);
    session.setUserInfoCase = MSXUserInfoModel(userId: 77, token: 'tok-77');

    MSXNotificationsCache.saveGroups(
      '77',
      [MSXUserLetterGroupModel(name: '系统', typeCode: '1')],
    );
    MSXNotificationsCache.saveFirstPage(
      '77',
      ':1',
      [MSXNotificationWidgetModel(title: 'cached-msg')],
    );

    await _CacheTestUserManager().clearUserInfo(skipPushUnbind: true);

    expect(MSXNotificationsCache.getGroups('77'), isNull);
    expect(MSXNotificationsCache.getFirstPage('77', ':1'), isNull);
  });

  testWidgets('首页命中缓存时先渲染缓存分组并在接口返回后静默刷新', (tester) async {
    final session = MSXUserInfoCase();
    final previous = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previous);
    session.setUserInfoCase = MSXUserInfoModel(userId: 42, token: 'tok-42');

    MSXNotificationsCache.saveGroups('42', [
      MSXUserLetterGroupModel(
        type: MSXNotificationType.system,
        typeCode: '1',
        name: 'Systems',
        unreadNum: 3,
        content: 'cached preview',
      ),
    ]);
    final repository = _SwrRepository();

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationsMainPage(
            repository: repository,
            enableCache: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('cached preview'), findsOneWidget);
    expect(find.byType(MSXNotificationShimmerWidget), findsNothing);

    repository.groupCompleter.complete([
      MSXUserLetterGroupModel(
        type: MSXNotificationType.system,
        typeCode: '1',
        name: 'Systems',
        unreadNum: 1,
        content: 'fresh preview',
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('fresh preview'), findsOneWidget);
    expect(MSXNotificationsCache.getGroups('42')?.single.content, 'fresh preview');
  });

  testWidgets('二级列表命中缓存时先渲染首屏消息并在接口返回后静默刷新', (tester) async {
    final session = MSXUserInfoCase();
    final previous = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previous);
    session.setUserInfoCase = MSXUserInfoModel(userId: 42, token: 'tok-42');

    MSXNotificationsCache.saveFirstPage('42', ':1', [
      MSXNotificationWidgetModel(
        title: 'Cached Msg',
        content: 'cached body',
        isRead: true,
      )..id = '10',
    ]);
    final repository = _SwrRepository();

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
            enableCache: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Cached Msg'), findsOneWidget);
    expect(find.byType(MSXNotificationShimmerWidget), findsNothing);

    repository.listCompleter.complete(
      MSXUserLetterListModel(list: [
        MSXUserLetterModel(
          id: '11',
          title: 'Fresh Msg',
          content: '<p>fresh body</p>',
          isRead: 1,
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fresh Msg'), findsOneWidget);
    expect(
      MSXNotificationsCache.getFirstPage('42', ':1')?.single.title,
      'Fresh Msg',
    );
  });
}
