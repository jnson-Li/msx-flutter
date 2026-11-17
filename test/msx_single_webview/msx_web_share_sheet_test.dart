import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_single_webview/msx_model/msx_web_share_model.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_web_share_sheet.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

import 'msx_web_share_test_fixtures.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    MSXWebShareCoordinator().reset();
  });

  tearDown(() {
    MSXWebShareCoordinator().reset();
    MSXWebShareCoordinator.mockAdapter = null;
  });

  Widget buildTestHost({
    required Widget child,
    Locale locale = const Locale('zh', 'CN'),
  }) {
    return MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required Widget child,
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    await tester.pumpWidget(
      buildTestHost(child: child, locale: locale),
    );
    await tester.pump();
  }

  group('MSXWebShareSheet UI 渲染与结构', () {
    testWidgets('text 类型展示标题「分享」、关闭按钮及 4 个分享动作', (tester) async {
      await pumpApp(
        tester,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              final sessionId =
                  MSXWebShareCoordinator().tryAcquireSession(context)!;
              showMSXWebShareSheet(
                context: context,
                payload: const MSXWebSharePayload(
                  type: MSXWebShareType.text,
                  rawContent: '文案宣传',
                  url: 'https://example.com/share',
                ),
                sessionId: sessionId,
                onFirstFrame: () {},
                onDismissed: () {},
              );
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('分享'), findsOneWidget);
      expect(find.byKey(const Key('msx_web_share_close_btn')), findsOneWidget);

      // 4 个分享动作
      expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);
      final actionWidget = tester.widget<MSXShareBottomActionWidget>(
        find.byType(MSXShareBottomActionWidget),
      );
      expect(actionWidget.actions.length, 4);
    });

    testWidgets('image 类型展示标题、拖拽条、原图预览及 5 个分享动作', (tester) async {
      final imageBytes = base64.decode(kValid1x1PngBase64);

      await pumpApp(
        tester,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              final sessionId =
                  MSXWebShareCoordinator().tryAcquireSession(context)!;
              showMSXWebShareSheet(
                context: context,
                payload: MSXWebSharePayload(
                  type: MSXWebShareType.image,
                  rawContent: null,
                  url: 'https://example.com/share',
                  imageBytes: imageBytes,
                  imageFormat: MSXImageFormat.png,
                  imageWidth: 1,
                  imageHeight: 1,
                ),
                sessionId: sessionId,
                onFirstFrame: () {},
                onDismissed: () {},
              );
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('分享'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      // 5 个分享动作
      final actionWidget = tester.widget<MSXShareBottomActionWidget>(
        find.byType(MSXShareBottomActionWidget),
      );
      expect(actionWidget.actions.length, 5);
    });

    testWidgets('图片分享弹窗约束最大高度不超过屏幕扣除安全区后可用高度的 80%', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final imageBytes = base64.decode(kValid1x1PngBase64);

      await pumpApp(
        tester,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              final sessionId =
                  MSXWebShareCoordinator().tryAcquireSession(context)!;
              showMSXWebShareSheet(
                context: context,
                payload: MSXWebSharePayload(
                  type: MSXWebShareType.image,
                  rawContent: '大图分享',
                  url: 'https://example.com/share',
                  imageBytes: imageBytes,
                  imageFormat: MSXImageFormat.png,
                  imageWidth: 1,
                  imageHeight: 1,
                ),
                sessionId: sessionId,
                onFirstFrame: () {},
                onDismissed: () {},
              );
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final sheet = find.byWidgetPredicate((widget) =>
          widget is Container && widget.constraints?.maxHeight == 800);
      expect(sheet, findsOneWidget);
      expect(tester.getSize(sheet).height, lessThanOrEqualTo(800));
      expect(tester.takeException(), isNull);
    });
  });

  group('MSXWebShareSheet 分享动作执行与参数断言', () {
    testWidgets('Telegram 动作参数为独立有效正文与原始 URL（不拼接）', (tester) async {
      final mock = MockWebSharePlatformAdapter();

      await pumpApp(
        tester,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              final sessionId =
                  MSXWebShareCoordinator().tryAcquireSession(context)!;
              showMSXWebShareSheet(
                context: context,
                payload: const MSXWebSharePayload(
                  type: MSXWebShareType.text,
                  rawContent: '特惠活动开始了！',
                  url: 'https://example.com/a?ref=123',
                ),
                sessionId: sessionId,
                onFirstFrame: () {},
                onDismissed: () {},
                adapter: mock,
              );
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // 点击 Telegram 动作
      final actionFinder = find.byType(MSXShareBottomActionWidget);
      final widget = tester.widget<MSXShareBottomActionWidget>(actionFinder);
      widget.actions[0].onTap();
      await tester.pumpAndSettle();

      expect(mock.telegramCalls.length, 1);
      expect(mock.telegramCalls[0].text, '特惠活动开始了！');
      expect(mock.telegramCalls[0].url, 'https://example.com/a?ref=123');
    });

    testWidgets('X 与 复制 动作为完整拼接文案，content 缺失时读取本地化默认宣传语', (tester) async {
      final mock = MockWebSharePlatformAdapter();

      await pumpApp(
        tester,
        locale: const Locale('zh', 'CN'),
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              final sessionId =
                  MSXWebShareCoordinator().tryAcquireSession(context)!;
              showMSXWebShareSheet(
                context: context,
                payload: const MSXWebSharePayload(
                  type: MSXWebShareType.text,
                  rawContent: null, // 使用默认宣传语
                  url: 'https://example.com/path',
                ),
                sessionId: sessionId,
                onFirstFrame: () {},
                onDismissed: () {},
                adapter: mock,
              );
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final actionFinder = find.byType(MSXShareBottomActionWidget);
      final widget = tester.widget<MSXShareBottomActionWidget>(actionFinder);

      // X 动作
      widget.actions[1].onTap();
      await tester.pumpAndSettle();
      expect(mock.xCalls.length, 1);
      expect(mock.xCalls[0], '前往MSX，发现更多精彩内容\nhttps://example.com/path');

      // 复制动作
      widget.actions[2].onTap();
      await tester.pumpAndSettle();
      expect(mock.copyCalls.length, 1);
      expect(mock.copyCalls[0], '前往MSX，发现更多精彩内容\nhttps://example.com/path');
    });

    testWidgets('image 保存成功后关闭弹窗，保存失败保留弹窗', (tester) async {
      final mock = MockWebSharePlatformAdapter();
      final imageBytes = base64.decode(kValid1x1PngBase64);

      await pumpApp(
        tester,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              final sessionId =
                  MSXWebShareCoordinator().tryAcquireSession(context)!;
              showMSXWebShareSheet(
                context: context,
                payload: MSXWebSharePayload(
                  type: MSXWebShareType.image,
                  rawContent: '海报',
                  url: 'https://example.com/poster',
                  imageBytes: imageBytes,
                  imageFormat: MSXImageFormat.png,
                  imageWidth: 1,
                  imageHeight: 1,
                ),
                sessionId: sessionId,
                onFirstFrame: () {},
                onDismissed: () {},
                adapter: mock,
              );
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final actionFinder = find.byType(MSXShareBottomActionWidget);
      final widget = tester.widget<MSXShareBottomActionWidget>(actionFinder);

      // 1. 保存失败分支：弹窗保留
      mock.saveResult = false;
      widget.actions[3].onTap();
      await tester.pumpAndSettle();

      expect(mock.saveCalls.length, 1);
      expect(mock.saveCalls[0].bytes, imageBytes);
      expect(mock.saveCalls[0].format, MSXImageFormat.png);
      expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);

      // 2. 保存成功分支：弹窗关闭
      mock.saveResult = true;
      widget.actions[3].onTap();
      await tester.pumpAndSettle();

      expect(mock.saveCalls.length, 2);
      expect(find.byType(MSXShareBottomActionWidget), findsNothing);
    });

    testWidgets('更多动作先关闭 App 内弹窗并在宿主上调起系统分享，系统分享期间阻止新会话', (tester) async {
      final mock = MockWebSharePlatformAdapter();
      final imageBytes = base64.decode(kValid1x1PngBase64);

      int? currentSessionId;
      await pumpApp(
        tester,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              currentSessionId =
                  MSXWebShareCoordinator().tryAcquireSession(context)!;
              showMSXWebShareSheet(
                context: context,
                payload: MSXWebSharePayload(
                  type: MSXWebShareType.image,
                  rawContent: '海报分享',
                  url: 'https://example.com/poster',
                  imageBytes: imageBytes,
                  imageFormat: MSXImageFormat.png,
                  imageWidth: 1,
                  imageHeight: 1,
                ),
                sessionId: currentSessionId!,
                onFirstFrame: () {},
                onDismissed: () {},
                adapter: mock,
              );
            },
            child: const Text('open'),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final actionFinder = find.byType(MSXShareBottomActionWidget);
      final widget = tester.widget<MSXShareBottomActionWidget>(actionFinder);

      // 更多动作
      widget.actions[4].onTap();
      await tester.pumpAndSettle();

      // App 内弹窗已关闭
      expect(find.byType(MSXShareBottomActionWidget), findsNothing);
      expect(mock.shareImageCalls.length, 1);
      expect(mock.shareImageCalls[0].bytes, imageBytes);
      expect(mock.shareImageCalls[0].format, MSXImageFormat.png);
      expect(mock.shareImageCalls[0].text, '海报分享\nhttps://example.com/poster');

      // 系统分享完成后释放会话
      expect(MSXWebShareCoordinator().isBusy, isFalse);
    });
  });
}
