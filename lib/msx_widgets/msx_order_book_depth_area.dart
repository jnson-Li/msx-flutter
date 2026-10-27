import 'package:flutter/material.dart';

/// 根据实际分配的空间显示完整盘口行，避免用预估标题高度计算档位而溢出。
class MSXOrderBookDepthArea extends StatelessWidget {
  const MSXOrderBookDepthArea({
    super.key,
    required this.ticker,
    required this.askBuilder,
    required this.bidBuilder,
    this.showAsks = true,
    this.showBids = true,
  });

  final Widget ticker;
  final Widget Function(int count) askBuilder;
  final Widget Function(int count) bidBuilder;
  final bool showAsks;
  final bool showBids;

  Widget _depth(Widget Function(int count) builder) {
    return Expanded(
      child: LayoutBuilder(builder: (context, constraints) {
        final count = (constraints.maxHeight / 20).floor();
        return Align(
          alignment: Alignment.topCenter,
          child: builder(count),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 最新价先按真实文本高度布局，剩余高度分给可见买卖盘；每档固定 20px，
    // 不足一档的余量留空，底栏由父布局预留，不裁切行情行或覆盖底部操作。
    return Column(
      children: [
        if (showAsks) _depth(askBuilder),
        ticker,
        if (showBids) _depth(bidBuilder),
      ],
    );
  }
}
