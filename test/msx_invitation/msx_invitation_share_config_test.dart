import 'package:auto_size_text/auto_size_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:screenshot/screenshot.dart';

// 用于隔离真实网络请求的 Mock MSXRequest
class _MockMSXRequest implements MSXRequest {
  String? requestedPath;
  dynamic mockResponse;
  Object? mockError;

  @override
  Future<dynamic> get({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
    dynamic Function(Response<dynamic>)? responseDecoder,
    ResponseType? responseType,
  }) async {
    requestedPath = path;
    if (mockError != null) throw mockError!;
    return mockResponse;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
  });

  // 测试样例数据（取自接口规范与用户请求）
  final sampleJsonList = [
    {
      "lang": "en",
      "content": "111111",
      "posterUrl":
          "https://msx-demo-webstatic-8047924.s3.ap-southeast-1.amazonaws.com/1/cosmos/1d18a23b-af60-43b1-9a60-0120183f0ef2.png"
    },
    {"lang": "zh", "content": "", "posterUrl": ""},
    {"lang": "zh-hk", "content": "", "posterUrl": ""},
    {"lang": "ja", "content": "", "posterUrl": ""},
    {"lang": "ru", "content": "", "posterUrl": ""},
    {"lang": "ca", "content": "", "posterUrl": ""},
    {"lang": "tr", "content": "", "posterUrl": ""},
    {"lang": "in", "content": "", "posterUrl": ""},
    {"lang": "id", "content": "", "posterUrl": ""},
    {"lang": "th", "content": "", "posterUrl": ""},
    {"lang": "vn", "content": "", "posterUrl": ""},
    {"lang": "kr", "content": "", "posterUrl": ""}
  ];

  group('MSXShareConfigItem 序列化与多语言匹配测试', () {
    test('fromJson 与 toJson 字段正确转换', () {
      final json = {
        "lang": "en",
        "content": "Earn with MSX",
        "posterUrl": "https://example.com/poster.png"
      };

      final item = MSXShareConfigItem.fromJson(json);
      expect(item.lang, "en");
      expect(item.content, "Earn with MSX");
      expect(item.posterUrl, "https://example.com/poster.png");

      final convertedJson = item.toJson();
      expect(convertedJson['lang'], "en");
      expect(convertedJson['content'], "Earn with MSX");
      expect(convertedJson['posterUrl'], "https://example.com/poster.png");
    });

    test('matchByLang 在对应语言有内容时优先匹配对应语言', () {
      final configs = [
        MSXShareConfigItem(
          lang: "en",
          content: "English Text",
          posterUrl: "https://example.com/en.png",
        ),
        MSXShareConfigItem(
          lang: "zh",
          content: "中文合伙人文案",
          posterUrl: "https://example.com/zh.png",
        ),
      ];

      final matched =
          MSXShareConfigItem.matchByLang(configs, currentLang: "zh_CN");
      expect(matched?.lang, "zh");
      expect(matched?.content, "中文合伙人文案");
      expect(matched?.posterUrl, "https://example.com/zh.png");
    });

    test('matchByLang 在对应语言内容为空时兜底到有内容的英文配置', () {
      final configs =
          sampleJsonList.map((e) => MSXShareConfigItem.fromJson(e)).toList();

      // 当用户语言为 zh_CN，但 zh 项 posterUrl 和 content 均为空，应兜底使用 en 项配置
      final matched =
          MSXShareConfigItem.matchByLang(configs, currentLang: "zh_CN");
      expect(matched?.lang, "en");
      expect(matched?.content, "111111");
      expect(matched?.posterUrl, contains("cosmos/1d18a23b"));
    });

    test('matchByLang 当配置列表为 null 或空时安全返回 null', () {
      expect(MSXShareConfigItem.matchByLang(null), isNull);
      expect(MSXShareConfigItem.matchByLang([]), isNull);
    });
  });

  group('MSXInvitationRepository.getShareConfig 接口测试', () {
    test('接口返回数据列表时正常解析为 List<MSXShareConfigItem>', () async {
      final mockRequest = _MockMSXRequest();
      mockRequest.mockResponse = sampleJsonList;

      final repository = MSXInvitationRepository(mockRequest);
      final result = await repository.getShareConfig();

      expect(mockRequest.requestedPath, "/ex/invite/public/share/config");
      expect(result, isNotNull);
      expect(result!.length, 12);
      expect(result.first.lang, "en");
      expect(result.first.content, "111111");
    });

    test('接口返回非 List 时返回 null', () async {
      final mockRequest = _MockMSXRequest();
      mockRequest.mockResponse = null;

      final repository = MSXInvitationRepository(mockRequest);
      final result = await repository.getShareConfig();

      expect(result, isNull);
    });

    test('接口异常时抛出对应异常', () async {
      final mockRequest = _MockMSXRequest();
      mockRequest.mockError = Exception("Network connection timeout");

      final repository = MSXInvitationRepository(mockRequest);
      expect(() => repository.getShareConfig(), throwsA(isA<Exception>()));
    });
  });

  group('MSXAppShareWidget 渲染与海报配置传递测试', () {
    testWidgets('未传 shareConfig 时展示默认合伙人文案', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MSXAppShareWidget(
                isPartner: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // 应当展示默认合伙人标题
      expect(find.byType(MSXAppShareWidget), findsOneWidget);
      expect(find.byType(CachedNetworkImage), findsNothing);
    });

    testWidgets('传入 shareConfig 时展示配置的海报网络图片与文案', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      final shareConfig = MSXShareConfigItem(
        lang: "en",
        content: "Custom Partner Content 2026",
        posterUrl: "https://example.com/poster_test.png",
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MSXAppShareWidget(
                isPartner: true,
                shareConfig: shareConfig,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text("Custom Partner Content 2026"), findsOneWidget);
      expect(find.byType(CachedNetworkImage), findsOneWidget);
    });

    testWidgets('非合伙人普通分享展示普通分享标题与非合伙人中间背景图', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MSXAppShareWidget(
                isPartner: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(MSXAppShareWidget), findsOneWidget);
      expect(find.byType(CachedNetworkImage), findsNothing);

      final BuildContext elementContext =
          tester.element(find.byType(MSXAppShareWidget));
      final l10n = Lt.of(elementContext);
      expect(find.text(l10n.share_join_msx_title), findsOneWidget);
      expect(find.text(l10n.share_join_msx_subtitle), findsOneWidget);
    });

    testWidgets('小屏设备下 MSXAppShareWidget 高度不超过屏幕高减80，且标题副标题采用 AutoSizeText 正常渲染',
        (tester) async {
      tester.view.physicalSize = const Size(375, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXAppShareWidget(
              isPartner: true,
            ),
          ),
        ),
      );
      await tester.pump();

      final shareWidgetFinder = find.byType(MSXAppShareWidget);
      expect(shareWidgetFinder, findsOneWidget);

      final renderBox = tester.renderObject(shareWidgetFinder) as RenderBox;
      expect(renderBox.size.height, lessThanOrEqualTo(600 - 80));
      expect(find.byType(AutoSizeText), findsAtLeastNWidgets(2));
    });

    // 通过真实弹窗入口验证高度受限后的缩放位置，避免只检查海报原始宽度。
    for (final size in [
      const Size(375, 600),
      const Size(375, 667),
      const Size(414, 896),
    ]) {
      for (final isPartner in [false, true]) {
        testWidgets('分享海报在 $size 下水平居中（合伙人：$isPartner）', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () =>
                        showJcAppShareWidget(context, isPartner: isPartner),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();

          final poster = tester.getRect(find.byType(Screenshot));
          final sheet = tester.getRect(find.byType(MSXAppShareWidget));
          expect(poster.center.dx, closeTo(sheet.center.dx, 0.01));
          expect(poster.left - sheet.left,
              closeTo(sheet.right - poster.right, 0.01));
          expect(poster.top, greaterThan(sheet.top));
          expect(poster.bottom, lessThan(sheet.bottom));
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('不同屏幕宽度下卡片宽度动态自适应屏幕宽减32', (tester) async {
      tester.view.physicalSize = const Size(414, 896);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXAppShareWidget(
              isPartner: true,
            ),
          ),
        ),
      );
      await tester.pump();

      final containerFinder = find.descendant(
        of: find.byType(Screenshot),
        matching: find.byType(Container),
      );
      final containerBox =
          tester.renderObject(containerFinder.first) as RenderBox;
      expect(containerBox.size.width, equals(414 - 32));
    });
  });
}
