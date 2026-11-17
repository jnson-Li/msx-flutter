import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  testWidgets('没有注入打开回调时，标题打开应用内名人持仓页', (tester) async {
    final previousKey = Global.navigatorKey;
    final previousInfo = MSXAppInfoManager().appInfo;
    Global.navigatorKey = GlobalKey<NavigatorState>();
    MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
    addTearDown(() {
      Global.navigatorKey = previousKey;
      MSXAppInfoManager().appInfo = previousInfo;
    });
    MSXInitRequest? request;
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
            body: MSXQuotaOverviewSections(
              celebritySource: _QuietCelebrity(),
              indexSource: _QuietIndex(),
              macroSource: _EmptyMacro(),
            ),
          ),
        ),
        GoRoute(
          path: MSXRouterManifest.webViewPage,
          builder: (_, state) {
            request = state.extra as MSXInitRequest;
            return const Scaffold(body: Text('web'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('名人持仓'));
    await tester.pump();
    await tester.pump();

    expect(router.location, MSXRouterManifest.webViewPage);
    expect(request?.url, endsWith('/zh-CN/market/chance-list?hidNav=true'));
    expect(request?.injectPlatformCredential, isTrue);
  });
}

class _QuietCelebrity implements MSXQuotaCelebritySource {
  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    return const [
      MSXQuotaCelebrity(id: 3, avatar: '', name: 'Ada', rate250d: null),
    ];
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _QuietIndex implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    return MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': const <Map<String, dynamic>>[],
    });
  }
}

class _EmptyMacro implements MSXQuotaMacroSource {
  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse(const {});
  }
}
