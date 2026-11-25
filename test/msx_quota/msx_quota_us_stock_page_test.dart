import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'support/msx_quota_earnings_test_support.dart';

/// 美股行情外壳：总览、财报日历、分红日历三个子页，顶部文字 Tab 与事件跳转。
/// 三个子页换成占位页，只验证外壳自己的行为，不访问网络。

void main() {
  setUpEarningsTests();

  /// 记录子页的创建和释放，验证页面常驻不被重复创建。
  final log = <String>[];
  setUp(log.clear);

  Widget shell() {
    return MSXUsStockQuotaPage(
      sectionBuilder: (context, index) {
        const names = ['overview', 'earnings', 'dividend'];
        return _Section(label: names[index], log: log);
      },
    );
  }

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(earningsTestHost(shell()));
    // 本地化下一帧才挂上页面。
    await tester.pump();
    await tester.pump();
  }

  TabController tabs(WidgetTester tester) {
    return tester
        .widget<ExtendedTabBarView>(find.byType(ExtendedTabBarView))
        .controller!;
  }

  /// 页面在「帧结束回调」里处理事件：先请求一帧，回调才会触发。
  Future<void> fireOpen(
    WidgetTester tester, {
    required String firstTab,
    String? secondTab,
  }) async {
    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: firstTab, secondTab: secondTab),
      sticky: true,
    );
    WidgetsBinding.instance.scheduleFrame();
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  group('子页与标签', () {
    testWidgets('顶部三个标签依次是总览、财报日历、派息日历', (tester) async {
      await mount(tester);

      expect(find.text('总览'), findsOneWidget);
      expect(find.text('财报日历'), findsOneWidget);
      expect(find.text('派息日历'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('默认停在总览，其余子页仍按顺序挂在 TabBarView 里', (tester) async {
      await mount(tester);

      expect(tabs(tester).index, 0);
      expect(tabs(tester).length, 3);
      final view = tester.widget<ExtendedTabBarView>(
        find.byType(ExtendedTabBarView),
      );
      expect(view.children, hasLength(3));
      expect((view.children[0] as _Section).label, 'overview');
      expect((view.children[1] as _Section).label, 'earnings');
      expect((view.children[2] as _Section).label, 'dividend');
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('点财报日历标签切到第二个子页', (tester) async {
      await mount(tester);

      await tester.tap(find.text('财报日历'));
      await tester.pumpAndSettle();

      expect(tabs(tester).index, 1);
      expect(find.text('earnings'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('点派息日历标签切到第三个子页，再点总览切回', (tester) async {
      await mount(tester);

      await tester.tap(find.text('派息日历'));
      await tester.pumpAndSettle();
      expect(tabs(tester).index, 2);
      expect(find.text('dividend'), findsOneWidget);

      await tester.tap(find.text('总览'));
      await tester.pumpAndSettle();
      expect(tabs(tester).index, 0);
      expect(find.text('overview'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('手势横滑也能切换子页', (tester) async {
      await mount(tester);

      // 一次正常横滑只翻一页；更大的位移和速度会连翻多页。
      await tester.fling(
        find.byType(ExtendedTabBarView),
        const Offset(-250, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(tabs(tester).index, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('来回切换后子页只创建一次，保持常驻', (tester) async {
      await mount(tester);

      await tester.tap(find.text('财报日历'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('总览'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('财报日历'));
      await tester.pumpAndSettle();

      expect(log.where((e) => e == 'create:overview'), hasLength(1));
      expect(log.where((e) => e == 'create:earnings'), hasLength(1));
      expect(log.where((e) => e.startsWith('dispose:')), isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('按事件跳转', () {
    testWidgets('只打开美股总览（usStock）时切到总览', (tester) async {
      await mount(tester);
      await tester.tap(find.text('派息日历'));
      await tester.pumpAndSettle();
      expect(tabs(tester).index, 2);

      await fireOpen(tester, firstTab: 'usStock');

      expect(tabs(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('打开 RWA 现货榜单的事件也落在总览', (tester) async {
      await mount(tester);
      await tester.tap(find.text('财报日历'));
      await tester.pumpAndSettle();

      await fireOpen(tester, firstTab: 'rwaSpot');

      expect(tabs(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('打开 RWA 合约榜单的事件也落在总览', (tester) async {
      await mount(tester);
      await tester.tap(find.text('派息日历'));
      await tester.pumpAndSettle();

      await fireOpen(tester, firstTab: 'rwaFutures');

      expect(tabs(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('美股自选入口（quota + rwaSpot / rwaFutures）落在总览', (tester) async {
      await mount(tester);
      await tester.tap(find.text('财报日历'));
      await tester.pumpAndSettle();

      await fireOpen(tester, firstTab: 'quota', secondTab: 'rwaSpot');
      expect(tabs(tester).index, 0);

      await tester.tap(find.text('派息日历'));
      await tester.pumpAndSettle();
      await fireOpen(tester, firstTab: 'quota', secondTab: 'rwaFutures');
      expect(tabs(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('已经在总览时收到事件不重复切换', (tester) async {
      await mount(tester);

      await fireOpen(tester, firstTab: 'usStock');

      expect(tabs(tester).index, 0);
      expect(tabs(tester).indexIsChanging, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('加密货币和无法识别的事件不改变当前子页', (tester) async {
      await mount(tester);
      await tester.tap(find.text('财报日历'));
      await tester.pumpAndSettle();

      await fireOpen(tester, firstTab: 'spot', secondTab: 'all');
      await fireOpen(tester, firstTab: 'futures', secondTab: 'U_BASED');
      await fireOpen(tester, firstTab: 'quota', secondTab: 'spot');
      await fireOpen(tester, firstTab: 'stocks');

      expect(tabs(tester).index, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('销毁', () {
    testWidgets('销毁后释放跳转事件订阅', (tester) async {
      await mount(tester);
      expect(eventBus.replaySubject.hasListener, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(eventBus.replaySubject.hasListener, isFalse,
          reason: '美股外壳的跳转事件订阅没有释放');
    });

    testWidgets('销毁后收到事件不报错', (tester) async {
      await mount(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = previous);

      await fireOpen(tester, firstTab: 'usStock');

      expect(errors, isEmpty);
    });
  });
}

/// 占位子页：挂载时记录创建，销毁时记录释放，保持常驻。
class _Section extends StatefulWidget {
  const _Section({required this.label, required this.log});

  final String label;
  final List<String> log;

  @override
  State<_Section> createState() => _SectionState();
}

class _SectionState extends State<_Section> with AutomaticKeepAliveClientMixin {
  @override
  void initState() {
    super.initState();
    widget.log.add('create:${widget.label}');
  }

  @override
  void dispose() {
    widget.log.add('dispose:${widget.label}');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Text(widget.label);
  }

  @override
  bool get wantKeepAlive => true;
}
