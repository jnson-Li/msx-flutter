import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_announcement_repository.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_announcement_detail_page.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_information_feed.dart';
import 'package:msx/msx_notifications/msx_notification_detail_page.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

class _DetailAdapter implements HttpClientAdapter {
  RequestOptions? request;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    request = options;
    requests.add(options);
    final data = options.path.endsWith('announce-category/list')
        ? {
            'list': [
              {'id': 6, 'name': '活动', 'urlSlug': 'activity'}
            ]
          }
        : options.path.endsWith('article/list')
            ? {
                'list': List.generate(
                    options.data['pageIndex'] == 1 ? 10 : 1,
                    (i) => {
                          'uniqueId': '${options.data['pageIndex']}-$i',
                          'title': '公告$i'
                        })
              }
            : {'uniqueId': 'id-1', 'title': '标题', 'content': '<p>正文</p>'};
    return ResponseBody.fromString(
      jsonEncode({'code': 0, 'data': data}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json']
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUpAll(() async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        (_) async => ['none']);
    messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
        (_) async => null);
    await Lokalise.initMock();
  });

  testWidgets('公开列表的第二页也清除登录凭据', (tester) async {
    final adapter = _DetailAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      options.headers['Authorization'] = 'Bearer test-token';
      handler.next(options);
    }));
    addTearDown(() => dio.close());
    final controller = MSXHomeInformationController(
        announcements: MSXHomeAnnouncementRepository(detailDio: dio));
    addTearDown(controller.dispose);
    await tester.runAsync(() async {
      await controller.loadAnnouncements();
      await controller.loadMoreAnnouncements();
    });
    expect(controller.notices.length, 11);
    expect(adapter.requests.last.data['pageIndex'], 2);
    expect(
        adapter.requests
            .every((request) => request.headers['Authorization'] == ''),
        isTrue);
  });

  testWidgets('公开详情清除自动附加的登录凭据并解包真实接口响应', (tester) async {
    final adapter = _DetailAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      options.headers['Authorization'] = 'Bearer test-token';
      options.headers['userId'] = 'test-user';
      handler.next(options);
    }));
    addTearDown(() => dio.close());
    final repository = MSXHomeAnnouncementRepository(detailDio: dio);
    final detail = await tester.runAsync(() => repository.detail('id-1'));
    expect(detail!.content, '<p>正文</p>');
    expect(adapter.request!.uri.path, '/api/v1/help-center/article/detail');
    expect(adapter.request!.data['uniqueId'], 'id-1');
    expect(adapter.request!.headers['Authorization'], '');
    expect(adapter.request!.headers['userId'], '');
    expect(adapter.request!.headers['token'], '');
    expect(adapter.request!.headers['source'], 'web');
  });

  test('公开详情通过 uniqueId 请求并将秒级发布时间转换为毫秒', () async {
    String? path;
    Map<String, dynamic>? body;
    final repository = MSXHomeAnnouncementRepository(post: (p, data) async {
      path = p;
      body = data;
      return {
        'uniqueId': 'id-1',
        'title': '活动',
        'content': '<p>正文</p>',
        'publishTime': 1795177860
      };
    });
    final detail = await repository.detail('id-1');
    expect(path, '/api/v1/help-center/article/detail');
    expect(body, {'uniqueId': 'id-1'});
    expect(detail.content, '<p>正文</p>');
    expect(detail.publishTime, 1795177860000);
    await expectLater(repository.detail(' '), throwsArgumentError);
  });

  test('详情兼容毫秒和无效时间，错误响应抛出异常', () async {
    dynamic response = {
      'title': '标题',
      'content': '',
      'publishTime': '1795177860000'
    };
    final repository =
        MSXHomeAnnouncementRepository(post: (_, __) async => response);
    expect((await repository.detail('id')).publishTime, 1795177860000);
    response = {'title': '标题', 'content': '', 'publishTime': 'invalid'};
    expect((await repository.detail('id')).publishTime, isNull);
    response = {'title': '标题'};
    await expectLater(repository.detail('id'), throwsFormatException);
  });

  testWidgets('首页点击公告请求公开详情并使用原生正文页面', (tester) async {
    final pending = Completer<dynamic>();
    final calls = <String>[];
    final repository = MSXHomeAnnouncementRepository(post: (path, data) {
      calls.add(path);
      return pending.future;
    });
    final controller = MSXHomeInformationController(announcements: repository);
    controller.category = const MSXHomeAnnouncementCategory(
        id: 6, name: '活动公告', slug: 'activity');
    controller.notices = [
      const MSXHomeAnnouncement(id: 'id-1', title: '首页公告', slug: 'notice')
    ];
    addTearDown(controller.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: MSXHomeInformationBody(controller: controller)),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('首页公告'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MSXHomeAnnouncementDetailPage), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.text('公告'), findsOneWidget);
    expect(calls, ['/api/v1/help-center/article/detail']);
    pending.complete({
      'uniqueId': 'id-1',
      'title': '完整标题',
      'content': '<p>正文内容</p>',
      'publishTime': 1795177860
    });
    await tester.pumpAndSettle();
    expect(find.byType(MSXNotificationDetailPage), findsOneWidget);
    expect(find.byType(HtmlWidget), findsOneWidget);
    expect(find.text('完整标题'), findsOneWidget);
    expect(find.text('公告'), findsOneWidget);
    expect(find.byType(MSXWebViewPage), findsNothing);
    expect(calls.length, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('公开详情失败可重试，正文图片由原生组件渲染', (tester) async {
    var requests = 0;
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      requests++;
      if (requests == 1) throw StateError('offline');
      return {
        'title': '活动标题',
        'content': '<p>内容</p><img src="https://example.com/p.png">',
        'publishTime': 1795177860000
      };
    });
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXHomeAnnouncementDetailPage(
          notice: const MSXHomeAnnouncement(
              id: 'id-1', title: '活动', slug: 'notice'),
          categorySlug: 'activity',
          repository: repository,
          imageBuilder: (_, url) => Text('图片:$url'),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('加载失败，点击重试'), findsOneWidget);
    expect(find.text('公告'), findsOneWidget);
    await tester.tap(find.text('加载失败，点击重试'));
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(find.text('活动标题'), findsOneWidget);
    expect(find.text('图片:https://example.com/p.png'), findsOneWidget);
  });
  testWidgets('活动报名调用接口并显示服务端结果，普通链接交给 WebView', (tester) async {
    final signupResults = <String>[];
    final requests = <String>[];
    final otherUrls = <String>[];
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      requests.add(path);
      if (path.endsWith('activity-signup'))
        return {'success': false, 'message': '当前活动已结束'};
      return {
        'uniqueId': 'id-1',
        'title': '活动标题',
        'content':
            '<p><a href="sign-up">立即报名</a></p><p><a href="https://example.com/">链接</a></p>',
      };
    });
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXHomeAnnouncementDetailPage(
          notice: const MSXHomeAnnouncement(
              id: 'id-1', title: '活动', slug: 'notice'),
          categorySlug: 'activity',
          repository: repository,
          isLoggedIn: () => true,
          onSignupResult: (success, message) => signupResults.add(message),
          onOpenLink: (_, url) => otherUrls.add(url),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final html = tester.widget<HtmlWidget>(find.byType(HtmlWidget));
    await html.onTapUrl!('sign-up');
    await tester.pump();
    await html.onTapUrl!('https://example.com/');
    await tester.pump();
    expect(signupResults, ['当前活动已结束']);
    expect(requests.last, '/api/v1/help-center/article/activity-signup');
    expect(otherUrls, ['https://example.com/']);
  });

  testWidgets('详情请求期间离开页面，迟到结果不会更新已销毁页面', (tester) async {
    final pending = Completer<dynamic>();
    final repository =
        MSXHomeAnnouncementRepository(post: (_, __) => pending.future);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXHomeAnnouncementDetailPage(
          notice: const MSXHomeAnnouncement(
              id: 'id-1', title: '活动', slug: 'notice'),
          categorySlug: 'activity',
          repository: repository,
        ),
      ),
    ));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete({'title': '迟到的公告', 'content': '<p>正文</p>'});
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('未登录报名跳转登录且不调用报名接口', (tester) async {
    var loginCalls = 0;
    var signups = 0;
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('activity-signup')) signups++;
      return {'title': '标题', 'content': '<a href="sign-up">报名</a>'};
    });
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXHomeAnnouncementDetailPage(
          notice: const MSXHomeAnnouncement(id: 'id', title: '标题', slug: 's'),
          categorySlug: 'activity',
          repository: repository,
          isLoggedIn: () => false,
          onLogin: () => loginCalls++,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester
        .widget<HtmlWidget>(find.byType(HtmlWidget))
        .onTapUrl!('sign-up');
    expect(loginCalls, 1);
    expect(signups, 0);
  });

  testWidgets('报名请求进行中禁止重复提交，成功后提示', (tester) async {
    final pending = Completer<dynamic>();
    var signups = 0;
    final results = <bool>[];
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('activity-signup')) {
        signups++;
        expect(data['uniqueId'], 'id');
        return pending.future;
      }
      return {'title': '标题', 'content': '<a href="sign-up">报名</a>'};
    });
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXHomeAnnouncementDetailPage(
          notice: const MSXHomeAnnouncement(id: 'id', title: '标题', slug: 's'),
          categorySlug: 'activity',
          repository: repository,
          isLoggedIn: () => true,
          onSignupResult: (success, _) => results.add(success),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final html = tester.widget<HtmlWidget>(find.byType(HtmlWidget));
    await html.onTapUrl!('sign-up');
    await html.onTapUrl!('sign-up');
    expect(signups, 1);
    pending.complete({'success': true});
    await tester.pump();
    expect(results, [true]);
  });
}
