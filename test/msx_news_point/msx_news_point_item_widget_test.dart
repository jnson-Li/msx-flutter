import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_item_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';

/// [locale] 为空时不挂载本地化代理，供不依赖文案的组件测试使用
Widget _wrapWithTheme(Widget child, {Locale? locale}) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: locale == null ? null : Lt.localizationsDelegates,
      supportedLocales:
          locale == null ? const [Locale('en')] : Lt.supportedLocales,
      home: Scaffold(
        body: child,
      ),
    ),
  );
}

void main() {
  // 本地化代理依赖 Lokalise 单例，单测使用官方 mock 初始化
  setUp(() async => Lokalise.initMock());

  group('MSXNewsPointItemWidget Tests', () {
    testWidgets('renders title, abstract and reacts to tap', (tester) async {
      bool tapped = false;
      const item = MSXNewsPointArticleItem(
        articleId: 88,
        title: '英伟达财报大超预期',
        abstractText: 'AI算力芯片供不应求...',
        coverImgUrl: null,
        ctime: 1761900000000,
      );

      await tester.pumpWidget(
        _wrapWithTheme(
          MSXNewsPointItemWidget(
            item: item,
            onTap: () {
              tapped = true;
            },
          ),
          locale: const Locale('zh', 'CN'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('英伟达财报大超预期'), findsOneWidget);
      expect(find.text('AI算力芯片供不应求...'), findsOneWidget);

      await tester.tap(find.byType(MSXNewsPointItemWidget));
      expect(tapped, isTrue);
    });

    testWidgets('publish time follows the app language', (tester) async {
      // 刚发布的文章：创建时间取当前时间，落在“刚刚发布”区间
      final item = MSXNewsPointArticleItem(
        articleId: 1,
        title: 't',
        ctime: DateTime.now().millisecondsSinceEpoch,
      );
      final cases = <Locale, String>{
        const Locale('zh', 'CN'): '刚刚发布',
        const Locale('zh', 'TW'): '剛剛發佈',
        const Locale('en'): 'Just published',
        const Locale('ja'): 'たった今公開',
        const Locale('ko'): '방금 게시됨',
      };
      for (final entry in cases.entries) {
        await tester.pumpWidget(_wrapWithTheme(
          MSXNewsPointItemWidget(item: item),
          locale: entry.key,
        ));
        await tester.pumpAndSettle();
        expect(find.text(entry.value), findsOneWidget,
            reason: 'locale ${entry.key}');
      }
    });

    testWidgets('hours ago text is localized with the hour count',
        (tester) async {
      final item = MSXNewsPointArticleItem(
        articleId: 1,
        title: 't',
        ctime: DateTime.now()
            .subtract(const Duration(hours: 5, minutes: 1))
            .millisecondsSinceEpoch,
      );
      final cases = <Locale, String>{
        const Locale('zh', 'CN'): '5小时前发布',
        const Locale('zh', 'TW'): '5小時前發佈',
        const Locale('en'): 'Published 5h ago',
        const Locale('ja'): '5時間前に公開',
        const Locale('ko'): '5시간 전 게시됨',
      };
      for (final entry in cases.entries) {
        await tester.pumpWidget(_wrapWithTheme(
          MSXNewsPointItemWidget(item: item),
          locale: entry.key,
        ));
        await tester.pumpAndSettle();
        expect(find.text(entry.value), findsOneWidget,
            reason: 'locale ${entry.key}');
      }
    });

    testWidgets('renders skeleton list and detail without crashing',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const MSXNewsPointSkeletonWidget(isDetail: false),
        ),
      );
      expect(find.byType(ListView), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithTheme(
          const MSXNewsPointSkeletonWidget(isDetail: true),
        ),
      );
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });
}
