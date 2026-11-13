import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_share_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_share_text.dart';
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
    test('分类、id 与 alias 齐全时拼成 research/{分类}/{id-alias}', () {
      final url = buildNewsPointArticleWebUrl(
        123,
        alias: 'apple-earnings',
        categorySlug: 'k_earn',
        inviteCode: null,
      );
      expect(url, endsWith('/research/k_earn/123-apple-earnings'));
      expect(url, isNot(contains('news-details')));
      expect(url, isNot(contains('ref=')));
    });

    test('有邀请码时附带 ref 参数', () {
      final url = buildNewsPointArticleWebUrl(
        123,
        alias: 'a',
        categorySlug: 'k_earn',
        inviteCode: 'D2M877',
      );
      expect(url, contains('/research/k_earn/123-a?ref=D2M877'));
    });

    test('alias 缺失时只用 id，id 缺失时只用 alias，都缺失时只到分类', () {
      expect(
        buildNewsPointArticleWebUrl(123, alias: '', categorySlug: 'k_earn'),
        endsWith('/research/k_earn/123'),
      );
      expect(
        buildNewsPointArticleWebUrl(0, alias: 'only-alias', categorySlug: 'k'),
        endsWith('/research/k/only-alias'),
      );
      expect(
        buildNewsPointArticleWebUrl(0, alias: null, categorySlug: 'k'),
        endsWith('/research/k'),
      );
    });

    test('没有分类时回退到 /research，并保留邀请码', () {
      final url = buildNewsPointArticleWebUrl(
        123,
        alias: 'a',
        categorySlug: '  ',
        inviteCode: 'D2M877',
      );
      expect(url, endsWith('/research?ref=D2M877'));
      // 语言前缀由站点配置决定，路径仍紧跟域名与语言之后
      expect(url, matches(RegExp(r'^https?://[^/]+/[^/]+/research\?ref=')));
    });

    test('alias 中的特殊字符会被转义，避免破坏链接结构', () {
      final url = buildNewsPointArticleWebUrl(
        1,
        alias: 'a/b c',
        categorySlug: 'k',
      );
      expect(url, endsWith('/research/k/1-a%2Fb%20c'));
    });

    test('分享文案保留宣传语并换行拼接 research 链接', () {
      final url = buildNewsPointArticleWebUrl(
        123,
        alias: 'a',
        categorySlug: 'k_earn',
      );
      final text = buildNewsPointShareText(url: url, isZh: true);
      expect(text, '前往MSX， 发现更多精彩内容\n$url');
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
