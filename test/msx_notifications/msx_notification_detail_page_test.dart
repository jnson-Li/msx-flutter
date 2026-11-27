import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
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
  String? detailContent;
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
      content: detailContent ?? '<p>Full <strong>HTML</strong> Content</p>',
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
    expect(find.byType(HtmlWidget), findsOneWidget);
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
    expect(find.byType(HtmlWidget), findsOneWidget);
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

  testWidgets('详情页有 appClickUrl 时展示 #95CD21 下划线查看更多，点击后上报并跳转', (tester) async {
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
    expect(textWidget.style?.color, const Color(0xFF95CD21));
    final underlineContainer = tester.widget<Container>(
      find.byKey(const ValueKey('notification-detail-see-more-underline')),
    );
    expect(underlineContainer.padding, const EdgeInsets.only(bottom: 1));
    expect(
      (underlineContainer.decoration as BoxDecoration).border,
      const Border(
        bottom: BorderSide(
          color: Color(0xFF95CD21),
          width: 0.5,
        ),
      ),
    );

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

  testWidgets('活动公告包含大宽度表格单元格时按表格还原且在手机宽度下不溢出', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _DetailRepository()
      ..detailContent = '''
<p><strong>活动一、金秋现货礼</strong></p>
<table style="width: auto;">
<tbody>
<tr>
<td colspan="1" rowspan="1" width="578">累计RWA现货交易量</td>
<td colspan="1" rowspan="1" width="526">合约体验金总奖池</td>
</tr>
<tr>
<td colspan="1" rowspan="1" width="578">100 &le; 交易量 ＜ 500</td>
<td colspan="1" rowspan="1" width="526">2,000 USDT</td>
</tr>
</tbody>
</table>
<table style="width: auto;">
<tbody>
<tr>
<td width="444">累计合约交易量</td>
<td width="482">奖励</td>
<td width="178">奖励名额</td>
</tr>
<tr>
<td width="444">&ge; 50,000 USDT</td>
<td width="482">价值 5 USDT的\$APPL</td>
<td width="178">560</td>
</tr>
</tbody>
</table>
''';

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationDetailPage(
            letterId: 'letter-table',
            pageTitle: '中秋',
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final tables = find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == 'HtmlTable',
    );
    expect(tables, findsNWidgets(2));
    for (final element in tables.evaluate()) {
      expect(element.size!.width, lessThanOrEqualTo(375));
    }

    final col1 = tester.getTopLeft(find.text('累计RWA现货交易量', findRichText: true));
    final col2 = tester.getTopLeft(find.text('合约体验金总奖池', findRichText: true));
    final row2Col1 =
        tester.getTopLeft(find.text('100 ≤ 交易量 ＜ 500', findRichText: true));
    final row2Col2 =
        tester.getTopLeft(find.text('2,000 USDT', findRichText: true));
    expect(col2.dx, greaterThan(col1.dx));
    expect(row2Col1.dy, greaterThan(col1.dy));
    expect(row2Col2.dy, greaterThan(col2.dy));
    expect(find.text('奖励名额', findRichText: true), findsOneWidget);
    expect(find.text('560', findRichText: true), findsOneWidget);
  });

  testWidgets('正文大尺寸图片适配与协议过滤正常生效', (tester) async {
    final renderedImages = <String>[];
    final repository = _DetailRepository()
      ..detailContent = '''
<p>
  <img style="width: 888px; height: auto;" src="https://mystonks.org/files/a.png" />
  <img src="//mystonks.org/files/b.png" />
  <img src="javascript:alert(1)" />
  <span>正文说明</span>
</p>
''';

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationDetailPage(
            letterId: 'letter-img',
            pageTitle: '公告',
            repository: repository,
            imageBuilder: (_, url) {
              renderedImages.add(url);
              return SizedBox(key: ValueKey(url), width: 100, height: 40);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(renderedImages, [
      'https://mystonks.org/files/a.png',
      'https://mystonks.org/files/b.png',
    ]);
    expect(find.text('正文说明', findRichText: true), findsOneWidget);
  });

  testWidgets('正文超链接点击上报 groupCode 并触发跳转', (tester) async {
    final repository = _DetailRepository()
      ..groupCode = 'grp-link'
      ..detailContent = '<p><a href="https://t.me/MSXOfficial">加入社群</a></p>';
    String? jumpedUri;

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationDetailPage(
            letterId: 'letter-link',
            pageTitle: '公告',
            repository: repository,
            onJumpUri: (_, uri) => jumpedUri = uri,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final linkFinder = find.textContaining('加入社群', findRichText: true);
    expect(linkFinder, findsOneWidget);
    final richText = tester.widget<RichText>(linkFinder);
    final linkColors = <Color?>[];
    richText.text.visitChildren((span) {
      if (span is TextSpan && span.text?.contains('加入社群') == true) {
        linkColors.add(span.style?.color);
      }
      return true;
    });
    expect(linkColors, contains(const Color(0xFF95CD21)));
    await tester.tapAt(tester.getTopLeft(linkFinder) + const Offset(8, 8));
    await tester.pumpAndSettle();

    expect(repository.reportedGroupCode, 'grp-link');
    expect(jumpedUri, 'https://t.me/MSXOfficial');
  });

  test('resolveValidClickUrl 仅放行合法 msxpro://app.com/... 与 http(s)://... 链接', () {
    expect(
      MSXNotificationDetailPage.resolveValidClickUrl('msxpro://app.com/ipo'),
      'msxpro://app.com/ipo',
    );
    expect(
      MSXNotificationDetailPage.resolveValidClickUrl(
          '  msxpro://app.com/spot/trade?symbol=BTC_USDT  '),
      'msxpro://app.com/spot/trade?symbol=BTC_USDT',
    );
    expect(
      MSXNotificationDetailPage.resolveValidClickUrl(
          'https://msx.com/activity?id=1'),
      'https://msx.com/activity?id=1',
    );
    expect(
      MSXNotificationDetailPage.resolveValidClickUrl('http://msx.com/page'),
      'http://msx.com/page',
    );

    for (final invalid in <String?>[
      null,
      '',
      '   ',
      'www.msx.com',
      '/spot/trade',
      'abc',
      'msxpro://app.com',
      'msxpro://app.com/',
      'jcappinternal://jcapp.com/ipo',
      'msx://app.com/ipo',
      'msxpro://wrong.com/ipo',
      'javascript:alert(1)',
      'https://',
      'http://:abc',
      'https://msx.com/has space',
    ]) {
      expect(
        MSXNotificationDetailPage.resolveValidClickUrl(invalid),
        isNull,
        reason: 'Expected null for $invalid',
      );
    }
  });

  testWidgets('appClickUrl 格式非法时不展示查看更多', (tester) async {
    for (final invalidUrl in const [
      '   ',
      'www.msx.com',
      'msxpro://app.com',
      'jcappinternal://jcapp.com/ipo',
      'http://:abc',
    ]) {
      final repository = _DetailRepository()..detailAppClickUrl = invalidUrl;

      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: MSXNotificationDetailPage(
              letterId: 'letter-invalid-url',
              pageTitle: 'Notice',
              repository: repository,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('查看更多'), findsNothing,
          reason: 'Should hide see_more for $invalidUrl');
    }
  });

  testWidgets('appClickUrl 为合法 https 链接时展示查看更多并正常上报跳转', (tester) async {
    final repository = _DetailRepository()
      ..detailAppClickUrl = ' https://msx.com/event '
      ..groupCode = 'grp-web';
    String? jumpedUri;

    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationDetailPage(
            letterId: 'letter-valid-web',
            pageTitle: 'Event',
            repository: repository,
            onJumpUri: (_, uri) => jumpedUri = uri,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final seeMoreFinder = find.text('查看更多');
    expect(seeMoreFinder, findsOneWidget);
    await tester.tap(seeMoreFinder);
    await tester.pumpAndSettle();

    expect(repository.reportedGroupCode, 'grp-web');
    expect(jumpedUri, 'https://msx.com/event');
  });

  testWidgets('正文文字颜色在 light 为 #0D0E0F，dark 为 #F2F4F6', (tester) async {
    for (final entry in <MapEntry<MSXAppThemeData, Color>>[
      MapEntry(MSXAppThemeData.light(), const Color(0xFF0D0E0F)),
      MapEntry(MSXAppThemeData.dark(), const Color(0xFFF2F4F6)),
    ]) {
      final repository = _DetailRepository()
        ..detailContent = '<p>主题正文颜色验证</p>';

      await tester.pumpWidget(
        MSXAppTheme(
          theme: entry.key,
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: MSXNotificationDetailPage(
              letterId: 'letter-theme-color',
              pageTitle: 'Notice',
              repository: repository,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final htmlWidget = tester.widget<HtmlWidget>(find.byType(HtmlWidget));
      expect(htmlWidget.textStyle?.color, entry.value);
    }
  });
}
