import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_controller/msx_trade_kline_layout_state.dart';

void main() {
  test('默认顶部收起，无效或缺失配置回退到顶部', () {
    for (final value in [null, -1, 99]) {
      final state = MSXTradeKlineLayoutState();
      state.applySavedPosition(value);
      expect(state.position, MSXJCMiniKlinePosition.top);
      expect(state.expanded, isFalse);
    }
  });

  test('普通配置刷新保留手动开合状态', () {
    final state = MSXTradeKlineLayoutState();
    state.setExpanded(true);
    state.applySavedPosition(0);
    expect(state.expanded, isTrue);
    state.setExpanded(false);
    expect(state.expanded, isFalse);
  });

  // 覆盖每对布局之间的转换，防止旧顶部按钮状态在底部/不展示模式残留。
  for (final from in MSXJCMiniKlinePosition.values) {
    for (final to in MSXJCMiniKlinePosition.values) {
      if (from == to) continue;
      test('$from → $to 重置状态，不展示模式拒绝展开请求', () {
        final state = MSXTradeKlineLayoutState();
        state.applySavedPosition(from.value);
        state.setExpanded(true);
        state.applySavedPosition(to.value);
        expect(state.position, to);
        expect(state.expanded, isFalse);
        state.setExpanded(true);
        expect(state.expanded, to != MSXJCMiniKlinePosition.none);
      });
    }
  }

  test('顶部展开后切到底部/不展示，再回顶部保持收起', () {
    final state = MSXTradeKlineLayoutState();
    for (final value in [1, 2]) {
      state.setExpanded(true);
      state.applySavedPosition(value);
      state.applySavedPosition(0);
      expect(state.expanded, isFalse);
    }
  });
}
