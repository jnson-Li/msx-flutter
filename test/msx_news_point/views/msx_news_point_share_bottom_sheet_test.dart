import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_share_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Widget buildTestApp(Widget child) {
    return MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: Center(child: child),
      ),
    );
  }

  group('buildNewsPointArticleWebUrl', () {
    test('无邀请码时生成基础文章详情链接', () {
      final url = buildNewsPointArticleWebUrl(123, inviteCode: null);
      expect(url, contains('news-details/123'));
      expect(url, isNot(contains('ref=')));
    });

    test('有邀请码时附带 ref 参数', () {
      final url = buildNewsPointArticleWebUrl(123, inviteCode: 'D2M877');
      expect(url, contains('news-details/123'));
      expect(url, contains('ref=D2M877'));
    });
  });

  group('MSXNewsPointShareBottomSheet UI 渲染与交互', () {
    testWidgets('弹窗展示标题「分享」、关闭按钮「✕」及 4 个分享动作', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          const MSXNewsPointShareBottomSheet(
            articleId: 456,
            inviteCode: 'ABC999',
            customUrl: 'https://test.msxzcun.click/zh-CN/news-details/456',
          ),
        ),
      );
      await tester.pump();

      // 验证标题和关闭按钮
      expect(find.text('分享'), findsOneWidget);
      expect(find.byKey(const Key('msx_news_point_share_close_btn')),
          findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);

      // 验证 4 个分享动作项
      expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);
      expect(find.text('Telegram'), findsOneWidget);
      expect(find.text('X'), findsOneWidget);
      expect(find.text('复制'), findsOneWidget);
      expect(find.text('更多'), findsOneWidget);
      // 不应包含海报或下载按钮
      expect(find.text('下载'), findsNothing);
    });

    testWidgets('点击关闭按钮关闭弹窗', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    showMSXNewsPointShareBottomSheet(
                      context,
                      articleId: 789,
                    );
                  },
                  child: const Text('打开分享'),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('打开分享'));
      await tester.pumpAndSettle();

      expect(find.byType(MSXNewsPointShareBottomSheet), findsOneWidget);

      await tester.tap(find.byKey(const Key('msx_news_point_share_close_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(MSXNewsPointShareBottomSheet), findsNothing);
    });
  });
}
