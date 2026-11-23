import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_futures_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_futures_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_spot_list.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

void main() {
  setUp(Get.reset);

  tearDown(Get.reset);

  testWidgets('美股总览正文只剩几像素时，现货自选表头不再底部溢出', (tester) async {
    Get.put<MSXFavRwaSpotController>(_QuietSpot());
    await _pumpShort(tester, const MSXFavRwaSpotList(index: 0));
    _expectNoOverflow(tester);
  });

  testWidgets('美股总览正文只剩几像素时，合约自选表头不再底部溢出', (tester) async {
    Get.put<MSXFavRwaFuturesController>(_QuietFutures());
    await _pumpShort(tester, const MSXFavRwaFuturesList(index: 1));
    _expectNoOverflow(tester);
  });

  testWidgets('现货和合约自选下拉刷新区从二级 Tab 行下方开始', (tester) async {
    Get.put<MSXFavRwaSpotController>(_QuietSpot());
    await _pumpTall(tester, const MSXFavRwaSpotList(index: 0));
    // 顶部 40 被二级 Tab（现货/合约）占用，刷新区不能再盖到这一行。
    expect(tester.getTopLeft(find.byType(SmartRefresher)).dy, 40);
    await tester.pumpWidget(const SizedBox.shrink());
    Get.reset();

    Get.put<MSXFavRwaFuturesController>(_QuietFutures());
    await _pumpTall(tester, const MSXFavRwaFuturesList(index: 1));
    expect(tester.getTopLeft(find.byType(SmartRefresher)).dy, 40);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

Future<void> _pumpTall(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        home: Scaffold(
          body: SizedBox(height: 600, width: 390, child: child),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// 不拉行情、不订 WebSocket，只让列表停在骨架，验证窄高度不会撑破表头。
class _QuietSpot extends MSXFavRwaSpotController {
  @override
  void startWsFollow() {}

  @override
  void stopWsFollow() {}

  @override
  Future<MSXRwaFuturesRefreshResult> refreshData() async =>
      MSXRwaFuturesRefreshResult.success;
}

class _QuietFutures extends MSXFavRwaFuturesController {
  @override
  void startWsFollow() {}

  @override
  void stopWsFollow() {}

  @override
  Future<MSXRwaFuturesRefreshResult> refreshData() async =>
      MSXRwaFuturesRefreshResult.success;
}

void _expectNoOverflow(WidgetTester tester) {
  Object? exception;
  while ((exception = tester.takeException()) != null) {
    expect('$exception', isNot(contains('overflowed')));
  }
}

Future<void> _pumpShort(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        home: Scaffold(
          body: SizedBox(height: 8, width: 390, child: child),
        ),
      ),
    ),
  );
  await tester.pump();
  expect(find.byType(CustomScrollView), findsOneWidget);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}
