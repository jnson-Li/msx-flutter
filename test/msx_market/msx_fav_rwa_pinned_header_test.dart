import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_futures_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_futures_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_spot_list.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _Spot extends MSXFavRwaSpotController {
  _Spot() {
    isWaiting = false;
    listData = [
      for (var i = 0; i < 30; i++)
        MSXSpotQuotaListModel()
          ..symbol = 'sym${i}_usdt'
          ..isOnLine = true,
    ];
  }

  @override
  void startWsFollow() {}

  @override
  void stopWsFollow() {}

  @override
  Future<MSXRwaFuturesRefreshResult> refreshData() async =>
      MSXRwaFuturesRefreshResult.success;
}

class _Futures extends MSXFavRwaFuturesController {
  _Futures() {
    isWaiting = false;
    listData = [
      for (var i = 0; i < 30; i++)
        MSXFuturesQuotaListBean(
          symbol: 'sym${i}_usdt',
          deliveryDate: 0,
          labels: const [],
        ),
    ];
  }

  @override
  void startWsFollow() {}

  @override
  void stopWsFollow() {}

  @override
  Future<MSXRwaFuturesRefreshResult> refreshData() async =>
      MSXRwaFuturesRefreshResult.success;
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          Lt.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: Lt.supportedLocales,
        navigatorObservers: [defaultLifecycleObserver],
        home: Scaffold(
          body: SizedBox(height: 600, width: 390, child: child),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// 列表向上滚动后，排序表头仍固定在二级 Tab 行下方（y = 36），不随列表滚走。
Future<void> _expectHeaderPinned(WidgetTester tester) async {
  final headerTop = tester.getTopLeft(find.byType(MSXFavListHeader)).dy;
  expect(headerTop, 36);

  await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
  await tester.pump();

  expect(find.byType(MSXFavListHeader), findsOneWidget);
  expect(tester.getTopLeft(find.byType(MSXFavListHeader)).dy, headerTop);
}

void main() {
  setUp(() async {
    Get.reset();
    // 表头文案走本地化，使用离线 mock，不访问 Lokalise 服务。
    Lokalise.initMock();
  });
  tearDown(Get.reset);

  testWidgets('RWA 现货自选：列表滚动时排序表头固定显示', (tester) async {
    Get.put<MSXFavRwaSpotController>(_Spot());
    await _pump(tester, const MSXFavRwaSpotList(index: 0));
    await _expectHeaderPinned(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('RWA 合约自选：列表滚动时排序表头固定显示', (tester) async {
    Get.put<MSXFavRwaFuturesController>(_Futures());
    await _pump(tester, const MSXFavRwaFuturesList(index: 1));
    await _expectHeaderPinned(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
