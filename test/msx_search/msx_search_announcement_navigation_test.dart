import 'dart:ffi';

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_result_widgets.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_unified_search.dart';
import 'package:msx/msx_notifications/msx_notification_detail_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void main() {
  final articleRow = find.byType(MSXSearchArticleRow);
  setUpAll(() async {
    MMKVPluginPlatform.instance = _SearchHistoryStorage();
    await MSXMMKVUtil.initialize(rootDir: 'search-announcement-test');
  });

  setUp(() async => Lokalise.initMock());

  for (final useCategory in [false, true]) {
    testWidgets(useCategory ? '公告分类打开站内详情' : '全部公告预览打开站内详情并收起键盘',
        (tester) async {
      final repository = _DetailRepository();
      final router = await _openSearch(tester,
          metadata: {'uniqueId': 123, 'id': 'other-id'},
          repository: repository);
      if (useCategory) {
        final category = find.byKey(const ValueKey('search-result-tab-5'));
        await tester.ensureVisible(category);
        await tester.tap(category);
        await tester.pumpAndSettle();
      }
      await tester.tap(articleRow);
      await tester.pumpAndSettle();

      final page = tester.widget<MSXNotificationDetailPage>(
          find.byType(MSXNotificationDetailPage));
      expect(page.letterId, '123');
      expect(repository.requestedIds, ['123']);
      expect(find.text('公告完整正文', findRichText: true), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(articleRow, findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);
    });
  }

  testWidgets('兼容仅有字符串 id 的公告，不要求网页路径字段', (tester) async {
    final repository = _DetailRepository();
    await _openSearch(tester,
        metadata: {'id': 'letter-100'}, repository: repository);
    await tester.tap(articleRow);
    await tester.pumpAndSettle();
    expect(repository.requestedIds, ['letter-100']);
    expect(find.byType(MSXNotificationDetailPage), findsOneWidget);
  });

  for (final metadata in <Map<String, dynamic>>[
    {},
    {'uniqueId': '  '},
    {'uniqueId': <String>[]},
    {'uniqueId': 'bad\nidentifier'},
  ]) {
    testWidgets('无效公告标识留在搜索页：$metadata', (tester) async {
      final repository = _DetailRepository();
      await _openSearch(tester, metadata: metadata, repository: repository);
      await tester.tap(articleRow);
      await tester.pumpAndSettle();
      expect(articleRow, findsOneWidget);
      expect(find.byType(MSXNotificationDetailPage), findsNothing);
      expect(repository.requestedIds, isEmpty);
    });
  }
}

// 挂载真实搜索页及生命周期观察器，仅隔离搜索、详情请求和行情订阅。
Future<GoRouter> _openSearch(WidgetTester tester,
    {required Map<String, dynamic> metadata,
    required _DetailRepository repository}) async {
  final router = GoRouter(
    initialLocation: MSXWalletMainRouters.homeSearchPagePath,
    observers: [LifecycleObserver()],
    routes: [
      GoRoute(
        path: MSXWalletMainRouters.homeSearchPagePath,
        builder: (_, __) => _TestSearchPage(metadata, repository),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), '公告');
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
  return router;
}

class _TestSearchPage extends MSXSearchPage {
  const _TestSearchPage(this.metadata, this.repository);

  final Map<String, dynamic> metadata;
  final _DetailRepository repository;

  @override
  MSXSearchPageState createState() => _TestSearchPageState();
}

class _TestSearchPageState extends MSXSearchPageState {
  @override
  MSXNotificationsRepository createAnnouncementDetailRepository() =>
      (widget as _TestSearchPage).repository;

  @override
  MSXUnifiedSearchRepository createUnifiedSearchRepository() =>
      MSXUnifiedSearchRepository(
          get: ({required path, required queryParameters}) async {
        expect(path, '/ex/search/public/search');
        expect(queryParameters['keyword'], '公告');

        return {
          'notice': [
            {
              ...(widget as _TestSearchPage).metadata,
              'title': '公告标题',
              'publishTime': 1728800000000,
            }
          ],
        };
      });

  @override
  Future<List<MSXSearchItemUiData>> loadHotSearchItems() async => [];

  @override
  void loadOtherInitialData() {}

  @override
  void stopWsFollow() {}

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event != LifecycleEvent.visible) super.onLifecycleEvent(event);
  }
}

class _SearchHistoryStorage extends MMKVPluginPlatform {
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() => (_, __, ___, ____) => 1;
}

class _DetailRepository extends MSXNotificationsRepository {
  final requestedIds = <String>[];

  @override
  Future<MSXUserLetterModel?> getUserLetterDetail({required String id}) async {
    requestedIds.add(id);
    return MSXUserLetterModel(id: id, title: '公告详情', content: '公告完整正文');
  }
}
