import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_futures_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_futures_list.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_spot_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 自选 RWA 下拉刷新：刷新头的结果只能取决于「本次下拉」自己的刷新结果。
///
/// 假控制器把每次 `refreshData()` 的结果交给测试，由测试决定各次刷新何时、
/// 以什么结果结束，以此复现两次刷新重叠的场景。

class _Spot extends MSXFavRwaSpotController {
  _Spot() {
    isWaiting = false;
    listData = [
      for (var i = 0; i < 3; i++)
        MSXSpotQuotaListModel()
          ..symbol = 'sym${i}_usdt'
          ..isOnLine = true,
    ];
  }

  /// 每次调用 refreshData 排一个，测试负责完成。
  final List<Completer<MSXRwaFuturesRefreshResult>> calls = [];

  // 不走真实 onInit：它会读取计价币配置并发起网络刷新。
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void startWsFollow() {}

  @override
  void stopWsFollow() {}

  @override
  Future<MSXRwaFuturesRefreshResult> refreshData() {
    final completer = Completer<MSXRwaFuturesRefreshResult>();
    calls.add(completer);
    return completer.future;
  }
}

class _Futures extends MSXFavRwaFuturesController {
  _Futures() {
    isWaiting = false;
    listData = [
      for (var i = 0; i < 3; i++)
        MSXFuturesQuotaListBean(
          symbol: 'sym${i}_usdt',
          deliveryDate: 0,
          labels: const [],
        ),
    ];
  }

  final List<Completer<MSXRwaFuturesRefreshResult>> calls = [];

  // 不走真实 onInit：它会读取计价币配置并发起网络刷新。
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void startWsFollow() {}

  @override
  void stopWsFollow() {}

  @override
  Future<MSXRwaFuturesRefreshResult> refreshData() {
    final completer = Completer<MSXRwaFuturesRefreshResult>();
    calls.add(completer);
    return completer.future;
  }
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
        home: Scaffold(body: SizedBox(height: 700, width: 390, child: child)),
      ),
    ),
  );
  await tester.pump();
}

/// 记录刷新头状态变化，用来断言这一轮下拉最终以什么状态结束。
class _HeaderRecorder {
  _HeaderRecorder(WidgetTester tester) {
    final controller =
        tester.widget<SmartRefresher>(find.byType(SmartRefresher)).controller;
    controller.headerMode?.addListener(() {
      statuses.add(controller.headerMode?.value);
    });
  }

  final List<RefreshStatus?> statuses = [];

  /// 本轮最终的结束状态；还没结束返回 null。
  RefreshStatus? get finished => statuses.cast<RefreshStatus?>().lastWhere(
        (s) => s == RefreshStatus.completed || s == RefreshStatus.failed,
        orElse: () => null,
      );
}

/// 下拉触发一次刷新，并等刷新头进入刷新中（此时 refreshData 已被调用）。
/// 松手后要等回弹动画走完才会进入 refreshing，所以按帧推进直到真正触发。
Future<void> _pull(WidgetTester tester, {required List calls}) async {
  await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
  for (var i = 0; i < 40 && calls.isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// 让刷新头的收尾动画走完。
Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUp(() async {
    Get.reset();
    Lokalise.initMock();
  });
  tearDown(Get.reset);

  group('RWA 现货自选下拉刷新', () {
    Future<_Spot> mount(WidgetTester tester) async {
      final controller = Get.put<MSXFavRwaSpotController>(_Spot()) as _Spot;
      await _pump(tester, const MSXFavRwaSpotList(index: 0));
      return controller;
    }

    testWidgets('刷新失败时刷新头显示失败', (tester) async {
      final controller = await mount(tester);
      final header = _HeaderRecorder(tester);

      await _pull(tester, calls: controller.calls);
      expect(controller.calls, hasLength(1));
      controller.calls[0].complete(MSXRwaFuturesRefreshResult.failure);
      await _settle(tester);

      expect(header.finished, RefreshStatus.failed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('刷新成功时刷新头显示成功', (tester) async {
      final controller = await mount(tester);
      final header = _HeaderRecorder(tester);

      await _pull(tester, calls: controller.calls);
      controller.calls[0].complete(MSXRwaFuturesRefreshResult.success);
      await _settle(tester);

      expect(header.finished, RefreshStatus.completed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('两次刷新重叠，更新的那次也失败：下拉的这次因被取代，不误报失败', (tester) async {
      final controller = await mount(tester);
      final header = _HeaderRecorder(tester);

      // 用户下拉发起第 1 次刷新，尚未返回。
      await _pull(tester, calls: controller.calls);
      expect(controller.calls, hasLength(1));

      // 期间收藏/登录事件又发起更新的第 2 次刷新（不经过下拉）。
      final newer = controller.refreshData();
      expect(controller.calls, hasLength(2));

      // 第 2 次先失败。旧实现读共享的 lastRefreshFailed，
      // 第 1 次随后返回时会看到「失败」，被误判成自己失败。
      controller.calls[1].complete(MSXRwaFuturesRefreshResult.failure);
      expect(await newer, MSXRwaFuturesRefreshResult.failure);

      // 第 1 次被第 2 次取代，自己的结果是 cancelled。
      controller.calls[0].complete(MSXRwaFuturesRefreshResult.cancelled);
      await _settle(tester);

      // 下拉这一轮必须结束（不能卡在刷新中），且不能显示失败。
      expect(header.finished, RefreshStatus.completed);
      expect(header.statuses, isNot(contains(RefreshStatus.failed)));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('两次刷新重叠，更新的那次成功：下拉的这次自己失败仍显示失败', (tester) async {
      final controller = await mount(tester);
      final header = _HeaderRecorder(tester);

      await _pull(tester, calls: controller.calls);
      final newer = controller.refreshData();

      // 更新的那次成功，旧实现会把它的成功标志当成下拉这次的结果，掩盖失败。
      controller.calls[1].complete(MSXRwaFuturesRefreshResult.success);
      await newer;

      // 下拉这次自己的结果是失败（例如它本身没被取代就失败了）。
      controller.calls[0].complete(MSXRwaFuturesRefreshResult.failure);
      await _settle(tester);

      expect(header.finished, RefreshStatus.failed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('RWA 合约自选下拉刷新', () {
    Future<_Futures> mount(WidgetTester tester) async {
      final controller =
          Get.put<MSXFavRwaFuturesController>(_Futures()) as _Futures;
      await _pump(tester, const MSXFavRwaFuturesList(index: 1));
      return controller;
    }

    testWidgets('刷新失败时刷新头显示失败', (tester) async {
      final controller = await mount(tester);
      final header = _HeaderRecorder(tester);

      await _pull(tester, calls: controller.calls);
      expect(controller.calls, hasLength(1));
      controller.calls[0].complete(MSXRwaFuturesRefreshResult.failure);
      await _settle(tester);

      expect(header.finished, RefreshStatus.failed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('刷新成功时刷新头显示成功', (tester) async {
      final controller = await mount(tester);
      final header = _HeaderRecorder(tester);

      await _pull(tester, calls: controller.calls);
      controller.calls[0].complete(MSXRwaFuturesRefreshResult.success);
      await _settle(tester);

      expect(header.finished, RefreshStatus.completed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('两次刷新重叠，更新的那次也失败：下拉的这次因被取代，不误报失败', (tester) async {
      final controller = await mount(tester);
      final header = _HeaderRecorder(tester);

      await _pull(tester, calls: controller.calls);
      expect(controller.calls, hasLength(1));

      final newer = controller.refreshData();
      expect(controller.calls, hasLength(2));

      controller.calls[1].complete(MSXRwaFuturesRefreshResult.failure);
      expect(await newer, MSXRwaFuturesRefreshResult.failure);

      controller.calls[0].complete(MSXRwaFuturesRefreshResult.cancelled);
      await _settle(tester);

      expect(header.finished, RefreshStatus.completed);
      expect(header.statuses, isNot(contains(RefreshStatus.failed)));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('两次刷新重叠，更新的那次成功：下拉的这次自己失败仍显示失败', (tester) async {
      final controller = await mount(tester);
      final header = _HeaderRecorder(tester);

      await _pull(tester, calls: controller.calls);
      final newer = controller.refreshData();

      controller.calls[1].complete(MSXRwaFuturesRefreshResult.success);
      await newer;

      controller.calls[0].complete(MSXRwaFuturesRefreshResult.failure);
      await _settle(tester);

      expect(header.finished, RefreshStatus.failed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
