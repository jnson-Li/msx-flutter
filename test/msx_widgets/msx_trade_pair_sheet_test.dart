import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_export.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_drawer_page.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_drawer_seach_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_drawer_page.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_trade_pair_sheet.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _OfflineSpotQuota extends MSXSpotQuotaPageController {
  _OfflineSpotQuota() : super(isPopup: true);

  @override
  Future<void> loadInitialData(BuildContext context) async {}

  @override
  void startWsFollow() {}

  @override
  void stopWsFollow() {}
}

class _OfflineFutureQuota extends MSXFutureQuotaPageController {
  _OfflineFutureQuota() : super(isPopup: true);

  @override
  Future<void> loadInitialData(BuildContext context) async {}

  @override
  void startWsFollow() {}

  @override
  void stopWsFollow() {}
}

class _OfflineSpotSearch extends MSXSpotDrawerSeachController {
  // Calling the real initializer would start network requests.
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _OfflineFutureSearch extends MSXFutureDrawerSearchController {
  _OfflineFutureSearch()
      : super(fromPageName: 'drawer', coinType: MSXKlineMarketType.uType);

  // Ignore the real initializer's network side effects for this layout test.
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  setUpAll(() async => Lokalise.initMock());

  testWidgets('币对弹窗铺满窗口，内容随安全区变化并返回选中值', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    const contentKey = ValueKey('pair-content');
    String? selected;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await showMSXTradePairSheet<String>(
                context: context,
                builder: (context) => SizedBox.expand(
                  key: contentKey,
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop('BTCUSDT'),
                      child: const Text('BTCUSDT'),
                    ),
                  ),
                ),
              );
            },
            child: const Text('Open pairs'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open pairs'));
    await tester.pumpAndSettle();

    void checkLayout(Size size, EdgeInsets padding) {
      final panel = tester.getRect(find.byType(BottomSheet));
      final header = tester.getRect(find.byType(MSXCommonDialogHeaderWidget));
      final content = tester.getRect(find.byKey(contentKey));
      expect(panel, Rect.fromLTRB(0, 100, size.width, size.height));
      expect(header.center.dx, panel.center.dx);
      expect(content.left, padding.left);
      expect(content.right, size.width - padding.right);
      expect(content.bottom, size.height - padding.bottom);
      expect(find.text('BTCUSDT').hitTestable(), findsOneWidget);
    }

    checkLayout(const Size(390, 844), EdgeInsets.zero);

    tester.view.physicalSize = const Size(466, 678);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    await tester.pumpAndSettle();
    checkLayout(
        const Size(466, 678), const EdgeInsets.only(right: 84, bottom: 34));

    tester.view.physicalSize = const Size(951, 669);
    tester.view.padding = const FakeViewPadding(left: 84, bottom: 21);
    await tester.pumpAndSettle();
    checkLayout(
        const Size(951, 669), const EdgeInsets.only(left: 84, bottom: 21));

    tester.view.physicalSize = const Size(520, 280);
    tester.view.padding = const FakeViewPadding();
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(BottomSheet)).top, 70);
    expect(find.text('BTCUSDT').hitTestable(), findsOneWidget);

    await tester.tap(find.text('BTCUSDT'));
    await tester.pumpAndSettle();
    expect(selected, 'BTCUSDT');
    expect(find.byType(BottomSheet), findsNothing);
  });

  for (final isFutures in [false, true]) {
    testWidgets('${isFutures ? '合约' : '现货'}币对抽屉使用同一遮罩且只显示一个拖拽柄',
        (tester) async {
      addTearDown(Get.reset);
      final visibility = VisibilityDetectorController.instance;
      final previousInterval = visibility.updateInterval;
      visibility.updateInterval = Duration.zero;
      addTearDown(() => visibility.updateInterval = previousInterval);
      if (isFutures) {
        Get.put<MSXFutureQuotaPageController>(_OfflineFutureQuota(),
            tag: 'drawer');
        Get.put<MSXFutureDrawerSearchController>(_OfflineFutureSearch(),
            tag: 'drawer');
      } else {
        Get.put<MSXSpotQuotaPageController>(_OfflineSpotQuota(), tag: 'drawer');
        Get.put<MSXSpotDrawerSeachController>(_OfflineSpotSearch(),
            tag: 'drawer');
      }
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(MaterialApp(
        navigatorKey: navigatorKey,
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                if (isFutures) {
                  MSXMarketFuture.openSpotDrawer(
                      context: context, useTradePairSheet: true);
                } else {
                  showMSXTradePairSheet<void>(
                    context: context,
                    builder: (_) => const MSXSpotDrawer(showHeader: false),
                  );
                }
              },
              child: const Text('Open pairs'),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open pairs'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final drawer = find.byType(isFutures ? MSXFutureDrawer : MSXSpotDrawer);
      final handle = find.byType(MSXCommonDialogHeaderWidget);
      expect(drawer, findsOneWidget);
      expect(handle, findsOneWidget);
      expect(find.descendant(of: drawer, matching: handle), findsNothing);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      final barrier = tester
          .widget<AnimatedModalBarrier>(find.byType(AnimatedModalBarrier));
      expect(barrier.color.value, Colors.black54);
      navigatorKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(drawer, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
