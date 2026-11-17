import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notifications_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class _Repository extends MSXNotificationsRepository {
  final requests = <List<Object?>>[];
  bool empty = false;
  Completer<MSXUserLetterListModel?>? delayed;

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
    requests.add([transactionType, since, typeCode, pageIndex]);
    if (delayed != null) return delayed!.future;
    return MSXUserLetterListModel(list: [
      if (!empty && since == null)
        MSXUserLetterModel(
          id: 'cursor-$transactionType',
          title: 'listing',
          isRead: 1,
        ),
    ]);
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  Future<void> openPage(WidgetTester tester, _Repository repository) async {
    final original = Global.channelConfigModel;
    addTearDown(() => Global.channelConfigModel = original);
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideFutures: false),
    );
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXNotificationsPage(
          type: MSXNotificationType.latestOnline,
          hasTitle: false,
          repository: repository,
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  SmartRefresher visibleList(WidgetTester tester) =>
      tester.widget(find.byType(SmartRefresher).hitTestable());

  testWidgets('现货和合约分页各自使用所属列表游标', (tester) async {
    final repository = _Repository();
    await openPage(tester, repository);

    visibleList(tester).onLoading!();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Tab).last);
    await tester.pumpAndSettle();
    visibleList(tester).onLoading!();
    await tester.pumpAndSettle();

    expect(repository.requests, [
      [1, null, '2', null],
      [2, null, '2', null],
      [1, 'cursor-1', '2', null],
      [2, 'cursor-2', '2', null],
    ]);
  });

  testWidgets('空列表触底不发请求，销毁后的刷新响应被丢弃', (tester) async {
    final repository = _Repository()..empty = true;
    await openPage(tester, repository);
    visibleList(tester).onLoading!();
    expect(repository.requests, [
      [1, null, '2', null],
      [2, null, '2', null]
    ]);

    final delayed = Completer<MSXUserLetterListModel?>();
    repository.delayed = delayed;
    visibleList(tester).onRefresh!();
    expect(repository.requests.last, [1, null, '2', null]);
    await tester.pumpWidget(const SizedBox());
    delayed.complete(MSXUserLetterListModel(list: []));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('加载更多失败保留原列表并允许使用同一游标重试', (tester) async {
    final repository = _Repository();
    await openPage(tester, repository);
    expect(find.text('listing'), findsOneWidget);

    final delayed = Completer<MSXUserLetterListModel?>();
    repository.delayed = delayed;
    visibleList(tester).onLoading!();
    visibleList(tester).onLoading!();
    expect(repository.requests.length, 3);
    delayed.completeError(StateError('simulated pagination failure'));
    await tester.pumpAndSettle();
    expect(find.text('listing'), findsOneWidget);

    repository.delayed = null;
    visibleList(tester).onLoading!();
    await tester.pumpAndSettle();

    expect(repository.requests.skip(2), [
      [1, 'cursor-1', '2', null],
      [1, 'cursor-1', '2', null],
    ]);
    expect(find.text('listing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('重要公告使用 pageIndex 翻页而不传 since', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXNotificationsPage(
          type: MSXNotificationType.important,
          typeCode: '4',
          hasTitle: false,
          repository: repository,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    visibleList(tester).onLoading!();
    await tester.pumpAndSettle();

    expect(repository.requests, [
      [null, null, '4', 1],
      [null, null, '4', 2],
    ]);
  });
}
