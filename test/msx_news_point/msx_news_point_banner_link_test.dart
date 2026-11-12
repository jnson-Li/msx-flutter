import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_link_handler.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';

void main() {
  group('MSXNewsPoint banner link dispatch', () {
    /// 构建最小路由器：首页按钮触发 Banner 跳转，详情路由记录收到的文章 ID
    Future<int? Function()> pumpBannerHost(
      WidgetTester tester,
      String? link,
    ) async {
      int? capturedArticleId;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => msxNewsPointHandleBannerTap(context, link),
                  child: const Text('tap'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: MSXNewsPointRouters.newsPointDetailPath,
            builder: (context, state) {
              capturedArticleId = int.tryParse(state.queryParams['id'] ?? '');
              return const Scaffold(body: Text('article-detail'));
            },
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      return () => capturedArticleId;
    }

    testWidgets(
        'web-style article link is converted to app uri and opened via app router',
        (tester) async {
      // 转换后的内链交给真实的原生路由处理器，验证 Banner → 内链 → MSXUriRouter → 详情页整条链路
      final dispatched = <String>[];
      final originalDispatcher = msxNewsPointAppRouteDispatcher;
      msxNewsPointAppRouteDispatcher = (context, uri) {
        dispatched.add(uri);
        MSXNativeRouteHandler.handleNativeUri(context, uri);
      };
      addTearDown(() => msxNewsPointAppRouteDispatcher = originalDispatcher);

      final readId = await pumpBannerHost(tester, '/news-details/23?from=x');

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(dispatched, ['msxpro://app.com/news_point/detail?id=23']);
      expect(find.text('article-detail'), findsOneWidget);
      expect(readId(), 23);
    });

    testWidgets('empty link does not navigate', (tester) async {
      final readId = await pumpBannerHost(tester, null);

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(find.text('article-detail'), findsNothing);
      expect(readId(), isNull);
    });

    testWidgets('unknown relative path does not open a broken web page',
        (tester) async {
      final readId = await pumpBannerHost(tester, '/about-us');

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      // 未识别的相对路径保持原有兜底行为，不会误进文章详情页
      expect(find.text('article-detail'), findsNothing);
      expect(readId(), isNull);
    });

    testWidgets('blocked external token link is consumed without navigation',
        (tester) async {
      bool? handled;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    handled = await msxNewsPointHandleLinkTap(
                        context, 'https://evil.com/?t=__token__', 'title');
                  },
                  child: const Text('tap'),
                ),
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      // 返回 true 表示已处理：Banner 不再兜底 pushTo，富文本也不走默认打开
      expect(handled, isTrue);
      expect(find.text('tap'), findsOneWidget);
    });
  });

  group('MSXNewsPoint banner and rich text share link rules', () {
    late List<String> dispatched;
    late void Function(BuildContext, String) originalDispatcher;

    setUp(() {
      dispatched = [];
      originalDispatcher = msxNewsPointAppRouteDispatcher;
      msxNewsPointAppRouteDispatcher = (_, uri) => dispatched.add(uri);
    });

    tearDown(() => msxNewsPointAppRouteDispatcher = originalDispatcher);

    /// 最小宿主：按钮点击时执行传入的跳转逻辑
    Future<void> tapWith(
      WidgetTester tester,
      Future<void> Function(BuildContext context) onTap,
    ) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => onTap(context),
              child: const Text('tap'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();
    }

    testWidgets('app route link dispatches the same way from both entries',
        (tester) async {
      const link = 'msxpro://app.com/finance/overview';
      bool? handled;

      await tapWith(
          tester, (context) => msxNewsPointHandleBannerTap(context, link));
      await tapWith(tester, (context) async {
        handled = await msxNewsPointHandleLinkTap(context, link, 'title');
      });

      expect(dispatched, [link, link]);
      expect(handled, isTrue);
    });

    testWidgets('banner converts app-style web detail links before dispatch',
        (tester) async {
      await tapWith(
          tester,
          (context) => msxNewsPointHandleBannerTap(
              context, 'msxpro://app.com/news-details/23'));
      // 富文本不做转换，App 内链原样交给 App 路由
      await tapWith(tester, (context) async {
        await msxNewsPointHandleLinkTap(
            context, 'msxpro://app.com/news-details/23', 'title');
      });

      expect(dispatched, [
        'msxpro://app.com/news_point/detail?id=23',
        'msxpro://app.com/news-details/23',
      ]);
    });

    testWidgets('banner no longer falls back to app router for unknown schemes',
        (tester) async {
      await tapWith(
          tester,
          (context) =>
              msxNewsPointHandleBannerTap(context, 'javascript:alert(1)'));
      await tapWith(
          tester,
          (context) =>
              msxNewsPointHandleBannerTap(context, 'msxpro://evil.com/x'));

      expect(dispatched, isEmpty);
    });

    testWidgets('rich text consumes blocked and unknown links but not anchors',
        (tester) async {
      final results = <String, bool>{};
      await tapWith(tester, (context) async {
        for (final url in ['javascript:alert(1)', '/about-us', '#section']) {
          results[url] = await msxNewsPointHandleLinkTap(context, url, 'title');
        }
      });

      // 返回 true 表示不再交给富文本组件的系统打开兜底；锚点交给组件滚动定位
      expect(results, {
        'javascript:alert(1)': true,
        '/about-us': true,
        '#section': false,
      });
      expect(dispatched, isEmpty);
    });
  });

  group('MSXNewsPoint market links open K line with normalized symbol', () {
    /// 宿主：按钮触发链接跳转，K 线路由记录收到的 marketType 与 symbol
    Future<Map<String, String>? Function()> pumpKlineHost(
      WidgetTester tester,
      String url,
    ) async {
      Map<String, String>? captured;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => msxNewsPointHandleLinkTap(context, url, 't'),
                  child: const Text('tap'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: MSXRouterManifest.kLineMainPath,
            builder: (context, state) {
              captured = Map.of(state.queryParams);
              return const Scaffold(body: Text('kline'));
            },
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();
      return () => captured;
    }

    testWidgets('spot link symbol is lowercased with suffix replaced',
        (tester) async {
      final read = await pumpKlineHost(
          tester, 'https://msx.com/trade/rwa/spot/AAPL.M-USDT');
      expect(read()?['symbol'], 'aapl_usdt');
      expect(read()?['marketType'], MSXKlineMarketType.stock.value.toString());
    });

    testWidgets('contract link symbol is normalized the same way',
        (tester) async {
      final read = await pumpKlineHost(
          tester, 'https://msx.com/contract-trading/ETHUSDT');
      expect(read()?['symbol'], 'eth_usdt');
      expect(read()?['marketType'],
          MSXKlineMarketType.rwaFutures.value.toString());
    });
  });
}
