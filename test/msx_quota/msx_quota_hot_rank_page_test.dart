import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_quota/msx_quota_text_tab_bar.dart';
import 'support/msx_quota_earnings_test_support.dart';

/// 美股总览里的热门榜单页：懒创建三个榜单、按事件切榜、切语言重建自选、销毁后不再响应。
/// 榜单本身换成占位页，只验证热门榜单页自己的行为，不访问网络和行情连接。

/// 占位榜单：挂载时记录一次创建，销毁时记录一次释放。
class _Probe extends StatefulWidget {
  const _Probe({super.key, required this.label, required this.log});

  final String label;
  final List<String> log;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with AutomaticKeepAliveClientMixin {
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

void main() {
  setUpEarningsTests();

  /// 热门榜单页决定创建某个榜单的记录（构造器被调用）。
  final built = <String>[];
  final log = <String>[];

  setUp(() {
    log.clear();
    built.clear();
  });

  Widget hotRank() {
    return MSXQuotaHotRankPage(
      celebritySource: const IdleEarningsCelebritySource(),
      indexSource: const IdleEarningsIndexSource(),
      macroSource: const IdleEarningsMacroSource(),
      hotRankPageBuilder: (context, index, generation) {
        const names = ['optional', 'rwaSpot', 'rwaFutures'];
        built.add('${names[index]}-$generation');
        return _Probe(
          key: ValueKey('hot-${names[index]}-$generation'),
          label: '${names[index]}-$generation',
          log: log,
        );
      },
    );
  }

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(earningsTestHost(hotRank()));
    // 本地化下一帧才挂上页面，再多刷一帧让首个榜单创建完成。
    await tester.pump();
    await tester.pump();
  }

  TabController tabs(WidgetTester tester) {
    return tester
        .widget<ExtendedTabBarView>(find.byType(ExtendedTabBarView).first)
        .controller!;
  }

  Future<void> fireOpen(
    WidgetTester tester, {
    required String firstTab,
    String? secondTab,
  }) async {
    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: firstTab, secondTab: secondTab),
      sticky: true,
    );
    // 页面在「帧结束回调」里处理事件。没有新帧被调度时回调不会触发，
    // 所以先请求一帧，再推两次，最后等切换动画走完。
    WidgetsBinding.instance.scheduleFrame();
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  group('懒创建', () {
    testWidgets('进入页面只创建自选，另外两个榜单不创建', (tester) async {
      await mount(tester);

      expect(log, ['create:optional-0']);
      expect(find.text('optional-0'), findsOneWidget);
      expect(tabs(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('点二级 Tab 才创建对应榜单', (tester) async {
      await mount(tester);

      await tester.tap(find.text('RWA现货'));
      await tester.pumpAndSettle();

      expect(built, contains('rwaSpot-0'));
      expect(built, isNot(contains('rwaFutures-0')));
      expect(tabs(tester).index, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('榜单只创建一次：来回切换不重复创建', (tester) async {
      await mount(tester);

      await tester.tap(find.text('RWA现货'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('自选'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('RWA现货'));
      await tester.pumpAndSettle();

      // 看构造器调用次数：元素复用会掩盖重复构造，榜单页必须只向外要一次。
      expect(built.where((e) => e == 'rwaSpot-0'), hasLength(1));
      expect(built.where((e) => e == 'optional-0'), hasLength(1));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('按事件切榜', () {
    testWidgets('打开 RWA 现货的事件切到第二个榜单', (tester) async {
      await mount(tester);

      await fireOpen(tester, firstTab: 'rwaSpot');

      expect(tabs(tester).index, 1);
      expect(built, contains('rwaSpot-0'));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('打开 RWA 合约的事件切到第三个榜单', (tester) async {
      await mount(tester);

      await fireOpen(tester, firstTab: 'rwaFutures');

      expect(tabs(tester).index, 2);
      expect(built, contains('rwaFutures-0'));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('美股自选入口（quota + rwaSpot）切回自选榜单', (tester) async {
      await mount(tester);
      await fireOpen(tester, firstTab: 'rwaFutures');
      expect(tabs(tester).index, 2);

      await fireOpen(tester, firstTab: 'quota', secondTab: 'rwaSpot');

      expect(tabs(tester).index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('只打开美股总览（usStock）时保持当前榜单', (tester) async {
      await mount(tester);
      await fireOpen(tester, firstTab: 'rwaFutures');

      await fireOpen(tester, firstTab: 'usStock');

      expect(tabs(tester).index, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('加密货币的事件不影响美股榜单', (tester) async {
      await mount(tester);

      await fireOpen(tester, firstTab: 'spot', secondTab: 'all');
      await fireOpen(tester, firstTab: 'futures', secondTab: 'U_BASED');
      // 加密货币自选带的也是 quota，但落在加密货币，不是美股榜单。
      await fireOpen(tester, firstTab: 'quota', secondTab: 'spot');
      await fireOpen(tester, firstTab: 'quota', secondTab: 'futures');

      expect(tabs(tester).index, 0);
      expect(built, ['optional-0']);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('无法识别的事件被忽略', (tester) async {
      await mount(tester);

      await fireOpen(tester, firstTab: 'stocks');
      await fireOpen(tester, firstTab: 'quota', secondTab: 'onChain');

      expect(tabs(tester).index, 0);
      expect(log, ['create:optional-0']);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('切换语言', () {
    testWidgets('停在自选时：换一个新的自选实例，其它榜单不动', (tester) async {
      await mount(tester);
      expect(log, ['create:optional-0']);

      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();
      await tester.pump();

      // 旧自选被销毁，新自选以新的代数创建。
      expect(log, contains('dispose:optional-0'));
      expect(log, contains('create:optional-1'));
      expect(find.text('optional-1'), findsOneWidget);
      expect(find.text('optional-0'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('停在其它榜单时：自选只清空，等切回再重建', (tester) async {
      await mount(tester);
      await tester.tap(find.text('RWA现货'));
      await tester.pumpAndSettle();
      log.clear();

      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();
      await tester.pump();

      // 当前在 RWA 现货：不立刻重建自选，也不动当前榜单。
      expect(log, isNot(contains('create:optional-1')));
      expect(log, isNot(contains('dispose:rwaSpot-0')));

      await tester.tap(find.text('自选'));
      await tester.pumpAndSettle();
      expect(log, contains('create:optional-1'));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('连续切换语言：每次都换代数，不泄漏旧实例', (tester) async {
      await mount(tester);

      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();
      await tester.pump();
      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();
      await tester.pump();

      expect(find.text('optional-2'), findsOneWidget);
      expect(find.text('optional-1'), findsNothing);
      expect(find.text('optional-0'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('销毁', () {
    testWidgets('销毁后释放跳转和语言事件的订阅', (tester) async {
      await mount(tester);
      // 挂载后两类订阅都在。
      expect(eventBus.replaySubject.hasListener, isTrue);
      expect(eventBus.publishSubject.hasListener, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      // 本文件里没有别的页面订阅总线，销毁后应当一个都不剩。
      expect(eventBus.replaySubject.hasListener, isFalse,
          reason: '跳转事件（粘性）订阅没有释放');
      expect(eventBus.publishSubject.hasListener, isFalse,
          reason: '语言切换事件订阅没有释放');
    });

    testWidgets('页面销毁后不再响应跳转和语言事件', (tester) async {
      await mount(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final before = List<String>.of(log);
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = previous);

      eventBus.fire(MSXLanChangeNotify());
      await fireOpen(tester, firstTab: 'rwaFutures');

      expect(errors, isEmpty);
      // 销毁之后没有新增任何创建。
      expect(log.where((e) => e.startsWith('create:')).length,
          before.where((e) => e.startsWith('create:')).length);
    });

    testWidgets('二级 Tab 文案：自选、RWA现货、RWA合约', (tester) async {
      await mount(tester);

      expect(find.byType(MSXQuotaTextTabBar), findsWidgets);
      expect(find.text('自选'), findsWidgets);
      expect(find.text('RWA现货'), findsOneWidget);
      expect(find.text('RWA合约'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
