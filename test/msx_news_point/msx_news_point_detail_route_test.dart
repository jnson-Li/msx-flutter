import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_uri_routers.dart';

void main() {
  group('MSXNewsPointRouters.parseDetailId', () {
    test('accepts positive integer ids', () {
      expect(MSXNewsPointRouters.parseDetailId({'id': '23'}), 23);
      expect(MSXNewsPointRouters.parseDetailId({'id': ' 7 '}), 7);
    });

    test('rejects missing, non-numeric and non-positive ids', () {
      expect(MSXNewsPointRouters.parseDetailId(null), isNull);
      expect(MSXNewsPointRouters.parseDetailId({}), isNull);
      expect(MSXNewsPointRouters.parseDetailId({'id': 'abc'}), isNull);
      expect(MSXNewsPointRouters.parseDetailId({'id': '0'}), isNull);
      expect(MSXNewsPointRouters.parseDetailId({'id': '-3'}), isNull);
    });
  });

  group('MSXNewsPointRouters.convertLegacyDetailLink', () {
    const expected = 'msxpro://app.com/news_point/detail?id=23';

    test('converts web detail paths and app links to detail app uri', () {
      for (final link in [
        '/news-details/23',
        ' /news-details/23?from=banner ',
        'msxpro://app.com/news-details/23',
        'jcappinternal://jcapp.com/news-details/23',
      ]) {
        expect(
          MSXNewsPointRouters.convertLegacyDetailLink(link),
          expected,
          reason: link,
        );
      }
    });

    test('ignores other domains, other paths and invalid ids', () {
      for (final link in [
        null,
        '',
        'https://evil.com/news-details/23',
        '//evil.com/news-details/23',
        'msxpro://evil.com/news-details/23',
        '/news_point/detail?id=23',
        '/about-us',
        '/news-details/abc',
        '/news-details/0',
      ]) {
        expect(
          MSXNewsPointRouters.convertLegacyDetailLink(link),
          isNull,
          reason: '$link',
        );
      }
    });
  });

  group('MSXNewsPointRouters.newsPointAppUri', () {
    test('generates valid base uri without class key', () {
      expect(
        MSXNewsPointRouters.newsPointAppUri(),
        'msxpro://app.com/news_point',
      );
    });

    test('generates uri with encoded class_key when provided', () {
      expect(
        MSXNewsPointRouters.newsPointAppUri(classKey: 'market_flash'),
        'msxpro://app.com/news_point?class_key=market_flash',
      );
      expect(
        MSXNewsPointRouters.newsPointAppUri(classKey: '  hot us  '),
        'msxpro://app.com/news_point?class_key=hot+us',
      );
    });
  });

  group('News point home registered in app uri router', () {
    /// 最小路由宿主：按钮执行传入的跳转逻辑，首页路由记录收到的 class_key
    Future<String? Function()> pumpHomeHost(
      WidgetTester tester,
      void Function(BuildContext context) onTap,
    ) async {
      String? capturedClassKey;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => onTap(context),
                  child: const Text('tap'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: MSXNewsPointRouters.newsPointPath,
            builder: (context, state) {
              capturedClassKey = state.queryParams['class_key'] ?? '';
              return const Scaffold(body: Text('news-point-home'));
            },
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      return () => capturedClassKey;
    }

    testWidgets('msxpro news_point link opens native home page with class_key',
        (tester) async {
      final readKey = await pumpHomeHost(
        tester,
        (context) => MSXNativeRouteHandler.handleNativeUri(
          context,
          'msxpro://app.com/news_point?class_key=market_flash',
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(find.text('news-point-home'), findsOneWidget);
      expect(readKey(), 'market_flash');
    });

    testWidgets('uri router parse opens news_point home without query',
        (tester) async {
      final readKey = await pumpHomeHost(
        tester,
        (context) => MSXUriRouter().parse(
          context,
          MSXNewsPointRouters.newsPointPath,
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(find.text('news-point-home'), findsOneWidget);
      expect(readKey(), '');
    });

    testWidgets('uri router parse supports /news-point alias with query',
        (tester) async {
      final readKey = await pumpHomeHost(
        tester,
        (context) => MSXUriRouter().parse(
          context,
          '/news-point',
          queries: {'class_key': 'macro'},
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(find.text('news-point-home'), findsOneWidget);
      expect(readKey(), 'macro');
    });
  });

  group('News point detail registered in app uri router', () {
    /// 最小路由宿主：按钮执行传入的跳转逻辑，详情路由记录收到的文章 ID
    Future<int? Function()> pumpHost(
      WidgetTester tester,
      void Function(BuildContext context) onTap,
    ) async {
      int? capturedId;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => onTap(context),
                  child: const Text('tap'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: MSXNewsPointRouters.newsPointDetailPath,
            builder: (context, state) {
              capturedId = int.tryParse(state.queryParams['id'] ?? '');
              return const Scaffold(body: Text('article-detail'));
            },
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      return () => capturedId;
    }

    testWidgets('msxpro detail link opens native detail page', (tester) async {
      // 走推送/App 内链共用的原生路由处理器，覆盖 MSXRouteMapping 未命中后降级到 MSXUriRouter
      final readId = await pumpHost(
        tester,
        (context) => MSXNativeRouteHandler.handleNativeUri(
          context,
          'msxpro://app.com/news_point/detail?id=23',
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(find.text('article-detail'), findsOneWidget);
      expect(readId(), 23);
    });

    testWidgets('uri router parse opens detail with query id', (tester) async {
      final readId = await pumpHost(
        tester,
        (context) => MSXUriRouter().parse(
          context,
          MSXNewsPointRouters.newsPointDetailPath,
          queries: {'id': '45'},
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(readId(), 45);
    });

    testWidgets('invalid id does not open an empty detail page',
        (tester) async {
      final readId = await pumpHost(
        tester,
        (context) => MSXUriRouter().parse(
          context,
          MSXNewsPointRouters.newsPointDetailPath,
          queries: {'id': 'abc'},
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(find.text('article-detail'), findsNothing);
      expect(readId(), isNull);
    });
  });
}
