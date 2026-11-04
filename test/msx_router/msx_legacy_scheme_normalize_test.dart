import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_routers_host.dart';

void main() {
  group('MSXRouteScheme.normalizeLegacyUri', () {
    test('旧版前缀替换为 msxpro://app.com，路径和参数保持不变', () {
      expect(
        MSXRouteScheme.normalizeLegacyUri(
            'jcappinternal://jcapp.com/finance/launchpool?index=2'),
        'msxpro://app.com/finance/launchpool?index=2',
      );
      expect(MSXRouteScheme.normalizeLegacyUri('jcappinternal://jcapp.com'),
          'msxpro://app.com');
      expect(MSXRouteScheme.normalizeLegacyUri('jcappinternal://jcapp.com?a=1'),
          'msxpro://app.com?a=1');
      expect(MSXRouteScheme.normalizeLegacyUri('jcappinternal://jcapp.com#top'),
          'msxpro://app.com#top');
    });

    test('新版链接、网页链接和 null 原样返回', () {
      expect(MSXRouteScheme.normalizeLegacyUri('msxpro://app.com/withdraw'),
          'msxpro://app.com/withdraw');
      expect(MSXRouteScheme.normalizeLegacyUri('https://www.msx.com/help'),
          'https://www.msx.com/help');
      expect(MSXRouteScheme.normalizeLegacyUri(null), isNull);
      expect(MSXRouteScheme.normalizeLegacyUri(''), '');
    });

    test('仅前缀相似但 host 不同的链接不转换', () {
      expect(
        MSXRouteScheme.normalizeLegacyUri('jcappinternal://jcapp.com.evil/x'),
        'jcappinternal://jcapp.com.evil/x',
      );
      expect(
        MSXRouteScheme.normalizeLegacyUri('jcappinternal://jcapp.community/x'),
        'jcappinternal://jcapp.community/x',
      );
    });

    test('只替换开头的前缀，参数中出现的旧前缀不受影响', () {
      expect(
        MSXRouteScheme.normalizeLegacyUri(
            'jcappinternal://jcapp.com/web?url=jcappinternal://jcapp.com/a'),
        'msxpro://app.com/web?url=jcappinternal://jcapp.com/a',
      );
      expect(
        MSXRouteScheme.normalizeLegacyUri(
            'https://x.com?u=jcappinternal://jcapp.com/a'),
        'https://x.com?u=jcappinternal://jcapp.com/a',
      );
    });
  });

  // 使用轻量 GoRouter 挂载 pushTo，验证旧版链接先转换再进入原有分发逻辑；不访问网络。
  testWidgets('pushTo 收到旧版链接时按新版链接分发到对应原生页面', (tester) async {
    late BuildContext homeContext;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) {
            homeContext = context;
            return const SizedBox();
          },
        ),
        GoRoute(
          path: MSXFinanceRouters.financeOverviewPageNew,
          builder: (_, __) => const Text('finance overview'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    pushTo(homeContext, uri: 'jcappinternal://jcapp.com/finance/overview');
    await tester.pumpAndSettle();

    expect(find.text('finance overview'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
