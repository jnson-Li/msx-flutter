import 'package:flutter/widgets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

/// 交易页的 K 线位置入口：隐藏时不创建图表或订阅，顶部和底部统一由行情栏按钮控制。
class MSXTradeKlineSlot extends StatelessWidget {
  const MSXTradeKlineSlot({
    super.key,
    required this.position,
    required this.slot,
    required this.builder,
    this.expanded = false,
    this.enabled = true,
    this.expandedTrading = false,
  });

  final MSXJCMiniKlinePosition position;
  final MSXJCMiniKlinePosition slot;
  final bool expanded;
  final bool enabled;
  final bool expandedTrading;
  final Widget Function(bool initiallyOpen) builder;

  @override
  Widget build(BuildContext context) {
    // 展开内屏固定挂载一份完整图表，单屏偏好只影响折叠后的入口。
    // 底部槽不再重复创建图表，也不修改调用方保存的隐藏/开合偏好。
    if (expandedTrading) {
      return enabled && slot == MSXJCMiniKlinePosition.top
          ? builder(true)
          : const SizedBox.shrink();
    }
    // 顶部收起时隐藏整个入口；底部收起时保留标题栏，便于再次展开。
    // 不展示或市场不可用时不构建图表，切换位置后按新的入口重新初始化。
    if (!enabled ||
        position == MSXJCMiniKlinePosition.none ||
        position != slot ||
        (slot == MSXJCMiniKlinePosition.top && !expanded)) {
      return const SizedBox.shrink();
    }
    // 底部布局收起时保留迷你 K 线标题栏，展开时再显示完整图表。
    return builder(expanded);
  }
}

/// 下单面板和底部 K 线作为同一滚动内容，保证图表紧接面板而非悬浮在屏幕底部。
class MSXTradeOrderSection extends StatelessWidget {
  const MSXTradeOrderSection({
    super.key,
    required this.orderPanel,
    required this.position,
    required this.builder,
    this.enabled = true,
    this.expanded = false,
  });

  final Widget orderPanel;
  final MSXJCMiniKlinePosition position;
  final Widget Function(bool initiallyOpen) builder;
  final bool enabled;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        orderPanel,
        MSXTradeKlineSlot(
          position: position,
          slot: MSXJCMiniKlinePosition.bottom,
          enabled: enabled,
          expanded: expanded,
          builder: builder,
        ),
      ],
    );
  }
}
