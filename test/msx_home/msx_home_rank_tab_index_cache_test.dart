import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';

/// 首页榜单页签记忆：与行情页一致，只在内存里保持，不落盘，冷启动回到第一个页签。
void main() {
  test('新建控制器（冷启动）时一级、二级都是第一个', () {
    final controller = _controller();

    expect(controller.mainTabIndex, 0);
    expect(controller.subTabIndex, 0);
    for (var i = 0; i < 5; i++) {
      expect(controller.subTabIndexFor(i), 0, reason: '榜单 $i 的二级默认第一个');
    }
  });

  test('只保存一边时另一边沿用当前值，二级只写入当前一级对应的位置', () async {
    final controller = _controller();

    await controller.saveTabIndex(null, 4);
    expect(controller.mainTabIndex, 0);
    expect(controller.subTabIndex, 4);

    // 换到新币：新币自己的二级是默认值，自选的 4 仍保留。
    await controller.saveTabIndex(2, null);
    expect(controller.mainTabIndex, 2);
    expect(controller.subTabIndex, 0);
    expect(controller.subTabIndexFor(0), 4);
  });

  test('切换一级页签不会清掉其他榜单的二级选择', () async {
    final controller = _controller();

    // 自选(0) 下把二级切到 币币现货(2)，再切到新币(2) 并选二级 1，最后回到自选。
    await controller.saveTabIndex(0, null);
    await controller.saveSubTabIndex(0, 2);
    await controller.saveTabIndex(2, null);
    await controller.saveSubTabIndex(2, 1);
    await controller.saveTabIndex(0, null);

    expect(controller.subTabIndexFor(0), 2, reason: '回到自选后应还是币币现货');
    expect(controller.subTabIndexFor(2), 1, reason: '新币保留自己的二级');
    expect(controller.subTabIndexFor(1), 0, reason: '没选过的榜单默认第一个');
  });

  test('记忆只存在于控制器内存中：新建控制器不会带上旧控制器的选择', () async {
    final first = _controller();
    await first.saveTabIndex(3, null);
    await first.saveSubTabIndex(0, 2);
    await first.saveSubTabIndex(3, 1);
    expect(first.subTabIndexFor(3), 1);

    // 模拟冷启动：重新创建控制器，没有任何持久化来源，必须回到第一个页签。
    final cold = _controller();
    expect(cold.mainTabIndex, 0);
    for (var i = 0; i < 5; i++) {
      expect(cold.subTabIndexFor(i), 0, reason: '冷启动后榜单 $i 的二级回到第一个');
    }
  });

  test('二级写入为负数时按 0 处理，一级越界时忽略写入且读取返回 0', () async {
    final controller = _controller();

    await controller.saveSubTabIndex(1, -3);
    expect(controller.subTabIndexFor(1), 0);

    await controller.saveSubTabIndex(99, 3);
    await controller.saveSubTabIndex(-1, 3);
    expect(controller.subTabIndexFor(99), 0);
    expect(controller.subTabIndexFor(-1), 0);
    for (var i = 0; i < 5; i++) {
      expect(controller.subTabIndexFor(i), 0, reason: '越界写入不能落到其他榜单');
    }
  });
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
