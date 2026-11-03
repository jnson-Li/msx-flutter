import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_hot_rank_scroll.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('松手后的惯性滚动允许外层回到合法位置', () {
    final gate = MSXQuotaHotRankRefreshGate()..preferListRefresh = true;
    final physics = MSXQuotaHotRankScrollPhysics(gate: gate)
        .applyTo(const ClampingScrollPhysics());
    final metrics = FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: 480,
      pixels: 320,
      viewportDimension: 700,
      axisDirection: AxisDirection.down,
      devicePixelRatio: 1,
    );

    expect(
      msxQuotaHotRankBlocksOuterPull(
        preferListRefresh: true,
        userDragging: true,
      ),
      isTrue,
    );
    expect(
      msxQuotaHotRankBlocksOuterPull(
        preferListRefresh: true,
        userDragging: false,
      ),
      isFalse,
    );
    expect(physics.applyBoundaryConditions(metrics, 200), 0);

    gate.preferListRefresh = false;
    expect(physics.applyBoundaryConditions(metrics, 200), 0);
  });

  test('手指按在列表上，即使列表偏离顶部几像素，下拉仍让给刷新', () {
    final gate = MSXQuotaHotRankRefreshGate()..pointerInBody = true;
    gate.onScrollStart(
      FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 900,
        pixels: 8,
        viewportDimension: 700,
        axisDirection: AxisDirection.down,
        devicePixelRatio: 1,
      ),
    );
    expect(gate.preferListRefresh, isTrue);

    // 手指没按在列表上（如总览、吸顶 Tab、表头）时不让给刷新。
    gate.pointerInBody = false;
    gate.onScrollStart(
      FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 900,
        pixels: 0,
        viewportDimension: 700,
        axisDirection: AxisDirection.down,
        devicePixelRatio: 1,
      ),
    );
    expect(gate.preferListRefresh, isFalse);
  });

  testWidgets('吸顶前在列表区域下拉，外层总览正常展开而不触发刷新', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    final refreshController = RefreshController();
    var refreshed = false;
    addTearDown(() {
      tester.view.reset();
      refreshController.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MSXQuotaHotRankScroll(
            headerSliverBuilder: (context, innerBoxIsScrolled) => const [
              SliverToBoxAdapter(
                child: SizedBox(
                  key: Key('overview'),
                  height: 420,
                  child: Text('总览'),
                ),
              ),
            ],
            body: SmartRefresher(
              controller: refreshController,
              enablePullDown: true,
              onRefresh: () async => refreshed = true,
              child: ListView.builder(
                itemExtent: 60,
                itemCount: 30,
                itemBuilder: (context, index) => Text('row-$index'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // 总览只收起一部分，尚未吸顶。
    await tester.drag(find.text('row-0'), const Offset(0, -320));
    await tester.pump();
    expect(tester.getTopLeft(find.byKey(const Key('overview'))).dy, -300);

    await tester.drag(find.text('row-0'), const Offset(0, 200));
    await tester.pump(const Duration(milliseconds: 50));

    expect(tester.getTopLeft(find.byKey(const Key('overview'))).dy, -120);
    expect(refreshed, isFalse);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('总览收起后，列表顶部下拉出现刷新圈', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    final refreshController = RefreshController();
    final refreshHold = Completer<void>();
    var refreshed = false;
    addTearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      tester.view.reset();
      if (!refreshHold.isCompleted) {
        refreshHold.complete();
      }
      refreshController.dispose();
    });

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXQuotaHotRankScroll(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return const [
                  SliverToBoxAdapter(
                    child: SizedBox(
                      key: Key('overview'),
                      height: 420,
                      child: Text('总览'),
                    ),
                  ),
                ];
              },
              body: SmartRefresher(
                controller: refreshController,
                enablePullDown: true,
                onRefresh: () async {
                  refreshed = true;
                  await refreshHold.future;
                },
                child: ListView.builder(
                  itemExtent: 60,
                  itemCount: 30,
                  itemBuilder: (context, index) => Text('row-$index'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.drag(find.text('row-0'), const Offset(0, -440));
      await tester.pump();
      // 总览完全收起（吸顶）后，下拉才交给列表刷新。
      expect(find.byKey(const Key('overview')), findsNothing);
      expect(tester.getTopLeft(find.text('row-0')).dy, 0);

      await tester.drag(find.text('row-0'), const Offset(0, 280));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // 总览仍保持收起，没有被下拉拉回来。
      expect(find.byKey(const Key('overview')), findsNothing);
      expect(refreshController.headerStatus, RefreshStatus.refreshing);
      expect(refreshed, isTrue);
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 400));
      expect(
        errors.any(
          (details) => details
              .exceptionAsString()
              .contains('extended_nested_scroll_view'),
        ),
        isFalse,
      );

      refreshHold.complete();
      refreshController.refreshCompleted();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
    } finally {
      FlutterError.onError = previousOnError;
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('二级 Tab 吸顶固定，列表下拉刷新，吸顶行上下拖动仍滚动外层', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final refreshController = RefreshController();
    addTearDown(refreshController.dispose);
    var refreshCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MSXQuotaHotRankScroll(
            pinnedHeaderHeight: 40,
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              const SliverToBoxAdapter(
                child: SizedBox(
                  key: Key('overview'),
                  height: 420,
                  child: Text('总览'),
                ),
              ),
              const SliverPersistentHeader(
                pinned: true,
                delegate: MSXQuotaPinnedHeaderDelegate(
                  height: 40,
                  color: Colors.black,
                  child: SizedBox(
                    key: Key('pinned'),
                    height: 40,
                    width: double.infinity,
                    child: ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ],
            body: SmartRefresher(
              controller: refreshController,
              onRefresh: () async {
                refreshCount++;
                refreshController.refreshCompleted();
              },
              child: ListView.builder(
                itemExtent: 60,
                itemCount: 30,
                itemBuilder: (context, index) => Text('row-$index'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // 总览滚出后，二级 Tab 固定在顶部。
    await tester.drag(find.text('row-0'), const Offset(0, -440));
    await tester.pump();
    expect(find.byKey(const Key('overview')), findsNothing);
    expect(tester.getTopLeft(find.byKey(const Key('pinned'))).dy, 0);

    // 列表区域下拉：只刷新，总览不回来，吸顶行不动。
    await tester.drag(find.text('row-0'), const Offset(0, 280));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(refreshCount, 1);
    expect(find.byKey(const Key('overview')), findsNothing);
    expect(tester.getTopLeft(find.byKey(const Key('pinned'))).dy, 0);
    await tester.pumpAndSettle();

    // 吸顶行不属于列表，下拉时外层正常滚回去显示上面的总览。
    await tester.drag(find.byKey(const Key('pinned')), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('overview')), findsOneWidget);
    expect(refreshCount, 1);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('列表条数很少、本身滚不动时，吸顶后在列表区域下拉仍触发刷新', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final refreshController = RefreshController();
    addTearDown(refreshController.dispose);
    var refreshCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MSXQuotaHotRankScroll(
            pinnedHeaderHeight: 40,
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              const SliverToBoxAdapter(
                child: SizedBox(
                  key: Key('overview'),
                  height: 420,
                  child: Text('总览'),
                ),
              ),
              const SliverPersistentHeader(
                pinned: true,
                delegate: MSXQuotaPinnedHeaderDelegate(
                  height: 40,
                  color: Colors.black,
                  child: SizedBox(height: 40, width: double.infinity),
                ),
              ),
            ],
            body: SmartRefresher(
              controller: refreshController,
              onRefresh: () async {
                refreshCount++;
                refreshController.refreshCompleted();
              },
              child: ListView.builder(
                itemExtent: 60,
                itemCount: 5,
                itemBuilder: (context, index) => Text('row-$index'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // 总览收起、吸顶后，只有 5 行，列表本身不可滚动。
    await tester.drag(find.text('row-0'), const Offset(0, -440));
    await tester.pump();
    expect(find.byKey(const Key('overview')), findsNothing);

    await tester.drag(find.text('row-0'), const Offset(0, 280));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(refreshCount, 1);
    expect(find.byKey(const Key('overview')), findsNothing);
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('吸顶后在列表上方的表头区域（body 内、列表外）下拉，外层正常滚回总览', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final refreshController = RefreshController();
    addTearDown(refreshController.dispose);
    var refreshCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MSXQuotaHotRankScroll(
            pinnedHeaderHeight: 40,
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              const SliverToBoxAdapter(
                child: SizedBox(
                  key: Key('overview'),
                  height: 420,
                  child: Text('总览'),
                ),
              ),
              const SliverPersistentHeader(
                pinned: true,
                delegate: MSXQuotaPinnedHeaderDelegate(
                  height: 40,
                  color: Colors.black,
                  child: SizedBox(height: 40, width: double.infinity),
                ),
              ),
            ],
            // body 里列表上方还有子板块胶囊、表头，它们不属于列表。
            body: Column(
              children: [
                const SizedBox(
                  key: Key('body-header'),
                  height: 60,
                  width: double.infinity,
                ),
                Expanded(
                  child: SmartRefresher(
                    controller: refreshController,
                    onRefresh: () async {
                      refreshCount++;
                      refreshController.refreshCompleted();
                    },
                    child: ListView.builder(
                      itemExtent: 60,
                      itemCount: 5,
                      itemBuilder: (context, index) => Text('row-$index'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.drag(find.text('row-0'), const Offset(0, -440));
    await tester.pump();
    expect(find.byKey(const Key('overview')), findsNothing);

    await tester.drag(
        find.byKey(const Key('body-header')), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('overview')), findsOneWidget);
    expect(refreshCount, 0);
  });

  testWidgets('吸顶后列表偏离顶部几像素时下拉，滚回顶部后越界部分触发刷新', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final refreshController = RefreshController();
    addTearDown(refreshController.dispose);
    var refreshCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MSXQuotaHotRankScroll(
            pinnedHeaderHeight: 40,
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              const SliverToBoxAdapter(
                child: SizedBox(
                  key: Key('overview'),
                  height: 420,
                  child: Text('总览'),
                ),
              ),
              const SliverPersistentHeader(
                pinned: true,
                delegate: MSXQuotaPinnedHeaderDelegate(
                  height: 40,
                  color: Colors.black,
                  child: SizedBox(height: 40, width: double.infinity),
                ),
              ),
            ],
            body: SmartRefresher(
              controller: refreshController,
              onRefresh: () async {
                refreshCount++;
                refreshController.refreshCompleted();
              },
              child: ListView.builder(
                itemExtent: 60,
                itemCount: 30,
                itemBuilder: (context, index) => Text('row-$index'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // 总览收起后，再把列表往上滚一小段（约 30 像素），列表不在顶部。
    await tester.drag(find.text('row-0'), const Offset(0, -440));
    await tester.pump();
    await tester.drag(find.text('row-0'), const Offset(0, -50));
    await tester.pump();

    await tester.drag(find.text('row-0'), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(refreshCount, 1);
    expect(find.byKey(const Key('overview')), findsNothing);
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });
}
