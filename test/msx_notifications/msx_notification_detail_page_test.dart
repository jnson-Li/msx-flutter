import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notification_detail_page.dart';
import 'package:msx/msx_notifications/msx_notifications_page.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _DetailRepository extends MSXNotificationsRepository {
  String? requestedDetailId;
  String? reportedGroupCode;
  int reportClickCalls = 0;
  bool throwReportClickError = false;
  bool returnNullDetail = false;
  String? listAppClickUrl;
  String? detailAppClickUrl;
  String? groupCode;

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
          id: 'letter-100',
          title: 'System Notice',
          content: '<p>Preview <b>body</b></p>',
          appClickUrl: listAppClickUrl,
          groupCode: groupCode,
          isRead: 1,
        ),
      ],
    );
  }

  @override
  Future<MSXUserLetterModel?> getUserLetterDetail({required String id}) async {
    requestedDetailId = id;
    if (returnNullDetail) return null;
    return MSXUserLetterModel(
      id: id,
      title: 'Full Notice Title',
      subtitle: 'Notice Subtitle',
      content: '<p>Full <strong>HTML</strong> Content</p>',
      appClickUrl: detailAppClickUrl,
      groupCode: groupCode,
      createTime: 1700000000000,
    );
  }

  @override
  Future<bool?> reportUserLetterClick({required String groupCode}) async {
    reportClickCalls++;
    reportedGroupCode = groupCode;
    if (throwReportClickError) {
      throw StateError('simulated report error');
    }
    return true;
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  test('stripHtmlForPreview strips HTML tags and entities cleanly', () {
    expect(
      MSXNotificationWidget.stripHtmlForPreview(
        '<p>Hello&nbsp;<b>MSX</b></p><br/><div>World &amp; Co</div>',
      ),
      'Hello MSX World & Co',
    );
  });

  testWidgets('点击无跳转链接的站内信进入详情页并渲染 HTML 正文', (tester) async {
    final repository = _DetailRepository();
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationsPage(
            type: MSXNotificationType.system,
            typeCode: '1',
            title: 'Systems',
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Preview body'), findsOneWidget);

    await tester.tap(find.text('System Notice'));
    await tester.pumpAndSettle();

    expect(find.byType(MSXNotificationDetailPage), findsOneWidget);
    expect(repository.requestedDetailId, 'letter-100');
    expect(find.text('Full Notice Title'), findsOneWidget);
    expect(find.text('Notice Subtitle'), findsOneWidget);
    expect(find.byType(Html), findsOneWidget);
  });

  testWidgets('详情接口返回 null 时保留列表传入的初始内容', (tester) async {
    final repository = _DetailRepository()..returnNullDetail = true;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationDetailPage(
            letterId: 'letter-200',
            pageTitle: 'Important',
            repository: repository,
            initialLetter: MSXUserLetterModel(
              id: 'letter-200',
              title: 'Fallback Title',
              content: '<p>Fallback Body</p>',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fallback Title'), findsOneWidget);
    expect(find.byType(Html), findsOneWidget);
    final detailContext =
        tester.element(find.byType(MSXNotificationDetailPage));
    expect(find.text(Lt.of(detailContext).see_more), findsNothing);
  });

  testWidgets('列表消息带 appClickUrl 时仍进入详情页且不提前上报点击', (tester) async {
    final repository = _DetailRepository()
      ..listAppClickUrl = 'msxpro://app.com/ipo'
      ..detailAppClickUrl = 'msxpro://app.com/ipo'
      ..groupCode = 'grp-001';

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationsPage(
            type: MSXNotificationType.system,
            typeCode: '1',
            title: 'Systems',
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('System Notice'));
    await tester.pumpAndSettle();

    expect(find.byType(MSXNotificationDetailPage), findsOneWidget);
    expect(repository.requestedDetailId, 'letter-100');
    expect(repository.reportedGroupCode, isNull);
    expect(find.text('查看更多'), findsOneWidget);
  });

  testWidgets('详情页有 appClickUrl 时展示主题色查看更多，点击后上报并跳转', (tester) async {
    final repository = _DetailRepository()
      ..detailAppClickUrl = 'msxpro://app.com/ipo'
      ..groupCode = 'grp-002';
    String? jumpedUri;

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationDetailPage(
            letterId: 'letter-300',
            pageTitle: 'IPO',
            repository: repository,
            onJumpUri: (_, uri) => jumpedUri = uri,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final seeMoreFinder = find.text('查看更多');
    expect(seeMoreFinder, findsOneWidget);
    final textWidget = tester.widget<Text>(seeMoreFinder);
    expect(textWidget.style?.color, MSXAppThemeData.light().colors.main);

    await tester.tap(seeMoreFinder);
    await tester.pumpAndSettle();

    expect(repository.reportedGroupCode, 'grp-002');
    expect(jumpedUri, 'msxpro://app.com/ipo');
  });

  testWidgets('groupCode 为空时点击查看更多直接跳转且不上报点击', (tester) async {
    for (final emptyCode in <String?>['', null]) {
      final repository = _DetailRepository()
        ..detailAppClickUrl = 'msxpro://app.com/ipo'
        ..groupCode = emptyCode;
      String? jumpedUri;

      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: MSXNotificationDetailPage(
              letterId: 'letter-301',
              pageTitle: 'IPO',
              repository: repository,
              onJumpUri: (_, uri) => jumpedUri = uri,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('查看更多'));
      await tester.pumpAndSettle();

      expect(repository.reportClickCalls, 0);
      expect(repository.reportedGroupCode, isNull);
      expect(jumpedUri, 'msxpro://app.com/ipo');
    }
  });

  testWidgets('点击上报异常时记录日志但不阻塞详情跳转', (tester) async {
    final repository = _DetailRepository()
      ..detailAppClickUrl = 'msxpro://app.com/ipo'
      ..groupCode = 'grp-err'
      ..throwReportClickError = true;
    String? jumpedUri;

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationDetailPage(
            letterId: 'letter-302',
            pageTitle: 'IPO',
            repository: repository,
            onJumpUri: (_, uri) => jumpedUri = uri,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('查看更多'));
    await tester.pumpAndSettle();

    expect(repository.reportClickCalls, 1);
    expect(jumpedUri, 'msxpro://app.com/ipo');
  });
}
