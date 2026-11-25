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
    this.sideBySide = false,
    this.bidHeader,
    this.askHeader,
  });

  final Widget ticker;
  final Widget Function(int count) askBuilder;
  final Widget Function(int count) bidBuilder;
  final bool showAsks;
  final bool showBids;
  final bool sideBySide;
  final Widget? bidHeader;
  final Widget? askHeader;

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
    // 仅宽盘口启用并排模式；每侧按自己的真实宽高计算档位，单边和窄屏保持原顺序。
    if (sideBySide && showAsks && showBids) {
      return Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      if (bidHeader != null) bidHeader!,
                      _depth(bidBuilder),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      if (askHeader != null) askHeader!,
                      _depth(askBuilder),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ticker,
        ],
      );
    }
    return Column(
      children: [
        if (showAsks) _depth(askBuilder),
        ticker,
        if (showBids) _depth(bidBuilder),
      ],
    );
  }
}
