import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_list_footer.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'msx_corporate_action_fake_repository.dart';

MSXCorporateActionItem _item(String id) => MSXCorporateActionItem(
      id: id,
      companyName: '苹果',
      symbol: 'AAPL',
      type: MSXCorporateActionType.split,
      status: MSXCorporateActionStatus.executing,
      ratio: '1:4',
    );

/// 全局刷新配置里「正在加载更多的数据...」「没有更多」之类的旧文案：
/// 公司行动列表的底部不能再出现它们。
const _footerTexts = ['正在加载更多的数据...', '没有更多', '没有更多数据', '加载失败'];

/// 第 2 页挂起到 [gate] 完成后才返回，用来停在「正在加载下一页」的状态。
class _PagedRepository extends MSXCorporateActionFakeRepository {
  _PagedRepository({required this.pages2, this.gate, this.failPage2 = false});

  final int pages2;
  final Completer<void>? gate;
  final bool failPage2;

  @override
  Future<MSXCorporateActionPageResult?> getRecords({
    required MSXCorporateActionTab tab,
    String type = 'ALL',
    String? symbol,
    String? startDate,
    String? endDate,
    int page = 1,
    int size = 20,
  }) async {
    calls.add(MSXCorporateActionFakeCall(
      tab: tab,
      type: type,
      startDate: startDate,
      endDate: endDate,
      page: page,
      size: size,
    ));
    if (page == 2) {
      if (gate != null) await gate!.future;
      if (failPage2) throw StateError('模拟翻页失败');
    }
    // 第 1 页 20 条，第 2 页 pages2 条；total 据此计算
    final count = page == 1 ? 20 : pages2;
    return MSXCorporateActionPageResult(
      items: [for (var i = 0; i < count; i++) _item('p$page-$i')],
      total: 20 + pages2,
      page: page,
      size: 20,
    );
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    isolateCompanyLogoDirectory(addTearDown);
  });

  Future<void> mount(
    WidgetTester tester,
    MSXCorporateActionFakeRepository repository,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: RefreshConfiguration(
        // 与全局配置一致：失败后仍可再次上拉重试
        enableLoadingWhenFailed: true,
        hideFooterWhenNotFull: false,
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXCorporateActionPage(repository: repository),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  /// 上拉到底，触发翻页
  Future<void> dragToBottom(WidgetTester tester) async {
    final list = find.byKey(const ValueKey('corporate_action_ongoing_list'));
    await tester.fling(list, const Offset(0, -3000), 3000);
    await tester.pump();
  }

  /// 推进固定时长：让翻页请求、回弹和底部状态变化都走完，
  /// 不用 pumpAndSettle，因为过度滚动回弹期间会持续有动画帧。
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  void expectNoFooterText(WidgetTester tester) {
    for (final text in _footerTexts) {
      expect(find.text(text), findsNothing, reason: text);
    }
    expect(find.textContaining('正在加载'), findsNothing);
    expect(find.textContaining('没有更多'), findsNothing);
  }

  group('底部加载组件', () {
    /// 取出 CustomFooter 的 builder，按各个状态直接渲染它的内容
    Widget contentOf(LoadStatus status) {
      final footer = const MSXCorporateActionListFooter().build(_FakeContext())
          as CustomFooter;
      return Builder(builder: (context) => footer.builder(context, status));
    }

    Future<void> mountContent(WidgetTester tester, LoadStatus status) async {
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: KeyedSubtree(
              key: const ValueKey('probe'),
              child: contentOf(status),
            ),
          ),
        ),
      ));
      await tester.pump();
    }

    testWidgets('加载中：显示 28 的 Logo loading，没有任何文字', (tester) async {
      await mountContent(tester, LoadStatus.loading);
      expect(
          find.byKey(MSXCorporateActionListFooter.loadingKey), findsOneWidget);
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(tester.getSize(find.byType(MSXLogoLoadingIndicator)).height, 28);
      expect(find.byType(Text), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    for (final status in [
      LoadStatus.idle,
      LoadStatus.canLoading,
      LoadStatus.noMore,
      LoadStatus.failed,
    ]) {
      testWidgets('${status.name}：不显示 loading，也没有任何文字', (tester) async {
        await mountContent(tester, status);
        expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
        expect(find.byType(Text), findsNothing);
        // 内容本身不占高度，不会在列表底部留下空白：
        // 放进一个没有高度约束的容器里量，内容撑出的高度必须是 0
        expect(tester.getSize(find.byKey(const ValueKey('probe'))).height, 0);
      });
    }

    test('只在加载中占高度，其余状态不留空白', () {
      final footer = const MSXCorporateActionListFooter().build(_FakeContext())
          as CustomFooter;
      expect(footer.loadStyle, LoadStyle.ShowWhenLoading);
      expect(footer.height, MSXCorporateActionListFooter.height);
    });
  });

  group('公司行动列表上拉加载', () {
    testWidgets('加载下一页时只显示 Logo loading，没有文案', (tester) async {
      final gate = Completer<void>();
      final repo = _PagedRepository(pages2: 5, gate: gate);
      await mount(tester, repo);
      expect(find.byType(MSXCorporateActionItemCard), findsWidgets);

      await dragToBottom(tester);
      await tester.pump(const Duration(milliseconds: 300));

      expect(repo.calls.last.page, 2);
      expect(
          find.byKey(MSXCorporateActionListFooter.loadingKey), findsOneWidget);
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expectNoFooterText(tester);

      gate.complete();
      await settle(tester);
    });

    testWidgets('加载完成后 loading 消失，新数据追加，底部没有任何提示', (tester) async {
      final gate = Completer<void>();
      final repo = _PagedRepository(pages2: 5, gate: gate);
      await mount(tester, repo);
      await dragToBottom(tester);
      await tester.pump(const Duration(milliseconds: 300));

      gate.complete();
      await settle(tester);

      expect(find.byKey(MSXCorporateActionListFooter.loadingKey), findsNothing);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expectNoFooterText(tester);
    });

    testWidgets('没有下一页时不显示「没有更多」，也不再请求', (tester) async {
      // 总共只有第 1 页的 20 条：第 1 页就是最后一页
      final repo = MSXCorporateActionFakeRepository(
        pages: {
          MSXCorporateActionTab.ongoing: [
            [for (var i = 0; i < 20; i++) _item('only-$i')],
          ],
        },
        total: 20,
      );
      await mount(tester, repo);
      await dragToBottom(tester);
      await settle(tester);

      expect(repo.calls.where((c) => c.page > 1), isEmpty);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expectNoFooterText(tester);
    });

    testWidgets('翻到最后一页后继续上拉：不显示「没有更多」，不再发请求', (tester) async {
      final repo = _PagedRepository(pages2: 5);
      await mount(tester, repo);
      await dragToBottom(tester);
      await settle(tester);
      expect(repo.calls.where((c) => c.page == 2), hasLength(1));

      final before = repo.calls.length;
      await dragToBottom(tester);
      await settle(tester);
      expect(repo.calls.length, before);
      expectNoFooterText(tester);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    });

    /// 逐帧检查：用户看到的是「闪一下」，只看最终状态会漏掉中间帧。
    ///
    /// 手势过程中也要检查：loading 可能在手指还按着、过度滚动拉出底部时就出现，
    /// 如果等整个手势结束才开始检查，这些帧就看不到了。所以手势本身由 [gesture]
    /// 分步驱动，每推进一步就检查一次底部有没有 loading。
    Future<void> expectNeverLoadingDuringGesture(
      WidgetTester tester,
      Finder target, {
      required Offset totalDelta,
      int steps = 12,
    }) async {
      var sawLoading = false;
      void check() {
        if (find.byType(MSXLogoLoadingIndicator).evaluate().isNotEmpty) {
          sawLoading = true;
        }
      }

      final gesture = await tester.startGesture(tester.getCenter(target));
      // 手指按住并逐步上划：每一步都推进一帧并检查
      for (var i = 0; i < steps; i++) {
        await gesture.moveBy(totalDelta / steps.toDouble());
        await tester.pump(const Duration(milliseconds: 16));
        check();
      }
      // 手指还按着时再停留几帧（过度滚动拉出底部的阶段）
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        check();
      }
      await gesture.up();
      // 释放之后继续逐帧推进，覆盖回弹和可能被触发的加载
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        check();
      }
      expect(sawLoading, isFalse, reason: '底部出现过 loading');
    }

    /// 兼容原先「先执行动作、再逐帧检查」的写法，用于动作本身是单次 fling 的场景。
    Future<void> expectNeverLoadingWhile(
      WidgetTester tester,
      Future<void> Function() action,
    ) async {
      var sawLoading = false;
      void check() {
        if (find.byType(MSXLogoLoadingIndicator).evaluate().isNotEmpty) {
          sawLoading = true;
        }
      }

      await action();
      check();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        check();
      }
      expect(sawLoading, isFalse, reason: '底部出现过 loading');
    }

    testWidgets('只有一条记录、没有下一页：反复上划，底部任何一帧都不出现 loading', (tester) async {
      final repo = MSXCorporateActionFakeRepository(
        pages: {
          MSXCorporateActionTab.ongoing: [
            [_item('only')],
          ],
        },
        total: 1,
      );
      await mount(tester, repo);
      final list = find.byKey(const ValueKey('corporate_action_ongoing_list'));

      for (var i = 0; i < 3; i++) {
        await expectNeverLoadingDuringGesture(
          tester,
          list,
          totalDelta: const Offset(0, -400),
        );
      }
      // 上划不会触发翻页请求
      expect(repo.calls.where((c) => c.page > 1), isEmpty);
      expectNoFooterText(tester);
    });

    testWidgets('一整页数据但没有下一页：上划到底，底部任何一帧都不出现 loading', (tester) async {
      final repo = MSXCorporateActionFakeRepository(
        pages: {
          MSXCorporateActionTab.ongoing: [
            [for (var i = 0; i < 20; i++) _item('full-$i')],
          ],
        },
        total: 20,
      );
      await mount(tester, repo);
      final list = find.byKey(const ValueKey('corporate_action_ongoing_list'));
      await expectNeverLoadingDuringGesture(
        tester,
        list,
        totalDelta: const Offset(0, -3000),
        steps: 20,
      );
      expect(repo.calls.where((c) => c.page > 1), isEmpty);
    });

    testWidgets('有下一页时没有滑到底部：不出现 loading，也不请求', (tester) async {
      final repo = _PagedRepository(pages2: 5, gate: Completer<void>());
      await mount(tester, repo);
      final list = find.byKey(const ValueKey('corporate_action_ongoing_list'));

      // 只往上推一小段，距离底部还很远
      await expectNeverLoadingWhile(tester, () async {
        await tester.drag(list, const Offset(0, -60));
        await tester.pump();
      });
      expect(repo.calls.where((c) => c.page == 2), isEmpty);
    });

    testWidgets('翻到最后一页后：上拉控件被停用，继续上划不出现 loading', (tester) async {
      final repo = _PagedRepository(pages2: 5);
      await mount(tester, repo);
      await dragToBottom(tester);
      await settle(tester);
      expect(repo.calls.where((c) => c.page == 2), hasLength(1));

      // 最后一页之后 hasMore 为 false，上拉加载已关闭
      final refresher =
          tester.widget<SmartRefresher>(find.byType(SmartRefresher));
      expect(refresher.enablePullUp, isFalse);
      await expectNeverLoadingWhile(tester, () async {
        await dragToBottom(tester);
      });
    });

    testWidgets('有下一页时启用上拉加载', (tester) async {
      final repo = _PagedRepository(pages2: 5, gate: Completer<void>());
      await mount(tester, repo);
      expect(
          tester
              .widget<SmartRefresher>(find.byType(SmartRefresher))
              .enablePullUp,
          isTrue);
    });

    testWidgets('没有下一页时关闭上拉加载', (tester) async {
      final repo = MSXCorporateActionFakeRepository(
        pages: {
          MSXCorporateActionTab.ongoing: [
            [_item('only')],
          ],
        },
        total: 1,
      );
      await mount(tester, repo);
      expect(
          tester
              .widget<SmartRefresher>(find.byType(SmartRefresher))
              .enablePullUp,
          isFalse);
    });

    testWidgets('翻页失败：不显示失败文案，保留已加载内容', (tester) async {
      final repo = _PagedRepository(pages2: 5, failPage2: true);
      await mount(tester, repo);
      final countBefore =
          tester.widgetList(find.byType(MSXCorporateActionItemCard)).length;

      await dragToBottom(tester);
      await settle(tester);

      expectNoFooterText(tester);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expect(tester.widgetList(find.byType(MSXCorporateActionItemCard)).length,
          greaterThanOrEqualTo(countBefore - 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('数据量大时多次上拉：每次只显示 Logo loading，没有文案', (tester) async {
      final repo = _ManyPagesRepository();
      await mount(tester, repo);
      for (var i = 0; i < 3; i++) {
        await dragToBottom(tester);
        await tester.pump(const Duration(milliseconds: 100));
        expectNoFooterText(tester);
        await settle(tester);
        expectNoFooterText(tester);
      }
      expect(repo.calls.map((c) => c.page).toSet().length, greaterThan(1));
    });
  });
}

/// 每页 20 条、共 5 页的仓库，用来验证大数据量下连续翻页。
class _ManyPagesRepository extends MSXCorporateActionFakeRepository {
  @override
  Future<MSXCorporateActionPageResult?> getRecords({
    required MSXCorporateActionTab tab,
    String type = 'ALL',
    String? symbol,
    String? startDate,
    String? endDate,
    int page = 1,
    int size = 20,
  }) async {
    calls.add(MSXCorporateActionFakeCall(
      tab: tab,
      type: type,
      startDate: startDate,
      endDate: endDate,
      page: page,
      size: size,
    ));
    return MSXCorporateActionPageResult(
      items: [for (var i = 0; i < 20; i++) _item('m$page-$i')],
      total: 100,
      page: page,
      size: 20,
    );
  }
}

/// 只为取出 [MSXCorporateActionListFooter] 构造的 CustomFooter，不参与布局。
class _FakeContext extends BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
