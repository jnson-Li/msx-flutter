import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notifications_main_page.dart';
import 'package:msx/msx_notifications/msx_notifications_page.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_type_item_widget.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

class _Repository extends MSXNotificationsRepository {
  int loads = 0;
  int unread = 3;
  final writes = <Completer<bool?>>[];
  final listCalls = <Map<String, Object?>>[];
  bool includeDynamicGroup = false;
  Completer<List<MSXUserLetterGroupModel>?>? pendingGroup;
  bool returnNullGroup = false;
  bool throwGroupError = false;

  @override
  Future<List<MSXUserLetterGroupModel>?> getUserLetterGroup(
      {String? tag}) async {
    loads++;
    if (pendingGroup != null) {
      return pendingGroup!.future;
    }
    if (throwGroupError) {
      throw StateError('simulated group load failure');
    }
    if (returnNullGroup) {
      return null;
    }
    return [
      MSXUserLetterGroupModel(
        type: MSXNotificationType.important,
        typeCode: '4',
        unreadNum: unread,
        content: 'important preview',
      ),
      MSXUserLetterGroupModel(
        type: MSXNotificationType.system,
        typeCode: '1',
        unreadNum: unread,
        content: 'system preview',
      ),
      if (includeDynamicGroup)
        MSXUserLetterGroupModel(
          name: 'Xcard',
          typeCode: 'XCARD',
          unreadNum: 2,
          content: 'xcard preview',
        ),
    ];
  }

  @override
  Future<bool?> userLetterRead({String? userLetterId}) {
    final write = Completer<bool?>();
    writes.add(write);
    return write.future;
  }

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
    listCalls.add({'type': type, 'typeCode': typeCode, 'pageIndex': pageIndex});
    return null;
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  Future<void> open(WidgetTester tester, _Repository repository) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationsMainPage(repository: repository),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final readAll = find.byKey(const ValueKey('notifications-read-all'));

  Finder row(MSXNotificationType type) => find.byWidgetPredicate(
        (w) => w is MSXNotificationTypeItemWidget && w.type == type,
      );

  int unread(WidgetTester tester, MSXNotificationType type) =>
      tester.widget<MSXNotificationTypeItemWidget>(row(type)).unreadCount;

  testWidgets('全部已读失败保留计数，重试成功后清除计数', (tester) async {
    final repository = _Repository();
    await open(tester, repository);

    expect(unread(tester, MSXNotificationType.system), 3);
    expect(unread(tester, MSXNotificationType.important), 3);
    expect(
      tester
          .widget<MSXNotificationTypeItemWidget>(
            row(MSXNotificationType.system),
          )
          .content,
      'system preview',
    );

    await tester.tap(readAll);
    await tester.tap(readAll);
    expect(repository.writes, hasLength(1));
    repository.writes.single.complete(false);
    await tester.pumpAndSettle();
    expect(unread(tester, MSXNotificationType.system), 3);
    expect(repository.loads, 1);

    await tester.tap(readAll);
    repository.unread = 0;
    repository.writes.last.complete(true);
    await tester.pumpAndSettle();
    expect(repository.writes, hasLength(2));
    expect(unread(tester, MSXNotificationType.system), 0);
    expect(unread(tester, MSXNotificationType.important), 0);
    expect(repository.loads, 2);
  });

  testWidgets('从分类返回后重新同步未读计数', (tester) async {
    final repository = _Repository();
    await open(tester, repository);
    await tester.tap(row(MSXNotificationType.system));
    await tester.pumpAndSettle();
    final detail = find.byType(MSXNotificationsPage);
    expect(detail, findsOneWidget);

    repository.unread = 1;
    Navigator.of(tester.element(detail)).pop();
    await tester.pumpAndSettle();
    expect(repository.loads, 2);
    expect(unread(tester, MSXNotificationType.system), 1);
  });

  testWidgets('动态渲染后端返回的新增分组并传递 typeCode 查询列表', (tester) async {
    final repository = _Repository()..includeDynamicGroup = true;
    await open(tester, repository);

    final xcardRow = find.byWidgetPredicate(
      (w) => w is MSXNotificationTypeItemWidget && w.typeCode == 'XCARD',
    );
    expect(xcardRow, findsOneWidget);
    expect(find.text('Xcard'), findsOneWidget);
    expect(
      tester.widget<MSXNotificationTypeItemWidget>(xcardRow).unreadCount,
      2,
    );

    await tester.tap(xcardRow);
    await tester.pumpAndSettle();
    expect(find.byType(MSXNotificationsPage), findsOneWidget);
    expect(repository.listCalls.last['typeCode'], 'XCARD');
    expect(repository.listCalls.last['type'], isNull);
  });

  testWidgets('请求分组期间展示骨架占位，返回后展示接口分组', (tester) async {
    final completer = Completer<List<MSXUserLetterGroupModel>?>();
    final repository = _Repository()..pendingGroup = completer;

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationsMainPage(repository: repository),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(MSXNotificationShimmerWidget), findsWidgets);
    expect(find.byType(MSXNotificationTypeItemWidget), findsNothing);
    expect(find.byType(MSXEmptyDataWidget), findsNothing);

    completer.complete([
      MSXUserLetterGroupModel(
        type: MSXNotificationType.system,
        typeCode: '1',
        unreadNum: 2,
        content: 'loaded preview',
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.byType(MSXNotificationShimmerWidget), findsNothing);
    expect(find.byType(MSXNotificationTypeItemWidget), findsOneWidget);
    expect(find.text('loaded preview'), findsOneWidget);
  });

  testWidgets('分组接口返回 null 或异常时降级展示空态', (tester) async {
    final nullRepo = _Repository()..returnNullGroup = true;
    await open(tester, nullRepo);
    expect(find.byType(MSXEmptyDataWidget), findsOneWidget);
    expect(find.byType(MSXNotificationTypeItemWidget), findsNothing);

    final errorRepo = _Repository()..throwGroupError = true;
    await open(tester, errorRepo);
    expect(find.byType(MSXEmptyDataWidget), findsOneWidget);
    expect(find.byType(MSXNotificationTypeItemWidget), findsNothing);
  });
}
