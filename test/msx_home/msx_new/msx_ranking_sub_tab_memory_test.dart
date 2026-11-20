import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';

/// 首页榜单：一级 Tab 来回切换时，各榜单要记住自己的二级 Tab。
///
/// 宿主按真实实现的方式接线：一级监听只保存一级，二级由各榜单用自己所属的一级索引保存，
/// 榜单每次重新创建时用 [MSXMarketRankingListController.subTabIndexFor] 还原。
void main() {
  Future<_HostState> pump(
    WidgetTester tester,
    MSXMarketRankingListController controller,
  ) async {
    await tester.pumpWidget(MaterialApp(home: _Host(controller: controller)));
    return tester.state<_HostState>(find.byType(_Host));
  }

  testWidgets('自选二级切到币币现货，一级切到新币再切回自选，二级仍是币币现货', (tester) async {
    final controller = _controller();
    final host = await pump(tester, controller);

    // 自选(0) 下把二级切到第 3 个（币币现货）。
    host.sub!.animateTo(2, duration: Duration.zero);
    await tester.pump();
    // 一级切到新币(2)，榜单被换成新币的内容。
    host.main.animateTo(2, duration: Duration.zero);
    await tester.pump();
    expect(host.currentBoard, 2);
    expect(host.sub!.index, 0, reason: '新币自己的二级是默认值');
    // 切回自选(0)。
    host.main.animateTo(0, duration: Duration.zero);
    await tester.pump();

    expect(host.currentBoard, 0);
    expect(host.sub!.index, 2, reason: '回到自选后应还原成币币现货，而不是第一个');
  });

  testWidgets('多个榜单各记各的，互不覆盖', (tester) async {
    final controller = _controller();
    final host = await pump(tester, controller);

    host.sub!.animateTo(2, duration: Duration.zero); // 自选 -> 2
    await tester.pump();
    host.main.animateTo(1, duration: Duration.zero);
    await tester.pump();
    host.sub!.animateTo(3, duration: Duration.zero); // 热门 -> 3
    await tester.pump();
    host.main.animateTo(3, duration: Duration.zero);
    await tester.pump();
    host.sub!.animateTo(1, duration: Duration.zero); // 涨幅 -> 1
    await tester.pump();

    for (final entry in {0: 2, 1: 3, 2: 0, 3: 1, 4: 0}.entries) {
      host.main.animateTo(entry.key, duration: Duration.zero);
      await tester.pump();
      expect(host.sub!.index, entry.value, reason: '榜单 ${entry.key} 的二级');
    }
  });

  testWidgets('一级已切换后，旧榜单的二级变化仍只写回它自己', (tester) async {
    final controller = _controller();
    final host = await pump(tester, controller);
    final oldSub = host.sub!; // 自选(0) 的二级控制器

    // 一级先切到新币(2)，但不重建榜单（旧榜单的二级控制器仍存活，模拟收尾回调）。
    // 此时 main.index 已是 2，而旧榜单属于自选(0)。
    host.keepBoard = true;
    host.main.animateTo(2, duration: Duration.zero);
    await tester.pump();
    expect(host.main.index, 2);
    expect(controller.mainTabIndex, 2);

    // 自选的二级在此时才发生变化（例如滑动动画的收尾），必须记到自选名下。
    oldSub.animateTo(2, duration: Duration.zero);
    await tester.pump();

    expect(controller.subTabIndexFor(0), 2, reason: '写到自己所属的自选');
    expect(controller.subTabIndexFor(2), 0, reason: '不能污染当前一级（新币）');
  });

  testWidgets('冷启动：重新创建控制器和榜单后，一二级都回到第一个', (tester) async {
    final controller = _controller();
    final host = await pump(tester, controller);
    host.sub!.animateTo(2, duration: Duration.zero); // 自选 -> 2
    await tester.pump();
    host.main.animateTo(3, duration: Duration.zero);
    await tester.pump();
    host.sub!.animateTo(1, duration: Duration.zero); // 涨幅 -> 1
    await tester.pump();
    expect(controller.subTabIndexFor(0), 2);
    expect(controller.subTabIndexFor(3), 1);

    // 模拟冷启动：全新的控制器和页面，没有任何持久化来源。
    await tester.pumpWidget(const SizedBox());
    final cold = _controller();
    final coldHost = await pump(tester, cold);

    expect(coldHost.main.index, 0);
    expect(coldHost.sub!.index, 0);
    expect(cold.subTabIndexFor(0), 0);
    expect(cold.subTabIndexFor(3), 0);
  });
}

/// 复刻首页一级榜单 + 二级榜单的监听接线。
class _Host extends StatefulWidget {
  const _Host({required this.controller});

  final MSXMarketRankingListController controller;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with TickerProviderStateMixin {
  late final TabController main = TabController(length: 5, vsync: this);
  TabController? sub;
  int currentBoard = 0;

  /// 为 true 时一级切换不重建榜单，用来模拟旧榜单在一级切换后才收到回调。
  bool keepBoard = false;

  MSXMarketRankingListController get logic => widget.controller;

  @override
  void initState() {
    super.initState();
    // 一级：与 msx_market_ranking_list_view.dart 一致，只保存一级，不再把二级重置为 0。
    main.addListener(() {
      if (main.indexIsChanging) {
        // 动画中只刷新内容（榜单随之重建），不保存。
        _rebuildBoard();
        return;
      }
      logic.saveTabIndex(main.index, null);
      _rebuildBoard();
    });
    _buildSub(0);
  }

  /// 榜单被重新创建：用自己所属一级索引还原二级，并只写自己所属的位置。
  void _buildSub(int board) {
    sub?.dispose();
    currentBoard = board;
    final controller = TabController(
      length: 4,
      vsync: this,
      initialIndex: logic.subTabIndexFor(board).clamp(0, 3),
    );
    controller.addListener(() {
      logic.saveSubTabIndex(board, controller.index);
    });
    sub = controller;
  }

  void _rebuildBoard() {
    if (!keepBoard && currentBoard != main.index) {
      setState(() => _buildSub(main.index));
    }
  }

  @override
  void dispose() {
    sub?.dispose();
    main.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

final _actions = MSXHomeCoinRankActions(
  retrySpotRanks: () {},
  retryFuturesRanks: () {},
  reloadSpotFavorites: () {},
  reloadFuturesFavorites: () {},
  startFollow: () {},
  stopFollow: () {},
  startRwa: () {},
  stopRwa: () {},
);

MSXMarketRankingListController _controller() {
  return MSXMarketRankingListController.forTest(actions: _actions);
}
